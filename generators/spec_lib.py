#!/usr/bin/env python3
"""Load and validate an App Spec (YAML or JSON) against spec/app-spec.schema.json, then cross-check references.
No dependency beyond PyYAML (only for .yaml): the schema check is a small built-in subset of JSON Schema
(type, enum, pattern, required, properties, additionalProperties, items, minItems, $ref).

  python3 generators/spec_lib.py SPEC.yaml      -> prints problems; exit 1 on any error
Library: spec = load(path)  (raises SpecError)  ·  Spec(spec) gives lookups and class names.
"""
import json, re, sys
from pathlib import Path

KIT = Path(__file__).resolve().parents[1]
SCHEMA = json.loads((KIT / "spec/app-spec.schema.json").read_text())


class SpecError(Exception):
    pass


def _type_ok(v, t):
    if isinstance(t, list):
        return any(_type_ok(v, x) for x in t)
    return {"object": isinstance(v, dict), "array": isinstance(v, list), "string": isinstance(v, str),
            "boolean": isinstance(v, bool), "integer": isinstance(v, int) and not isinstance(v, bool),
            "number": isinstance(v, (int, float)) and not isinstance(v, bool)}[t]


def _check(v, s, path, errs):
    if "$ref" in s:
        s = SCHEMA["$defs"][s["$ref"].split("/")[-1]]
    if "type" in s and not _type_ok(v, s["type"]):
        errs.append(f"{path}: expected {s['type']}, got {type(v).__name__}"); return
    if "enum" in s and v not in s["enum"]:
        errs.append(f"{path}: {v!r} not one of {s['enum']}")
    if "pattern" in s and isinstance(v, str) and not re.search(s["pattern"], v):
        errs.append(f"{path}: {v!r} does not match {s['pattern']}")
    if isinstance(v, dict):
        for r in s.get("required", []):
            if r not in v:
                errs.append(f"{path}: missing '{r}'")
        props = s.get("properties", {})
        for k, x in v.items():
            if k in props:
                _check(x, props[k], f"{path}.{k}", errs)
            elif s.get("additionalProperties") is False:
                errs.append(f"{path}: unknown key '{k}'")
            elif isinstance(s.get("additionalProperties"), dict):
                _check(x, s["additionalProperties"], f"{path}.{k}", errs)
    if isinstance(v, list):
        if len(v) < s.get("minItems", 0):
            errs.append(f"{path}: needs at least {s['minItems']} item(s)")
        if "items" in s:
            for i, x in enumerate(v):
                _check(x, s["items"], f"{path}[{i}]", errs)


class Spec:
    """Lookups over a validated spec dict."""

    def __init__(self, d):
        self.d = d
        self.apps = {a["id"]: a for a in d["applications"]}
        self.objects = {o["id"]: o for o in d.get("data_objects", [])}
        self.cases = {c["id"]: c for c in d.get("case_types", [])}
        self.personas = {p["id"]: p for p in d.get("personas", [])}
        self.pages = {p["name"]: p for p in d.get("data_pages", [])}

    def cls(self, kind, x):
        """Pega class of a data object ('data') or case type ('case')."""
        if x.get("class"):
            return x["class"]
        if kind == "data" and x.get("parent"):
            return self.cls("data", self.objects[x["parent"]]) + "-" + x["label"]
        return f"{self.apps[x['app']]['class_prefix']}-{'Data' if kind == 'data' else 'Work'}-{x['id']}"

    def rule_name(self, app_id):
        """Pega application rule name: access group / work queue prefix."""
        a = self.apps[app_id]
        return a.get("rule_name") or a.get("ruleset") or a["id"]

    def access_group(self, p):
        return p.get("access_group") or f"{self.rule_name(p['app'])}:{p['label'].replace(' ', '').replace('&', '')}"

    def wq_id(self, app_id, name):
        return f"{self.rule_name(app_id)}:{name.replace(' ', '')}"

    def shared_targets(self, app_id):
        """Data objects of other (built-on) applications that this application's objects / case types reference."""
        out = []
        for x in [o for o in self.objects.values() if o["app"] == app_id] + [c for c in self.cases.values() if c["app"] == app_id]:
            for f in x.get("fields", []):
                tg = self.objects.get(f.get("target")) if f["type"] in ("data-ref", "embedded") else None
                if tg and tg["app"] != app_id and tg["id"] not in out:
                    out.append(tg["id"])
        return out

    def config_app(self, x, last_app):
        return x.get("app") or last_app

    def visible_apps(self, app_id):
        """The app itself plus everything it is built on (transitively, spec apps only)."""
        seen, todo = set(), [app_id]
        while todo:
            a = todo.pop()
            if a in seen or a not in self.apps:
                continue
            seen.add(a); todo += self.apps[a].get("built_on", [])
        return seen

    def steps(self, ct):
        """(stage, process, step) for every step of a case type, main stages then alternate stages."""
        for st in ct.get("stages", []) + ct.get("alternate_stages", []):
            procs = st.get("processes") or ([{"name": st["name"], "steps": st["steps"]}] if st.get("steps") else [])
            for p in procs:
                for s in p["steps"]:
                    yield st, p, s


