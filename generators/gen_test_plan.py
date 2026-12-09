#!/usr/bin/env python3
"""App Spec -> persona test plan: TEST-PLAN.md (for people) + scenarios.json (for pega-ui-persona-test runs).
Each step names the persona and the test operator who logs in (first entry of the persona's operators; passwords
never appear: the run takes PEGA_PERSONA_PW from the session). Also lists the persona login check and, per persona,
the insights they must (and must not) see.

  python3 generators/gen_test_plan.py SPEC.yaml [--out DIR]     (default DIR: $PEGA_WORKDIR/tests)
"""
import json, os, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import spec_lib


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
    out = Path(out or (os.environ.get("PEGA_WORKDIR") or sys.exit("STOP: set PEGA_WORKDIR or pass --out")) + "/tests")
    op = {p["id"]: (p.get("operators") or ["<operator?>"])[0] for p in S.personas.values()}
    missing = sorted({s["as"] for t in S.d.get("tests", []) for s in t["steps"] if op[s["as"]] == "<operator?>"})
    scen = [dict(ID=t["id"], Scenario=t["title"], CaseType=t.get("case_type", ""),
                 Steps=[dict(n=i, persona=s["as"], operator=op[s["as"]], action=s["action"], expect=s.get("expect", ""))
                        for i, s in enumerate(t["steps"], 1)]) for t in S.d.get("tests", [])]
    all_ins = sorted({r["name"] for r in S.d.get("reports", [])})
    L = [f"# {S.d['project']['name']}: persona test plan\n",
         f"_Generated from `{Path(args[0]).name}` by `generators/gen_test_plan.py`. Run with pega-ui-persona-test: UI only, "
         "an isolated browser, a screenshot per step, issues logged (not fixed) during the run._\n",
         "## 0. Persona login check\n", "| Persona | Operator | Portal | Work queues | Insights it must list | Must not list |", "|---|---|---|---|---|---|"]
    for p in S.personas.values():
        mine = sorted(set(p.get("insights", [])) | {r["name"] for r in S.d.get("reports", []) if p["id"] in r.get("shared_with", [])})
        L.append(f"| {p['label']} | {op[p['id']]} | {p.get('portal', '')} | {', '.join(p.get('work_queues', []))} | {', '.join(mine)} | "
                 f"{', '.join(x for x in all_ins if x not in mine)} |")
    L.append("")
    for s in scen:
        L += [f"## {s['ID']}. {s['Scenario']}" + (f" ({s['CaseType']})" if s["CaseType"] else ""), "",
              "| # | Persona (operator) | Action | Expected | Result | Evidence |", "|---|---|---|---|---|---|"]
        L += [f"| {x['n']} | {S.personas[x['persona']]['label']} ({x['operator']}) | {x['action']} | {x['expect']} |  |  |" for x in s["Steps"]]
        L.append("")
    if missing:
        L.append(f"**Missing test operators** for: {', '.join(missing)}. Add `operators:` to those personas in the spec.\n")
    out.mkdir(parents=True, exist_ok=True)
    (out / "TEST-PLAN.md").write_text("\n".join(L) + "\n")
    (out / "scenarios.json").write_text(json.dumps(scen, indent=1) + "\n")
    print(f"{out}: {len(scen)} scenarios, {sum(len(s['Steps']) for s in scen)} steps, {len(S.personas)} personas"
          + (f"; WARN no operator for {', '.join(missing)}" if missing else ""))


if __name__ == "__main__":
    main()
