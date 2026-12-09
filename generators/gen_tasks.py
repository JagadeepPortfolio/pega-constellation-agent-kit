#!/usr/bin/env python3
"""App Spec -> build task workbook (xlsx): Read Me, Tasks (with dependencies, effort, recipe), Tests, Decisions.
Task IDs are stable names derived from the spec (DO.Equipment, CT.LoanRequest.lifecycle, ...), so regenerating after a
spec change keeps what people typed in Status / Evidence / Owner / Comments (Tasks) and Result / Evidence (Tests).
Needs openpyxl.

  python3 generators/gen_tasks.py SPEC.yaml [--out FILE.xlsx]      (default: $PEGA_WORKDIR/BUILD-TASKS.xlsx)
Then: tools/build-tracker/set_status.py ID "Done – verified" "evidence" --file FILE · progress.py --file FILE
"""
import datetime, os, re, shutil, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec_lib

STATUS = ["Not started", "In progress", "Done – verified", "Done – not runtime-tested", "Blocked", "Decision needed",
          "Deferred", "Not needed"]
RESULT = ["Not run", "Passed", "Partly run", "Failed"]
AREAS = [("AP", "Application setup"), ("DM", "Data model"), ("CT", "Case types (lifecycle, views, routing)"),
         ("DP", "Data pages and reports"), ("SE", "Security and personas"), ("IN", "Integrations"),
         ("CF", "Configuration"), ("TS", "Testing"), ("PK", "Package and deploy")]
KEEP = {"Tasks": ["Status", "Evidence", "Owner", "Comments"], "Tests": ["Result", "Evidence"]}


def slug(s):
    return re.sub(r"[^A-Za-z0-9]+", "", s.title()) or "X"


def acc(d):
    return "; ".join(f"{k}: {', '.join(v)}" for k, v in (d or {}).items()) or "none"