def cross_check(d):
    errs, warns = [], []
    S = Spec.__new__(Spec)
    for coll, key in (("applications", "id"), ("data_objects", "id"), ("case_types", "id"), ("personas", "id"),
                      ("data_pages", "name"), ("reports", "name"), ("tests", "id"), ("decisions", "id")):
        names = [x[key] for x in d.get(coll, [])]
        for n in sorted({n for n in names if names.count(n) > 1}):
            errs.append(f"{coll}: duplicate {key} {n!r}")
    S.__init__(d)
    both = set(S.objects) & set(S.cases)
    for n in sorted(both):
        errs.append(f"id {n!r} is both a data object and a case type")
    for a in d["applications"]:
        for b in a.get("built_on", []):
            if b not in S.apps:
                warns.append(f"application {a['id']}: built_on {b!r} is not in this spec (platform or external app)")
    for o in list(S.objects.values()) + list(S.cases.values()):
        what = f"{'data object' if o['id'] in S.objects else 'case type'} {o['id']}"
        if o["app"] not in S.apps:
            errs.append(f"{what}: unknown app {o['app']!r}"); continue
        if o.get("parent"):
            p = S.objects.get(o["parent"])
            if not p:
                errs.append(f"{what}: unknown parent {o['parent']!r}")
            elif not re.fullmatch(r"[A-Za-z][A-Za-z0-9]*", o["label"]):
                errs.append(f"{what}: a subclass label becomes a class segment, so {o['label']!r} must be letters/digits only")
        fids = [f["id"] for f in o.get("fields", [])]
        for n in sorted({n for n in fids if fids.count(n) > 1}):
            errs.append(f"{what}: duplicate field {n}")
        for f in o.get("fields", []):
            w = f"{what}.{f['id']}"
            t = f["type"]
            if t in ("data-ref", "embedded"):
                tgt = S.objects.get(f.get("target", ""))
                if not tgt:
                    errs.append(f"{w}: {t} needs target = a data object id (got {f.get('target')!r})")
                elif tgt["app"] not in S.visible_apps(o["app"]):
                    errs.append(f"{w}: target {tgt['id']} is in app {tgt['app']}, which {o['app']} is not built on")
            elif t == "case-ref" and f.get("target") not in S.cases:
                errs.append(f"{w}: case-ref needs target = a case type id (got {f.get('target')!r})")
            elif t == "picklist" and not (f.get("options") or f.get("source")):
                errs.append(f"{w}: picklist needs options or source")
            elif t == "query" and f.get("target") and f["target"] not in S.pages:
                warns.append(f"{w}: query target {f['target']} is not a data page in this spec")
            if f.get("list") and t not in ("data-ref", "embedded", "attachment", "case-ref"):
                errs.append(f"{w}: list is only for data-ref / embedded / attachment / case-ref")
    for c in S.cases.values():
        for ch in c.get("children", []):
            if ch not in S.cases:
                errs.append(f"case type {c['id']}: unknown child {ch!r}")
        for st, p, s in S.steps(c):
            w = f"case type {c['id']} › {st['name']} › {s['name']}"
            if s.get("persona") and s["persona"] not in S.personas:
                errs.append(f"{w}: unknown persona {s['persona']!r}")
            if s["type"] == "child-case" and s.get("child") not in S.cases:
                errs.append(f"{w}: child-case needs child = a case type id")
            top = {f["id"] for f in c.get("fields", [])}
            for v in s.get("view", []) + s.get("required_fields", []):
                if v.split(".")[0] not in top:
                    warns.append(f"{w}: view field {v!r} is not a field of {c['id']}")
    for p in S.personas.values():
        if p["app"] not in S.apps:
            errs.append(f"persona {p['id']}: unknown app {p['app']!r}")
        for k in p.get("case_access", {}):
            if k not in S.cases:
                errs.append(f"persona {p['id']}: case_access for unknown case type {k!r}")
        for k in p.get("data_access", {}):
            if k not in S.objects:
                errs.append(f"persona {p['id']}: data_access for unknown data object {k!r}")
    cfg = d.get("configuration", {})
    for x in cfg.get("settings", []) + cfg.get("config_sets", []):
        if x.get("app") and x["app"] not in S.apps:
            errs.append(f"configuration {x['name']}: unknown app {x['app']!r}")
    for dp in d.get("data_pages", []):
        if dp["object"] not in S.objects and dp["object"] not in S.cases:
            errs.append(f"data page {dp['name']}: unknown object {dp['object']!r}")
    for r in d.get("reports", []):
        if r["object"] not in S.objects and r["object"] not in S.cases:
            errs.append(f"report {r['name']}: unknown object {r['object']!r}")
        for p in r.get("shared_with", []):
            if p not in S.personas:
                errs.append(f"report {r['name']}: shared_with unknown persona {p!r}")
    for t in d.get("tests", []):
        if t.get("case_type") and t["case_type"] not in S.cases:
            errs.append(f"test {t['id']}: unknown case type {t['case_type']!r}")
        for i, s in enumerate(t["steps"], 1):
            if s["as"] not in S.personas:
                errs.append(f"test {t['id']} step {i}: unknown persona {s['as']!r}")
    return errs, warns


