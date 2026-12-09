#!/usr/bin/env python3
"""App Spec -> DESIGN.md: solution design skeleton with Mermaid diagrams (ERD, stage flow per case type) and tables
(applications, data model, case design, personas and security matrix, data pages, reports, integrations, configuration,
decisions). Renders on GitHub / VS Code; pega-docgen can turn it into Word. Sections marked TODO need prose from the designer.

  python3 generators/gen_design_docs.py SPEC.yaml [--out FILE.md]     (default: $PEGA_WORKDIR/DESIGN.md)
"""
import os, re, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec_lib


def cell(s):
    return str(s if s is not None else "").replace("|", "\\|").replace("\n", "<br>")


def table(headers, rows):
    out = ["| " + " | ".join(headers) + " |", "|" + "---|" * len(headers)]
    out += ["| " + " | ".join(cell(c) for c in r) + " |" for r in rows]
    return "\n".join(out) + "\n"


def ftype(f):
    t = f["type"]
    if t in ("data-ref", "embedded", "case-ref"):
        t += f" → {f['target']}" + (" (list)" if f.get("list") else "")
    elif t == "picklist":
        t += ": " + (f"from {f['source']}" if f.get("source") else " · ".join(f["options"]))
    elif t == "attachment" and f.get("category"):
        t += f" ({f['category']})"
    return t


def mid(s):
    return re.sub(r"\W", "_", s)


