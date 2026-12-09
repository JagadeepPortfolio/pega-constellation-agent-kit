#!/usr/bin/env python3
"""Test evidence document (Word) from a persona test run.
In:  scenarios.json (generators/gen_test_plan.py) + the run folder written by scripts/ui_lib.sh:
       runs/<ID>.json (ui_result), runs/<ID>.shots.tsv + img/<ID>/NN.png (ui_shot), ISSUES.md (ui_issue)
Out: one .docx: summary (result per scenario), findings, then per scenario the planned steps, the run note and the
     screenshots with their captions. Scenarios without a run show "Not run". Needs python-docx (see skills/pega-docgen).

  python build_evidence.py [--run DIR] [--scenarios FILE] [--out FILE.docx] [--title TEXT] [--target TEXT]
  defaults: --run $PEGA_EVIDENCE_DIR/test-evidence · --scenarios $PEGA_WORKDIR/tests/scenarios.json · --out <run>/TEST-EVIDENCE.docx
"""
import datetime, json, os, re, sys
from pathlib import Path

from docx import Document
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Cm, Pt, RGBColor

COLOR = {"Passed": "C6EFCE", "Partly run": "FFF2CC", "Failed": "F8CBAD", "Not run": "EDEDED"}


def opt(name, default=None):
    a = sys.argv
    return a[a.index(name) + 1] if name in a else default


def shade(cell, hexcolor):
    tc = cell._tc.get_or_add_tcPr()
    sh = OxmlElement("w:shd"); sh.set(qn("w:val"), "clear"); sh.set(qn("w:color"), "auto"); sh.set(qn("w:fill"), hexcolor)
    tc.append(sh)


def table(doc, headers, rows, widths):
    t = doc.add_table(rows=1, cols=len(headers)); t.style = "Table Grid"
    for c, h in zip(t.rows[0].cells, headers):
        c.text = h; shade(c, "1F4E5F")
        for r in c.paragraphs[0].runs:
            r.bold = True; r.font.color.rgb = RGBColor(255, 255, 255)
    for row in rows:
        cells = t.add_row().cells
        for c, v in zip(cells, row):
            c.text = str(v if v is not None else "")
    for row in t.rows:
        for c, w in zip(row.cells, widths):
            c.width = Cm(w)
    return t


def main():
    if "-h" in sys.argv or "--help" in sys.argv:
        sys.exit(__doc__)
    run = Path(opt("--run") or Path(os.environ.get("PEGA_EVIDENCE_DIR") or sys.exit("STOP: set PEGA_EVIDENCE_DIR or pass --run")) / "test-evidence")
    scen_path = Path(opt("--scenarios") or Path(os.environ.get("PEGA_WORKDIR") or sys.exit("STOP: set PEGA_WORKDIR or pass --scenarios")) / "tests/scenarios.json")
    out = Path(opt("--out") or run / "TEST-EVIDENCE.docx")
    scen = json.loads(scen_path.read_text())
    runs = {p.stem: json.loads(p.read_text()) for p in (run / "runs").glob("*.json")} if (run / "runs").exists() else {}
    issues = []
    if (run / "ISSUES.md").exists():
        for line in (run / "ISSUES.md").read_text().splitlines():
            if re.match(r"^\|\s*\d+\s*\|", line):
                issues.append([c.strip() for c in line.strip().strip("|").split("|")])
    doc = Document()
    st = doc.styles["Normal"]; st.font.name = "Calibri"; st.font.size = Pt(10)
    for s in doc.sections:
        s.left_margin = s.right_margin = Cm(2); s.top_margin = s.bottom_margin = Cm(1.8)
    doc.add_heading(opt("--title", "Test evidence"), 0)
    doc.add_paragraph(f"Built {datetime.datetime.now():%Y-%m-%d %H:%M} from {scen_path.name} and the run folder {run.name}."
                      + (f" Target: {opt('--target')}." if opt("--target") else "")
                      + " Steps were executed through the UI as the personas; issues were logged, not fixed, during the run.")
    doc.add_heading("1. Summary", 1)
    t = table(doc, ["ID", "Scenario", "Case type", "Cases", "Result"],
              [[s["ID"], s["Scenario"], s.get("CaseType", ""), runs.get(s["ID"], {}).get("cases", ""), runs.get(s["ID"], {}).get("result", "Not run")]
               for s in scen], [1.4, 7.0, 3.0, 3.0, 2.6])
    for row in t.rows[1:]:
        shade(row.cells[4], COLOR.get(row.cells[4].text, "FFFFFF"))
    counts = {}
    for s in scen:
        r = runs.get(s["ID"], {}).get("result", "Not run"); counts[r] = counts.get(r, 0) + 1
    doc.add_paragraph(" · ".join(f"{k}: {v}" for k, v in counts.items()))
    doc.add_heading("2. Findings", 1)
    if issues:
        table(doc, ["#", "Scenario", "Step", "Persona", "Issue", "Severity", "Expected", "Actual"], issues, [0.8, 1.4, 1.0, 2.0, 4.6, 1.6, 2.8, 2.8])
    else:
        doc.add_paragraph("No issues logged.")
    doc.add_heading("3. Scenarios", 1)
    nimg = 0
    for s in scen:
        r = runs.get(s["ID"], {})
        doc.add_heading(f"{s['ID']}. {s['Scenario']}", 2)
        p = doc.add_paragraph(); b = p.add_run(f"Result: {r.get('result', 'Not run')}"); b.bold = True
        if r.get("cases"):
            p.add_run(f" · cases {r['cases']}")
        if r.get("note"):
            doc.add_paragraph(r["note"])
        table(doc, ["#", "Persona (operator)", "Action", "Expected"],
              [[x["n"], f"{x['persona']} ({x['operator']})", x["action"], x.get("expect", "")] for x in s["Steps"]], [0.8, 3.6, 6.6, 6.0])
        tsv = run / "runs" / f"{s['ID']}.shots.tsv"
        if tsv.exists():
            for line in tsv.read_text().splitlines():
                if "\t" not in line:
                    continue
                name, cap = line.split("\t", 1)
                img = run / "img" / s["ID"] / name
                if img.exists():
                    doc.add_picture(str(img), width=Cm(16)); nimg += 1
                    c = doc.add_paragraph(f"{s['ID']}/{name}: {cap}"); c.runs[0].italic = True
                else:
                    doc.add_paragraph(f"[missing screenshot {img.name}: {cap}]")
    out.parent.mkdir(parents=True, exist_ok=True)
    doc.save(out)
    print(f"{out}: {len(scen)} scenarios ({', '.join(f'{k} {v}' for k, v in counts.items())}), {len(issues)} issues, {nimg} screenshots")


if __name__ == "__main__":
    main()
