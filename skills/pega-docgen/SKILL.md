---
name: pega-docgen
description: >-
  Generate and edit Pega solution and test documents as Word files: in-place python-docx editing
  in the document's own style (clone label/paragraph/bullet, refuse re-apply, back up first), dump a docx's structure,
  build a regression/test evidence document from screenshots. Use when a design doc or test evidence doc must be
  produced or updated. Trigger phrases: "update the solution doc", "build the test evidence doc", "/pega-docgen".
---

# Pega docgen (python-docx)

## Setup
```bash
python3 -m venv "$KIT_ROOT/tools/.venv-doc" && "$KIT_ROOT/tools/.venv-doc/bin/pip" install python-docx
```

## Method
- **Dump first:** `tools/soldoc/docx_dump.py` shows paragraphs and styles. Edit in the document's own styles.
- **In-place edits:** back up first. Clone an existing label, paragraph or bullet. Refuse to apply the same edit twice.
- **Content is the project's:** generators read content modules you write per project. Templates and the App Spec arrive in P3.

## Tools
- `generators/gen_design_docs.py SPEC.yaml`: writes `$PEGA_WORKDIR/DESIGN.md`, the solution design skeleton from the App Spec (Mermaid ERD and stage flow, data model, case design, security matrix, data pages, reports, integrations, configuration, decisions). Convert it to Word with `tools/soldoc/md_to_docx.py DESIGN.md OUT.docx [--template YOUR.docx]` (keeps the template's styles and page setup). Mermaid diagrams arrive as a note plus their source: render them to images and replace the note.
- `tools/soldoc/docx_dump.py`: structure dump.
- `tools/testdoc/build_evidence.py`: the test evidence document. It reads `scenarios.json` and the run folder (`runs/<ID>.json`, `<ID>.shots.tsv`, `img/`, `ISSUES.md`) and writes a summary, findings, then the steps and captioned screenshots per scenario.

## References
- `references/lessons.md`: known traps as symptom → cause → fix → verify.

## Scripts
<!-- scripts:start -->
This skill owns no scripts.
<!-- scripts:end -->