def main():
    args = sys.argv[1:]
    out = None
    if "--out" in args:
        i = args.index("--out"); out = args[i + 1]; del args[i:i + 2]
    if len(args) != 1:
        sys.exit(__doc__)
    try:
        S = spec_lib.load(args[0])
    except spec_lib.SpecError as e:
        sys.exit(f"STOP: {e}")
    out = Path(out or (os.environ.get("PEGA_WORKDIR") or sys.exit("STOP: set PEGA_WORKDIR or pass --out")) + "/DESIGN.md")
    d, P = S.d, []
    P.append(f"# {d['project']['name']}: solution design\n\n_Generated from `{Path(args[0]).name}` by `generators/gen_design_docs.py`. "
             "Edit the spec and regenerate; write prose in the TODO sections of your own copy._\n")
    if d["project"].get("description"):
        P.append(d["project"]["description"] + "\n")
    P.append("## 1. Applications and layers\n")
    P.append(table(["Id", "Application", "Layer", "Built on", "Class prefix", "Ruleset", "Case prefix"],
                   [[a["id"], a["name"], a["layer"], ", ".join(a.get("built_on", [])), a["class_prefix"], a.get("ruleset", ""), a.get("case_prefix", "")]
                    for a in S.apps.values()]))
    # ERD
    P.append("## 2. Data model\n\n```mermaid\nerDiagram\n")
    ents = [("data", o) for o in S.objects.values()] + [("case", c) for c in S.cases.values()]
    for kind, x in ents:
        P.append(f"  {mid(x['id'])} {{\n")
        for f in x.get("fields", [])[:12]:
            ty = re.sub(r"\W", "_", f["type"])
            P.append(f"    {ty} {f['id']}{' PK' if f.get('key') else ''}\n")
        if len(x.get("fields", [])) > 12:
            P.append(f"    more {len(x['fields']) - 12}_fields\n")
        P.append("  }\n")
    for kind, x in ents:
        if x.get("parent"):
            P.append(f"  {mid(x['parent'])} ||--o| {mid(x['id'])} : \"subclass\"\n")
        for f in x.get("fields", []):
            if f["type"] in ("data-ref", "embedded", "case-ref"):
                rel = "}o--o{" if f.get("list") else "}o--||"
                if f["type"] == "embedded":
                    rel = "||--o{" if f.get("list") else "||--||"
                P.append(f"  {mid(x['id'])} {rel} {mid(f['target'])} : \"{f['id']} ({f['type']})\"\n")
    P.append("```\n\n")
    for o in S.objects.values():
        P.append(f"### {o['label']} (`{S.cls('data', o)}`, {o['kind']}{', subclass of ' + o['parent'] if o.get('parent') else ''})\n\n")
        if o.get("purpose"):
            P.append(o["purpose"] + "\n\n")
        P.append(table(["Field", "ID", "Type", "Notes"], [[f["label"], f["id"], ftype(f), "; ".join(x for x in [
            "key" if f.get("key") else "", "primary" if f.get("primary") else "", "required" if f.get("required") else "",
            f"calc: {f['calc']}" if f.get("calc") else "", f.get("help", "")] if x)] for f in o.get("fields", [])]))
    P.append("## 3. Case types\n")
    for c in S.cases.values():
        P.append(f"### {c['label']} (`{S.cls('case', c)}`, prefix {c.get('prefix') or S.apps[c['app']].get('case_prefix', '')})\n\n")
        if c.get("purpose"):
            P.append(c["purpose"] + "\n\n")
        stages = c.get("stages", [])
        if stages:
            P.append("```mermaid\nflowchart LR\n")
            for i, st in enumerate(stages):
                P.append(f"  S{i}[\"{st['name']}\"]" + (f" --> S{i + 1}\n" if i + 1 < len(stages) else "\n"))
            for j, st in enumerate(c.get("alternate_stages", [])):
                P.append(f"  A{j}([\"{st['name']} (alternate)\"])\n")
            P.append("```\n\n")
        P.append(table(["Stage", "Process", "Step", "Type", "Persona", "Routing", "View fields", "SLA"],
                       [[st["name"], p["name"] if p["name"] != st["name"] else "", s["name"], s["type"] + (f" → {s['child']}" if s.get("child") else ""),
                         S.personas[s["persona"]]["label"] if s.get("persona") else "",
                         (s["routing"]["to"] + (" " + s["routing"]["value"] if s["routing"].get("value") else "")) if s.get("routing") else "",
                         ", ".join(f + ("*" if f in s.get("required_fields", []) else "") for f in s.get("view", [])), s.get("sla", "")]
                        for st, p, s in S.steps(c)]))
        res = [f"{st['name']} → {st['resolution']}" for st in stages + c.get("alternate_stages", []) if st.get("resolution")]
        if res:
            P.append("Resolutions: " + "; ".join(res) + ". `*` = required in that view.\n\n")
        P.append("Case fields:\n\n" + table(["Field", "ID", "Type", "Notes"], [[f["label"], f["id"], ftype(f), f"calc: {f['calc']}" if f.get("calc") else ""]
                                                                         for f in c.get("fields", [])]))
    P.append("## 4. Personas and security\n\n")
    P.append(table(["Persona", "App", "Portal", "Access group", "Work queues", "Insights", "Test operators"],
                   [[p["label"], p["app"], p.get("portal", ""), S.access_group(p), ", ".join(p.get("work_queues", [])),
                     ", ".join(p.get("insights", [])), ", ".join(p.get("operators", []))] for p in S.personas.values()]))
    if S.personas:
        cols = list(S.cases) + [k for k, o in S.objects.items() if o["kind"] != "embedded"]
        P.append("\nAccess matrix (C create · V view · U update · D delete · A audit):\n\n")
        P.append(table(["Persona"] + cols, [[p["label"]] + [
            "".join(x[0].upper() for x in (p.get("case_access", {}).get(k) or p.get("data_access", {}).get(k) or [])) for k in cols]
            for p in S.personas.values()]))
    if d.get("data_pages"):
        P.append("## 5. Data pages\n\n" + table(["Name", "Object", "Structure", "Source", "Params", "Filters", "Savable"],
              [[x["name"], x["object"], x.get("structure", ""), x.get("source", ""), ", ".join(x.get("params", [])), "; ".join(x.get("filters", [])),
                "yes" if x.get("savable") else ""] for x in d["data_pages"]]))
    if d.get("reports"):
        P.append("## 6. Reports and insights\n\n" + table(["Name", "On", "Type", "Measure", "Dimension", "Filters", "Shared with"],
              [[x["name"], x["object"], x.get("type", ""), x.get("measure", ""), x.get("dimension", ""), "; ".join(x.get("filters", []) + [f"promoted: {f}" for f in x.get("promoted_filters", [])]),
                ", ".join(x.get("shared_with", []))] for x in d["reports"]]))
    if d.get("integrations"):
        P.append("## 7. Integrations\n\n" + table(["Name", "Type", "Maps to", "Base URL setting", "Auth", "Operations"],
              [[x["name"], x["type"], x.get("object", ""), x.get("base_url_setting", ""), x.get("auth", ""), ", ".join(x.get("operations", []))] for x in d["integrations"]]))
    cfg = d.get("configuration", {})
    if cfg:
        P.append("## 8. Configuration\n\n")
        if cfg.get("settings"):
            P.append(table(["Setting", "Type", "Value", "Notes"], [[s["name"], s.get("type", ""), s.get("value", ""), s.get("notes", "")] for s in cfg["settings"]]))
        for cs in cfg.get("config_sets", []):
            P.append(f"\nConfiguration set **{cs['name']}**{' (' + cs['scope'] + ')' if cs.get('scope') else ''}:\n\n"
                     + table(["Configuration", "Type", "Value", "Notes"], [[s["name"], s.get("type", ""), s.get("value", ""), s.get("notes", "")] for s in cs.get("configs", [])]))
    if d.get("decisions"):
        P.append("## 9. Design decisions\n\n" + table(["Id", "Decision needed", "Options", "Decision", "Reason"],
              [[x["id"], x["title"], "\n".join(x.get("options", [])), x.get("decision", "**open**"), x.get("reason", "")] for x in d["decisions"]]))
    P.append("## 10. TODO (designer prose)\n\n- Business context and outcomes\n- Assumptions and open questions\n- Non-functional needs (volumes, SLAs, audit)\n- Reuse of existing assets\n")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("".join(x if x.endswith("\n") else x + "\n" for x in P))
    print(f"{out}: {len(S.objects)} data objects, {len(S.cases)} case types, {len(S.personas)} personas")


if __name__ == "__main__":
    main()
