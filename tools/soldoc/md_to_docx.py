#!/usr/bin/env python3
"""Markdown (e.g. DESIGN.md from generators/gen_design_docs.py) -> Word, optionally on top of your own template's styles.
Handles: # headings, paragraphs, - / 1. lists, | tables |, ``` code blocks (Mermaid blocks become a note plus the source,
because Word cannot render them: export the diagram as an image and replace the note), **bold** and `code` inline.
Needs python-docx (see skills/pega-docgen).

  python md_to_docx.py IN.md OUT.docx [--template TEMPLATE.docx]
With --template the template's body is cleared and its styles, headers, footers and page setup are kept.
"""
import re, sys
from pathlib import Path

from docx import Document
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Pt, RGBColor


def style(doc, *names):
    have = {s.name for s in doc.styles}
    return next((n for n in names if n in have), None)


def inline(par, text):
    for part in re.split(r"(\*\*[^*]+\*\*|`[^`]+`)", text):
        if not part:
            continue
        if part.startswith("**") and part.endswith("**"):
            par.add_run(part[2:-2]).bold = True
        elif part.startswith("`") and part.endswith("`"):
            r = par.add_run(part[1:-1]); r.font.name = "Consolas"
        else:
            par.add_run(part.replace("\\|", "|").replace("<br>", "\n"))


def shade(cell, fill):
    pr = cell._tc.get_or_add_tcPr(); sh = OxmlElement("w:shd")
    sh.set(qn("w:val"), "clear"); sh.set(qn("w:color"), "auto"); sh.set(qn("w:fill"), fill); pr.append(sh)


def cells(line):
    return [c.strip() for c in re.split(r"(?<!\\)\|", line.strip().strip("|"))]


def main():
    args = sys.argv[1:]
    tpl = None
    if "--template" in args:
        i = args.index("--template"); tpl = args[i + 1]; del args[i:i + 2]
    if len(args) != 2:
        sys.exit(__doc__)
    src, out = Path(args[0]), Path(args[1])
    doc = Document(tpl) if tpl else Document()
    if tpl:
        body = doc.element.body
        for el in list(body):
            if el.tag != qn("w:sectPr"):
                body.remove(el)
    BUL, NUM = style(doc, "List Bullet"), style(doc, "List Number")
    TBL = style(doc, "Table Grid")
    lines = src.read_text().splitlines()
    i = n_tables = n_heads = 0
    while i < len(lines):
        ln = lines[i]
        if ln.startswith("```"):
            lang = ln[3:].strip(); block = []
            i += 1
            while i < len(lines) and not lines[i].startswith("```"):
                block.append(lines[i]); i += 1
            i += 1
            if lang == "mermaid":
                p = doc.add_paragraph(); r = p.add_run("[Diagram: render this Mermaid source as an image and replace this note]")
                r.italic = True; r.font.color.rgb = RGBColor(0x80, 0x80, 0x80)
            p = doc.add_paragraph(); r = p.add_run("\n".join(block)); r.font.name = "Consolas"; r.font.size = Pt(8)
            continue
        m = re.match(r"^(#{1,6})\s+(.*)", ln)
        if m:
            lvl = len(m.group(1)); n_heads += 1
            doc.add_heading(m.group(2).strip(), 0 if lvl == 1 and n_heads == 1 else min(lvl - 1, 9) or 1)
            i += 1; continue
        if ln.startswith("|") and i + 1 < len(lines) and re.match(r"^\|(\s*:?-+:?\s*\|)+\s*$", lines[i + 1]):
            head = cells(ln); rows = []
            i += 2
            while i < len(lines) and lines[i].startswith("|"):
                rows.append(cells(lines[i])); i += 1
            t = doc.add_table(rows=1, cols=len(head))
            if TBL:
                t.style = TBL
            for c, h in zip(t.rows[0].cells, head):
                c.text = ""; inline(c.paragraphs[0], h); shade(c, "D9E2F3")
                for r in c.paragraphs[0].runs:
                    r.bold = True
            for row in rows:
                cs = t.add_row().cells
                for c, v in zip(cs, row + [""] * (len(head) - len(row))):
                    c.text = ""; inline(c.paragraphs[0], v)
            n_tables += 1
            doc.add_paragraph()
            continue
        m = re.match(r"^(\s*)([-*]|\d+\.)\s+(.*)", ln)
        if m:
            numbered = m.group(2)[0].isdigit()
            p = doc.add_paragraph(style=(NUM if numbered else BUL)) if (NUM if numbered else BUL) else doc.add_paragraph()
            if not (NUM if numbered else BUL):
                p.add_run(m.group(2) + " ")
            inline(p, m.group(3)); i += 1; continue
        if ln.strip():
            para = [ln.strip()]
            i += 1
            while i < len(lines) and lines[i].strip() and not re.match(r"^(#|\||```|\s*([-*]|\d+\.)\s)", lines[i]):
                para.append(lines[i].strip()); i += 1
            text = " ".join(para)
            p = doc.add_paragraph()
            if text.startswith("_") and text.endswith("_"):
                inline(p, text[1:-1])
                for r in p.runs:
                    r.italic = True
            else:
                inline(p, text)
            continue
        i += 1
    out.parent.mkdir(parents=True, exist_ok=True)
    doc.save(out)
    print(f"{out}: {n_heads} headings, {n_tables} tables" + (f" (template {Path(tpl).name})" if tpl else ""))


if __name__ == "__main__":
    main()
