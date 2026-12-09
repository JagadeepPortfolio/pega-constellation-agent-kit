# Rule read-back: known traps

Scope: traps that make a Pega Infinity '25 read-back report the wrong thing: rules that were never saved, rules that
share a name, batch reads that fail half-way, and rules App Studio does not list. The `SKILL.md` Principles give the
short rules; these entries add the symptoms and the checks.

Entries:
1. A rule logged as "created" does not exist later
2. Read-back says a rule exists when only its namesake does
3. Batch flow read-backs fail on half the flows
4. A rule built in Dev Studio is missing in App Studio

## Entries

### 1. A rule logged as "created" does not exist later
- **Symptom:** validate rules (or a `Code-Pega-List` data transform opened from a data page's open-rule icon) were logged as created. Hours later a search finds nothing.
- **Cause:** "Create and open" shows the Edit form with an `[Available]` header that looks exactly like a saved rule. Only Save persists it; the create script never pressed Save.
- **Fix:** after every create, press Save. Open existing rules by key, not by header search: `pega.desktop.openRuleByClassAndName("CLASS!NAME","Rule-Obj-...")` (instance name first, rule class second).
- **Verify:** the form now shows a **Delete** button, and `ds_search "<name>"` (from `scripts/dsf-lib.sh`) finds it. Do not record "created" before both checks pass.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 2. Read-back says a rule exists when only its namesake does
- **Symptom:** a flow, a flow action and a view share one name. The read-back reports all three exist, but only the flow does.
- **Cause:** the read-back helpers (`scripts/ds_xml.sh`, `openRuleByClassAndName`) resolve the open frame by rule ID, not by rule type. They returned the already-open form of another type.
- **Fix:** for same-named rules, Close All (Currently open menu) before each read, and pass the CLASS and RULETYPE to `scripts/ds_xml.sh`. Never close a dirty form of the human's.
- **Verify:** assert `<pxObjClass>` in each XML (`Rule-Obj-Flow`, `Rule-Obj-FlowAction`, `Rule-UI-View`) before you report the rule as present.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 3. Batch flow read-backs fail on half the flows
- **Symptom:** `scripts/ds_flow_xml.sh` run for many flows in a row fails on about half of them with `Cannot read properties of undefined (reading 'click')`.
- **Cause:** the Actions button belonged to a form that had not rendered yet, or was hidden behind another document tab.
- **Fix:** use `scripts/ds_flow_baseline.sh OUTDIR CLASS FLOW...`, which runs Close All between reads (`scripts/ds_view_baseline.sh` does the same for views).
- **Verify:** OUTDIR holds one XML per flow, and `scripts/flow_xml_parse.py` parses each one.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 4. A rule built in Dev Studio is missing in App Studio
- **Symptom:** you look for a rule in App Studio to read or reuse it, and it is not listed.
- **Cause:** App Studio only lists what fits its own model:
  - views created in Dev Studio do not appear under UX › Other Views;
  - "+ ACTION › Process" hides a process that is already used in the case type (a process can sit in one stage only).
- **Fix:** read such rules in Dev Studio (`scripts/ds_view_xml.sh`, `scripts/ds_flow_xml.sh`). To create a flow action and view on embedded-page fields, use App Studio "Collect information"; the Dev Studio view field picker cannot drill into embedded pages.
- **Verify:** the Dev Studio read-back shows the rule, with the expected class.
- Source: [PROVEN] · Applies to: Infinity '25 App Studio and Dev Studio

## Rules
- After a view change, the App Studio read-back the recipe prints (fields, columns, required flags, "SAVED" with no error text) is enough. A `scripts/ds_view_xml.sh` read costs about 40 s per view; run it only when the output is ambiguous ("..." rows, no SAVED line) or a runtime test fails. Source: [PROVEN]
- If the Dev Studio Switch Application submenu cannot be read by `scripts/switchapp.sh`, ask the human to switch applications rather than retrying. Source: [PROVEN]
