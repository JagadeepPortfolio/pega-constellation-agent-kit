---
name: pega-rule-readback
description: >-
  Verify Pega Infinity '25 rules after any change, by reading them back through the browser: rule
  XML, flow shapes and connectors, data transform rows, report definition settings, data page Run output, view
  metadata, property lists, ruleset versions. Use after every create/save, after the human configures something by
  hand, and before building on an earlier result. Trigger phrases: "read it back", "did it save", "check the flow",
  "/pega-rule-readback".
---

# Pega rule read-back

> **Status (v0.1-draft):** the scripts were proven on Pega Infinity '25 during a reference build, then ported zsh → bash and stub-tested. They have not been re-run on a live instance since the port. Read back every result.

## Principles
- **"Create and open" ≠ saved.** Confirm the Delete button and a search hit before logging a rule as created.
- **Close All first** when same-name rules exist (flow / flow action / view). Assert `pxObjClass` in the XML. Open tabs return stale XML.
- **App Studio read-back** printed by its own recipe is usually enough. Use XML only when the output is ambiguous.
- **Status honesty:** a read-back proves configuration, not behaviour. Behaviour needs `pega-dx-runtime-test` or `pega-ui-persona-test`.

## References
- `references/lessons.md`: known traps as symptom → cause → fix → verify.

## Scripts
<!-- scripts:start -->
Scripts owned by this skill (19), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/ds_dp_run.sh` | FRAME\|RULEID VALUE [TABPREFIX]   (KEEP=1 leaves the Run tab open) — (TABPREFIX: Dev Studio tab label prefix to activate first, e.g. D_ActiveDistr; never click the "pxResults" link |
| `scripts/ds_dp_run_multi.sh` | D_PAGE "V1\|V2\|V3" [TABPREFIX] (KEEP=1 keeps the Run tab) — READ-ONLY: like the skill ds_dp_run.sh, but fills parameter rows 1..N |
| `scripts/ds_dt_rows.sh` | TABLABEL — READ-ONLY: click an open Dev Studio rule tab (data transform) and print header + every row |
| `scripts/ds_dt_table_read.sh` | DTNAME CLASS — READ-ONLY: open a decision table by class+name (rule resolution), print header RS, |
| `scripts/ds_find_form.sh` | RULEID — READ-ONLY: print the PegaGadget frame whose open rule form has "ID: RULEID", plus its header. |
| `scripts/ds_find_text.sh` | "TEXT" — READ-ONLY: print each Dev Studio PegaGadget frame whose body text contains TEXT (+ 200 chars of context). |
| `scripts/ds_flow_baseline.sh` | OUTDIR CLASS FLOW... — READ-ONLY (2026-11-07): ds_flow_xml.sh for each flow with Close All BETWEEN reads. |
| `scripts/ds_flow_shapes.sh` | FLOWID — READ-ONLY: open a Region Review flow in Dev Studio and print each labelled shape's |
| `scripts/ds_flow_xml.sh` | FLOWID [CLASS] — READ-ONLY flow read-back from the rule XML: every shape (id:type:name) and every connector |
| `scripts/ds_picklist_check.sh` | EXPECTFILE — READ-ONLY (2026-11-07): for each line CLASS\|PROP\|N\|A · B · C, open the property in Dev Studio |
| `scripts/ds_proplist.sh` | CLASS PROP — Dev Studio: open property PROP of class CLASS from the header search and print its |
| `scripts/ds_rs_versions.sh` | RS... — READ-ONLY (2026-11-07): for each ruleset, open its Rule-RuleSet-Name form in Dev Studio, |
| `scripts/ds_view_baseline.sh` | OUTDIR CLASS VIEW... — READ-ONLY (2026-11-07): pxViewMetadata of each step view via ds_view_xml.sh, |
| `scripts/ds_view_xml.sh` | VIEWNAME [CLASS] — READ-ONLY: Dev Studio search → open the View rule (optionally the row whose class matches CLASS) |
| `scripts/ds_xml.sh` | FRAME\|RULEID [CLASS] [RULETYPE] — READ-ONLY: open rule form › Actions › View XML (new browser tab), save the XML text to $DSF_XML_OUT |
| `scripts/flow_routing_diff.py` | BEFORE_DIR AFTER_DIR — compare Pega flow XMLs (View XML text): per assignment routing, plus every shape |
| `scripts/flow_xml_parse.py` | FLOW.xml [...] — READ-ONLY parser for a Dev Studio "View XML" dump of a Rule-Obj-Flow (2026-11-09). |
| `scripts/view_tree.py` | FILE.json — print a pxViewMetadata tree (type, name, value/label, required/visibility/renderMode) |
| `scripts/xml_batch.sh` | OUTDIR "NAME\|CLASS\|RULETYPE" ... — READ-ONLY: ds_xml.sh for each rule (opens + closes its own tab only; no Close All, |
<!-- scripts:end -->