def tasks_from(S):
    T = []
    from gen_build_plans import app_order
    last_app = app_order(S)[-1]  # configuration without app: lives in the last application built (K01-configuration.sh)
    cfg_dep = lambda x: f"AP.{S.config_app(x, last_app)}"

    def add(tid, area, task, obj, recipe, deps=(), h=0.5, notes=""):
        T.append(dict(id=tid, area=area, task=task, obj=obj, recipe=recipe, deps=[d for d in deps if d], h=round(h, 2), notes=notes))

    for a in S.apps.values():
        add(f"AP.{a['id']}", "AP", f"Application '{a['name']}' exists: built-on {', '.join(a.get('built_on', [])) or '(platform)'}, "
            f"ruleset {a.get('ruleset', '?')}, case prefix {a.get('case_prefix', '?')}; check-out settings known",
            a["id"], "pega-build-session (session start) · pega-package-deploy (ruleset/lock check)",
            [f"AP.{b}" for b in a.get("built_on", []) if b in S.apps], 1.0)
    for a in S.apps:
        sh = S.shared_targets(a)
        if sh:
            add(f"AP.{a}.shared", "AP", f"Add built-on data objects {', '.join(S.objects[x]['label'] for x in sh)} to "
                f"{S.apps[a]['name']} › Cases & data › Data (needed before they can be reference targets)", a, "pega-appstudio",
                [f"AP.{a}"] + [f"DO.{x}" for x in sh], 0.25)
    shared = lambda app, tg: f"AP.{app}.shared" if tg in S.objects and S.objects[tg]["app"] != app else ""
    for o in S.objects.values():
        deps = [f"AP.{o['app']}", f"DO.{o['parent']}" if o.get("parent") else ""]
        deps += [shared(o["app"], f.get("target")) for f in o.get("fields", []) if f["type"] in ("data-ref", "embedded")]
        deps += [f"DO.{f['target']}" for f in o.get("fields", []) if f["type"] in ("data-ref", "embedded") and f["target"] != o["id"]]
        n = len(o.get("fields", []))
        if o["kind"] == "integration":
            add(f"DO.{o['id']}", "DM", f"Integration data object '{o['label']}' via the REST data source wizard ({n} fields mapped)",
                o["id"], "pega-appstudio (REST wizard; clean up the copies it makes)", deps, 2.0)
        else:
            add(f"DO.{o['id']}", "DM", f"Data object '{o['label']}' ({o['kind']}, {n} fields)", o["id"],
                f"plan {o['app']}/D..-{o['id']}.sh (gen_build_plans) · pega-rule-readback", deps, 0.25 + 0.05 * n)
        for f in o.get("fields", []):
            if f.get("calc"):
                add(f"DO.{o['id']}.{f['id']}.calc", "DM", f"Calculation for {o['label']}.{f['label']}: {f['calc']}", o["id"],
                    "pega-devstudio-forms (ds_declare_expr.sh) · runtime check", [f"DO.{o['id']}"], 0.5)
    for c in S.cases.values():
        ct = f"CT.{c['id']}"
        fdeps = [f"DO.{f['target']}" for f in c.get("fields", []) if f["type"] in ("data-ref", "embedded")]
        fdeps += [shared(c["app"], f.get("target")) for f in c.get("fields", []) if f["type"] in ("data-ref", "embedded")]
        add(f"{ct}.model", "CT", f"Case type '{c['label']}' data model ({len(c.get('fields', []))} fields)", c["id"],
            f"plan {c['app']}/C..-{c['id']}.sh (gen_build_plans)", [f"{ct}.lifecycle"] + fdeps, 0.25 + 0.05 * len(c.get("fields", [])))
        steps = list(S.steps(c))
        stages = [s["name"] for s in c.get("stages", [])]
        alt = [s["name"] for s in c.get("alternate_stages", [])]
        add(f"{ct}.lifecycle", "CT", f"Case type '{c['label']}' lifecycle: stages {' › '.join(stages)}"
            + (f"; alternate {', '.join(alt)}" if alt else "") + f"; {len(steps)} steps; case prefix {c.get('prefix', '?')}",
            c["id"], "pega-appstudio (case lifecycle) · re-read routing after each App Studio save", [f"AP.{c['app']}"], 0.5 + 0.1 * len(steps))
        for f in c.get("fields", []):
            if f.get("calc"):
                add(f"{ct}.{f['id']}.calc", "CT", f"Calculation for {c['label']}.{f['label']}: {f['calc']}", c["id"],
                    "pega-devstudio-forms (ds_declare_expr.sh) · runtime check", [f"{ct}.model"], 0.5)
        for ch in c.get("children", []):
            add(f"{ct}.child.{ch}", "CT", f"Child case {S.cases[ch]['label']} created from {c['label']}; parent waits/resumes as designed",
                c["id"], "pega-appstudio · pega-dx-runtime-test", [f"{ct}.lifecycle", f"CT.{ch}.lifecycle"], 1.0)
        for st, p, s in steps:
            sid = f"{ct}.{slug(s['name'])}"
            if s.get("view"):
                add(f"{sid}.view", "CT", f"View '{s['name']}' ({st['name']}): {len(s['view'])} fields"
                    + (f"; required {', '.join(s['required_fields'])}" if s.get("required_fields") else ""),
                    c["id"], "pega-appstudio (view editor; Modal ignores Required)", [f"{ct}.model"], 0.25 + 0.04 * len(s["view"]))
            if s.get("routing") and s["routing"]["to"] not in ("current-user", "creator"):
                r = s["routing"]
                add(f"{sid}.route", "CT", f"Route '{s['name']}' to {r['to']}{' ' + r['value'] if r.get('value') else ''}", c["id"],
                    "pega-appstudio · pega-rule-readback (ds_flow_xml.sh)",
                    [f"{ct}.lifecycle"] + ([f"SE.WQ.{c['app']}"] if r["to"] == "workqueue" and any(r.get("value") in p_.get("work_queues", []) for p_ in S.personas.values() if p_["app"] == c["app"]) else []), 0.5)
            if s.get("sla"):
                add(f"{sid}.sla", "CT", f"SLA on '{s['name']}': {s['sla']}", c["id"], "pega-appstudio", [f"{ct}.lifecycle"], 0.25)
            if s["type"] in ("automation", "send-notification", "decision", "wait") and not s.get("view"):
                add(f"{sid}.auto", "CT", f"{s['type']} step '{s['name']}'" + (f": {s['notes']}" if s.get("notes") else ""), c["id"],
                    "pega-appstudio / pega-devstudio-forms", [f"{ct}.lifecycle"], 0.5)
    for dp in S.d.get("data_pages", []):
        add(f"DP.{dp['name']}", "DP", f"Data page {dp['name']} ({dp.get('structure', 'list')}, source {dp.get('source', '?')}"
            + (f", params {', '.join(dp['params'])}" if dp.get("params") else "") + ")", dp["object"],
            "pega-devstudio-forms (ds_rd.sh / ds_dp_rd.sh) · Run the data page", [f"DO.{dp['object']}" if dp["object"] in S.objects else f"CT.{dp['object']}.model"], 0.75)
    for r in S.d.get("reports", []):
        add(f"RP.{slug(r['name'])}", "DP", f"{r.get('type', 'report')} '{r['name']}' on {r['object']}"
            + (f"; shared with {', '.join(r['shared_with'])}" if r.get("shared_with") else ""), r["object"],
            "pega-appstudio (Explore Data / insights) · pega-ui-persona-test (insight_visibility.sh)",
            [f"CT.{r['object']}.model" if r["object"] in S.cases else f"DO.{r['object']}"] + [f"SE.{p}" for p in r.get("shared_with", [])], 0.75)
    for a in S.apps:
        wqs = sorted({w for p in S.personas.values() if p["app"] == a for w in p.get("work_queues", [])})
        if wqs:
            add(f"SE.WQ.{a}", "SE", f"Work queues for {S.apps[a]['name']}: {', '.join(S.wq_id(a, w) for w in wqs)}", a,
                "plan W01-work-queues.sh (mkwq.sh; APPROVED=yes after approval) · ds_wq_set_workgroup.sh if needed", [f"AP.{a}"], 0.25 * len(wqs))
    for p in S.personas.values():
        add(f"SE.{p['id']}", "SE", f"Persona '{p['label']}': portal {p.get('portal', '?')}, access group {S.access_group(p)}"
            + (f", work queues {', '.join(p['work_queues'])}" if p.get("work_queues") else ""), p["id"],
            "plan S..-" + p["id"] + ".sh step 1 (mk_persona.sh; APPROVED=yes after approval)", [f"AP.{p['app']}"] + [f"CT.{c}.lifecycle" for c in S.cases if any(s.get("persona") == p["id"] for _, _, s in S.steps(S.cases[c]))], 0.75)
        add(f"SE.{p['id']}.access", "SE", f"Access for {p['label']}: cases {acc(p.get('case_access'))}; data {acc(p.get('data_access'))}", p["id"],
            "plan S..-" + p["id"] + ".sh (as_persona_access.sh) · read back AROs on the role grid (ds_role_grid.sh)",
            [f"SE.{p['id']}"] + [f"CT.{k}.lifecycle" for k in p.get("case_access", {})] + [f"DO.{k}" for k in p.get("data_access", {})], 0.5)
        if p.get("operators"):
            add(f"SE.{p['id']}.operators", "SE", f"Test operators for {p['label']}: {', '.join(p['operators'])} (password from PEGA_TEST_PASSWORD)",
                p["id"], "plan S..-" + p["id"] + ".sh (mkop.sh; approval)", [f"SE.{p['id']}"] + [f"SE.WQ.{p['app']}" for _ in p.get("work_queues", [])[:1]], 0.25 * len(p["operators"]))
    for i in S.d.get("integrations", []):
        add(f"IN.{slug(i['name'])}", "IN", f"REST integration '{i['name']}' (auth {i.get('auth', '?')}; base URL from {i.get('base_url_setting', '?')})",
            i.get("object", ""), "pega-appstudio (REST wizard) · pega-dx-runtime-test", [f"DO.{i['object']}" if i.get("object") else ""], 2.0)
    cfg = S.d.get("configuration", {})
    for s in cfg.get("settings", []):
        add(f"CF.{s['name']}", "CF", f"Application setting {s['name']} = {s.get('value', '')}", "", f"plan {S.config_app(s, last_app)}/K01-configuration.sh (ds_appsetting.sh)", [cfg_dep(s)], 0.25)
    for cs in cfg.get("config_sets", []):
        add(f"CF.{slug(cs['name'])}", "CF", f"Configuration set '{cs['name']}' ({len(cs.get('configs', []))} configurations)", "",
            f"create the set in App Studio, then plan {S.config_app(cs, last_app)}/K01-configuration.sh (as_cfg_add.sh)", [cfg_dep(cs)], 0.25 + 0.25 * len(cs.get("configs", [])))
    built = [t["id"] for t in T]
    for t in S.d.get("tests", []):
        ct = t.get("case_type")
        deps = [x for x in built if ct and x.startswith(f"CT.{ct}.")] + sorted({f"SE.{s['as']}.access" for s in t["steps"]})
        add(f"TS.{t['id']}", "TS", f"Run test {t['id']}: {t['title']} ({len(t['steps'])} steps, UI as personas)", ct or "",
            "pega-ui-persona-test (screenshots, log issues)", deps, 0.25 + 0.25 * len(t["steps"]))
    add("PK.export", "PK", "Export the product (branch merged, rulesets locked as agreed), import into a fresh environment, post-import checklist",
        "", "pega-package-deploy (approval)", [t["id"] for t in T if t["area"] != "TS"], 2.0)
    add("PK.smoke", "PK", "Smoke test after import: one case per case type as a persona", "", "pega-ui-persona-test", ["PK.export"], 1.0)
    ids = {t["id"] for t in T}
    for t in T:
        missing = [d for d in t["deps"] if d not in ids]
        if missing:
            raise SystemExit(f"internal: {t['id']} depends on unknown {missing}")
        t["deps"] = list(dict.fromkeys(t["deps"]))
    return T