def read(path):
    p = Path(path)
    text = p.read_text()
    if p.suffix in (".yaml", ".yml"):
        import yaml  # PyYAML
        try:
            return yaml.safe_load(text)
        except yaml.YAMLError as e:
            m = getattr(e, "problem_mark", None)
            raise SpecError(f"{path}: YAML syntax error{f' at line {m.line + 1}, column {m.column + 1}' if m else ''}: "
                            f"{getattr(e, 'problem', e)} (quote text that contains , : {{ }} [ ] #)")
    try:
        return json.loads(text)
    except json.JSONDecodeError as e:
        raise SpecError(f"{path}: JSON syntax error at line {e.lineno}: {e.msg}")


def validate(d):
    errs = []
    _check(d, SCHEMA, "spec", errs)
    if errs:
        return errs, []
    e2, warns = cross_check(d)
    return errs + e2, warns


def load(path):
    d = read(path)
    errs, warns = validate(d)
    for w in warns:
        print("WARN " + w, file=sys.stderr)
    if errs:
        raise SpecError(f"{path}: {len(errs)} problem(s)\n  " + "\n  ".join(errs))
    return Spec(d)


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("usage: spec_lib.py SPEC.yaml|SPEC.json")
    try:
        errs, warns = validate(read(sys.argv[1]))
    except SpecError as e:
        sys.exit(f"ERROR {e}")
    for w in warns:
        print("WARN  " + w)
    for e in errs:
        print("ERROR " + e)
    print(f"{sys.argv[1]}: {len(errs)} errors, {len(warns)} warnings")
    sys.exit(1 if errs else 0)