def main():
    from openpyxl import Workbook, load_workbook
    from openpyxl.formatting.rule import FormulaRule
    from openpyxl.styles import Alignment, Border, Font, PatternFill, Side
    from openpyxl.utils import get_column_letter
    from openpyxl.worksheet.datavalidation import DataValidation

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
    out = Path(out or (os.environ.get("PEGA_WORKDIR") or sys.exit("STOP: set PEGA_WORKDIR or pass --out")) + "/BUILD-TASKS.xlsx")
    T = tasks_from(S)
    order = [a for a, _ in AREAS]
    T.sort(key=lambda t: order.index(t["area"]))
    keep = {k: {} for k in KEEP}
    if out.exists():
        bak = out.with_name(f"{out.stem}.{datetime.datetime.now():%Y%m%d-%H%M%S}.bak.xlsx")
        shutil.copy2(out, bak)
        old = load_workbook(out)
        for sh, cols in KEEP.items():
            if sh in old.sheetnames:
                ws = old[sh]; hdr = [c.value for c in ws[1]]
                for row in ws.iter_rows(min_row=2, values_only=True):
                    if row and row[0]:
                        keep[sh][row[0]] = {c: row[hdr.index(c)] for c in cols if c in hdr and row[hdr.index(c)] not in (None, "")}
        gone = [i for i in keep["Tasks"] if i not in {t["id"] for t in T} and keep["Tasks"][i]]
        if gone:
            print(f"NOTE: {len(gone)} task(s) with user entries are no longer in the spec (kept in {bak.name}): {', '.join(gone[:8])}")
    HF, HFont = PatternFill("solid", fgColor="1F4E5F"), Font(bold=True, color="FFFFFF")
    WRAP, LINE = Alignment(wrap_text=True, vertical="top"), Border(bottom=Side(style="thin", color="D0D7DE"))
    FILL = {"Done – verified": "C6EFCE", "Done – not runtime-tested": "E2F0D9", "In progress": "FFF2CC", "Blocked": "F8CBAD",
            "Decision needed": "F8CBAD", "Deferred": "EDEDED", "Not needed": "EDEDED", "Passed": "C6EFCE", "Partly run": "FFF2CC", "Failed": "F8CBAD"}

    def sheet(wb, title, headers, widths, rows, status_col=None, values=None):
        ws = wb.create_sheet(title); ws.append(headers)
        for c in ws[1]:
            c.fill, c.font, c.alignment = HF, HFont, Alignment(wrap_text=True, vertical="center")
        for r in rows:
            ws.append(r)
        for i, w in enumerate(widths, 1):
            ws.column_dimensions[get_column_letter(i)].width = w
        for row in ws.iter_rows(min_row=2):
            for c in row:
                c.alignment, c.border = WRAP, LINE
        ws.freeze_panes = "B2"
        ws.auto_filter.ref = f"A1:{get_column_letter(len(headers))}{max(2, ws.max_row)}"
        if status_col:
            col = get_column_letter(headers.index(status_col) + 1); rng = f"{col}2:{col}{max(2, ws.max_row)}"
            for v, color in FILL.items():
                ws.conditional_formatting.add(rng, FormulaRule(formula=[f'{col}2="{v}"'], fill=PatternFill("solid", fgColor=color)))
            dv = DataValidation(type="list", formula1='"' + ",".join(values) + '"', allow_blank=True)
            ws.add_data_validation(dv); dv.add(rng)
        return ws

    wb = Workbook(); wb.remove(wb.active)
    ws = wb.create_sheet("Read Me")
    ws.column_dimensions["A"].width = 22; ws.column_dimensions["B"].width = 110
    rows = [(f"{S.d['project']['name']}: build tasks", f"Generated {datetime.date.today()} from {Path(args[0]).name} by generators/gen_tasks.py"),
            ("", ""),
            ("How to use", "Pick a 'Not started' task whose 'Depends on' tasks are done. Use the Recipe column (kit skill / plan). "
                           "Prove it, then set Status with tools/build-tracker/set_status.py or by hand, and put the proof in Evidence."),
            ("Status rules", "'Done – verified' needs runtime proof (case ID, data page rows, DX result). A read-back alone is 'Done – not runtime-tested'."),
            ("Regenerate", "Change the spec, then rerun gen_tasks.py. Status / Evidence / Owner / Comments and test Result / Evidence are kept by ID; "
                           "the previous workbook is copied to *.bak.xlsx first."),
            ("Status values", " · ".join(STATUS)), ("", ""), ("AREAS", "")] + [(a, d) for a, d in AREAS]
    for r in rows:
        ws.append(r)
    ws["A1"].font = Font(bold=True, size=14)
    for row in ws.iter_rows():
        for c in row:
            c.alignment = WRAP
    trow = []
    for t in T:
        k = keep["Tasks"].get(t["id"], {})
        trow.append([t["id"], t["area"], t["task"], t["obj"], t["recipe"], ", ".join(t["deps"]), t["h"],
                     k.get("Status", "Not started"), k.get("Evidence", ""), k.get("Owner", ""), k.get("Comments", "")])
    sheet(wb, "Tasks", ["ID", "Area", "Task", "Object", "Recipe", "Depends on", "Est. h", "Status", "Evidence", "Owner", "Comments"],
          [30, 6, 70, 16, 42, 34, 7, 22, 40, 12, 30], trow, "Status", STATUS)
    tests = []
    for t in S.d.get("tests", []):
        k = keep["Tests"].get(t["id"], {})
        steps = "\n".join(f"{i}. as {S.personas[s['as']]['label']}: {s['action']}" + (f" → {s['expect']}" if s.get("expect") else "")
                          for i, s in enumerate(t["steps"], 1))
        tests.append([t["id"], t["title"], t.get("case_type", ""), steps, k.get("Result", "Not run"), k.get("Evidence", "")])
    sheet(wb, "Tests", ["ID", "Scenario", "Case type", "Steps (persona: action → expected)", "Result", "Evidence"],
          [8, 40, 16, 90, 12, 40], tests, "Result", RESULT)
    sheet(wb, "Decisions", ["ID", "Decision needed", "Options", "Decision", "Reason"], [8, 50, 50, 30, 60],
          [[d["id"], d["title"], "\n".join(d.get("options", [])), d.get("decision", ""), d.get("reason", "")] for d in S.d.get("decisions", [])])
    ws = wb.create_sheet("Summary")
    ws.append(["Area", "Tasks", "Done", "Est. h", "Done h"])
    for a, d in AREAS:
        r = ws.max_row + 1
        ws.append([f"{a} {d}", f'=COUNTIFS(Tasks!B:B,"{a}",Tasks!H:H,"<>Not needed")', f'=COUNTIFS(Tasks!B:B,"{a}",Tasks!H:H,"Done*")',
                   f'=SUMIFS(Tasks!G:G,Tasks!B:B,"{a}",Tasks!H:H,"<>Not needed")', f'=SUMIFS(Tasks!G:G,Tasks!B:B,"{a}",Tasks!H:H,"Done*")'])
    n = ws.max_row
    ws.append(["Total", f"=SUM(B2:B{n})", f"=SUM(C2:C{n})", f"=SUM(D2:D{n})", f"=SUM(E2:E{n})"])
    ws.column_dimensions["A"].width = 44
    out.parent.mkdir(parents=True, exist_ok=True)
    wb.save(out)
    by = {a: sum(1 for t in T if t["area"] == a) for a, _ in AREAS}
    print(f"{out}: {len(T)} tasks ({', '.join(f'{a} {n}' for a, n in by.items() if n)}), {sum(t['h'] for t in T):.1f} h est., "
          f"{len(tests)} tests; kept user entries for {sum(1 for t in T if {k: v for k, v in keep['Tasks'].get(t['id'], {}).items() if v != 'Not started'})} task(s)")


if __name__ == "__main__":
    main()
