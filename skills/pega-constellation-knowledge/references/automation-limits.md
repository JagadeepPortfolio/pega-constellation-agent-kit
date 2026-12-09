# Automation limits: what goes to the human

Scope: which Pega Infinity '25 build steps an agent driving the studio UI cannot do reliably, why, how to hand them to
the human, and how to prove the result afterwards. It also lists the steps that look manual but are scriptable, so the
agent does not hand them over by mistake, and the browser-session traps that make a script look successful when it is
not. Browser mechanics (frames, tabs, clicks) are in `skills/pega-browser-driver/references/browser-automation-recipes.md`;
read-back scripts are in the `pega-rule-readback` skill.

Contents:
- How to hand over (protocol)
- Hand to the human (table)
- Script it, but only after the human says yes (table)
- Scriptable: do not hand over (table)
- Session traps (entries)
- Build gotchas found while automating (entries)

---

## How to hand over
1. **One attempt, then hand over.** On a step listed below, try the script at most once. Do not loop on a known limit. Source: [PROVEN]
2. **Check before you say "manual".** Look at the scriptable table and the kit `scripts/` first. Several steps that look manual (validate rules, constraints, configuration rows) are scripted. Source: [PROVEN]
3. **Give exact values, in copy-ready code spans:** rule type, rule name, **class**, ruleset (and version), and for a flow the **flow name and shape**; then the tab, the field and the value or expression. Say what to click at the end (Save, Check in, Submit ×2). The human should never have to ask "which flow is this in?". Source: [PROVEN]
4. **Prepare what you can:** create the empty rule shell, open the right form, fill the scriptable fields, and stop just before the limit. Kit scripts that stop on purpose print `STOP…` or `READY:` and say what the developer types. Source: [PROVEN]
5. **Read back when the human says "done", without being asked.** Close or refresh any form you opened earlier (stale XML), then read the saved rule: XML for Dev Studio rules (`ds_xml.sh`, `ds_flow_xml.sh`), the recipe read-back for App Studio views (XML only if that output is ambiguous). Report the values you found, compare `pxUpdateDateTime` with the time of the change, and update the tracker. Source: [PROVEN]
6. **Behaviour needs a runtime test.** A read-back proves configuration only. Use `pega-dx-runtime-test` or `pega-ui-persona-test` for behaviour. Source: [PROVEN]

## Hand to the human
| Step | Why not scripted | Hand-over recipe | Read-back |
|---|---|---|---|
| **When rule condition** (Dev Studio) | A new When rule always has one Conditions-tab builder row, and its field needs an autocomplete pick. Save fails with "Select a valid field" even when the Advanced tab holds a full condition. Deleting the row also clears the Advanced condition; "Use advanced logic" does not help. | Create the shell: `scripts/ds_rule_create.sh "Decision" "When" "<Label>" <Class>`. Give the exact condition, e.g. `.Status == "Open" AND .ItemCount > 0`, and where to enter it. | `scripts/ds_xml.sh <WhenID> <Class>` (condition rows); then run the rule where it is used. |
| **Other condition-builder rows and tree pickers** (e.g. a data page parameter's Field › reference › sub-field) | Nested pickers do not respond to scripted clicks. | Give the click path and the final value. | `scripts/ds_view_xml.sh <View> <Class>` (parameters in `pxViewMetadata`) or `ds_xml.sh`. |
| **Flow shapes**: Decision, Utility, Create Case, Change stage, connector results, connector "Apply data transform", Save Data Page shape | Canvas dialogs and connector properties are not reliably scriptable. App Studio "+ Step › More › Automations" has no "Save data page", and its Run data transform Field picker shows a data reference as a leaf (no drill-down). | Flow name and class; shape type and name; each property; each connector as `FROM → TO` with its result or flow action, condition and data transform. | `scripts/ds_flow_xml.sh <Flow> <Class>` (every shape and connector). Before/after: `scripts/flow_routing_diff.py`. |
| **Work-queue routing on an assignment** | App Studio's step "Route to › Work Queue" listed only role queues of other organizations, not the application's own queues. | Dev Studio: flow › assignment shape › Routing › To work queue, queue **picked from the autocomplete**. Re-check after any later App Studio save of that step, because it regenerates the flow. | Flow XML: the queue name in `<pyCallParams><Workbasket>`. An empty `<Workbasket/>` means the name was typed, not picked. |
| **ARO Role Name** | Autocomplete input the set-by-name helper cannot target; `aro.sh` once printed "saved" without a record. | Role, class, ruleset, the five levels, description, usage. | `scripts/ds_role_grid.sh <Role>` (Access Class grid). See `security.md`. |
| **Secrets**: OAuth client secret, real passwords | The agent never types, prints or stores a secret. | `scripts/as_rest_source_fill.sh` fills the REST connection step and stops before the client secret. The human types it, and runs secret-bearing tests in their own terminal. | Runtime only: the data page Run returns rows (`scripts/ds_dp_run.sh`). |
| **Display field picker** (data reference field; table column config) | The picker does not open by script. | Field or column, and the display field name. | `ds_view_xml.sh`; a DX data view with `query.select` shows non-blank options. |
| **Dragging view fields into order** | Drag and drop. | The ordered field list per view. | App Studio recipe read-back (`vg_state` in `scripts/as-lib.sh`) or `ds_view_xml.sh`. |
| **App Studio Add field › Query** | The "List of records" radio and the "Data page" combobox ignore scripted clicks; typed text lands in the reopened Type picker. | Label, "List of records", data page, parameter mapping. | `ds_xml.sh` on the property, or the view XML. |
| **REST wizard response mapping** | Mapping is drag and drop. | The agent fills the connection step (`as_rest_source_fill.sh`); the human maps the fields. An array response needs a **List** data page first. Each wizard run creates new authentication profiles and settings: list them for clean-up. | Run the data page: mapped values present. |
| **Decision table column properties** (incl. the Return column) | The property chooser opens only on a real click + double-click on the header cell, and its inputs live in a nested modal iframe that scripts cannot reach while it loads. | Column properties, comparators, return property. Afterwards the agent fills the cells: `scripts/ds_dt_cell.sh`, then `scripts/ds_dt_checkin.sh`. | `scripts/ds_dt_table_read.sh <DT> <Class>`. |
| **Configuration decision-table rows** (App Studio configuration "Calculated value from decision table") | `scripts/as_config_dt.sh` stops with the table designer open (`READY:`): the grid cells are not plain inputs. | The human types the rows, then Submit (table) and Submit (configuration). | `ds_dt_table_read.sh`; runtime value via `D_Configuration_<id>.<Setting>`. |
| **Optimize for reporting on an embedded page property** | From the embedded class the wizard says "The containing class is mapped to pr_other". It must be started by a tree right-click (App Explorer › case type › Data Model › Property › page › field). If the embedded single-page class has no table, it fails even there. | Tree right-click by the human; better, design top-level case fields set by declare expressions (they appear in Explore Data). Top-level properties: `scripts/ds_optimize_prop.sh`. | The wizard result line; the field is listed in Explore Data. |
| **Change an Application Setting value** | The agent's permission guard treated it as changing a shared resource, even for a test-only value under a general "go ahead". | Ask the human to change it (App Studio › Settings › Application settings), or get an explicit yes for that exact change and run `scripts/ds_appsetting_set.sh`. Restore test values afterwards. | The script prints the runtime value from `D_pxGetApplicationSettingValue`. |
| **Delete authentication profiles** | Blocked by the agent's permission guard. | List the orphan profiles (name, class) for the human to delete. | Search no longer finds them; the consumers still run. |
| **Cookie consent banner** on a persona login | Accepting consent for someone needs their explicit yes. | Ask once; after the yes, `scripts/persona_check.sh` accepts it. | The portal loads. |
| **Log in again** after an inactivity timeout | The agent does not hold the developer's credentials. | Stop and ask the human to log in. | Gadgets no longer show the login page. |
| **Close the human's Dev Studio tabs** | Scripted clicks on the tab strip's Close did not close document tabs; the strip is shared with the human. | Ask the human to close tabs, or use Close All with their yes (see Session traps). | `openRuleByClassAndName` opens forms again. |
| **Merge, import submit** | Outward-facing. `scripts/merge25.sh` stops before Merge; `scripts/importapp.sh` stops on the review screen. | Show the targets / review screen; the human approves and clicks (or says yes for `domerge.sh`). | `scripts/ds_rs_versions.sh` (versions, locks); the wizard's result screen. |

## Script it, but only after the human says yes
Security records, deletes, configuration values and shared-environment changes: show the plan, get an explicit yes for
each item (a bare "yes" to a numbered list means all of them; say so before acting), then run and read back.

| Step | Script | Read-back |
|---|---|---|
| Work queue, operator, role, ARO, access group | `mkwq.sh`, `mkop.sh`, `mkrole.sh`, `aro.sh`, `setag.sh` (`pega-security-setup`) | `ds_role_grid.sh`, `ds_ag_read.sh`, `ds_op_disabled.sh` |
| Delete a rule or data instance | `ds_delete_checked.sh` (asserts the header ID and class first), `wizrun.sh` (Delete a Class) | Search no longer finds it |
| Configuration set values | `as_cfg_set.sh` | The script re-reads the list |
| Application Setting value | `ds_appsetting_set.sh` | Runtime value printed |
| Branch merge | `domerge.sh` after `merge25.sh` | `ds_rs_versions.sh` |

## Scriptable: do not hand over
| Step | Script | Note |
|---|---|---|
| Create an empty rule in the right context and ruleset | `ds_rule_create.sh` | Refuses if the ruleset differs. "Create and open" is not saved until Save. |
| Set any form field by name | `ds_setn.sh` | Checks focus first; autocompletes need a real click + type + Tab. |
| Report definition columns, filters, joins, Use null if empty | `ds_rd.sh` | Pass the FRAME for a new, unsaved rule. |
| List data page from a report; Run | `ds_dp_rd.sh`; `ds_dp_run.sh`, `ds_dp_run_multi.sh` | |
| Association | `ds_assoc.sh` | Verify the keys in the XML. |
| Save As | `ds_saveas.sh` | |
| Validate rule, including list rows | `ds_validate_lib.sh`; attach with `ds_fa_validate.sh` | Condition TRUE = invalid. |
| Constraints | `ds_constraints_lib.sh` | Create › Decision › **Constraints** (not "Declare Constraints"); the When row is mandatory. |
| Declare expression (Value of, Sum of, Result of decision table) | `ds_declare_expr.sh`, `ds_de_value.sh`, `ds_de_sumof.sh` | |
| Data transform rows | `ds_dt_lib.sh` | Read back with `ds_dt_rows.sh`. |
| Decision table: create; edit cells | `ds_rule_create.sh "Decision" "Decision Table"`; `ds_dt_cell.sh` | Column properties stay with the human. |
| App Studio view tables (columns, conditions, Disabled/Required, edit mode) | table helpers in `as-lib.sh` | |
| Configuration sets and configuration rows | `as_cfg_add.sh` | Anypicker recipe in the header. Early attempts failed; if it fails once, hand over. |
| Check-out / check-in | `ds_checkout_lib.sh` | |
| DX runtime tests | `pega-dx-runtime-test` | |
| Rule XML read-back | `ds_xml.sh`, `xml_batch.sh` | |

---

## Session traps

### Dev Studio silently opens nothing
- **Symptom:** `openRuleByClassAndName`, Save As or a new form does nothing: the menu closes and no gadget appears. `ds_xml.sh` reports "nomenu" or "no frame".
- **Cause:** too many open rule forms (about 11 to 15). Document tabs are held by the server session, so forms opened by scripts come back in every browser tab.
- **Fix:** close each form right after its read (`scripts/ds_close_own.sh "<tab text>"` closes the active tab only if its label matches). For many reads use `scripts/xml_batch.sh`. Recovery: Close All (main frame › `a[title="Currently open"]` › "Close All") with the human's yes, or ask the human to close tabs.
- **Verify:** the next `openRuleByClassAndName` opens the form.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### A read-back shows the old content
- **Symptom:** the human says they changed a rule, but the read-back shows no change (old `pxUpdateDateTime`).
- **Cause:** `ds_xml.sh` / `ds_open` reuse a form tab that was already open; it holds the version from before the change (including saves made in App Studio).
- **Fix:** close that tab or use Actions › Refresh before every read-back. Compare `pxUpdateDateTime` with the change time.
- **Verify:** `pxUpdateDateTime` is later than the change.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### "Rule not found" after a pause
- **Symptom:** header checks fail and scripts report that rules do not exist.
- **Cause:** the session timed out; gadgets load the login page ("Please log in").
- **Fix:** check the gadget body for the login text before concluding a rule is missing. If it is there, stop and ask the human to log in.
- **Verify:** the rule opens after login.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### A script acted in the human's tab
- **Symptom:** a form opens on top of the human's work, or a tab the human used is closed.
- **Cause:** the tab helper picks the **first** "Pega Dev Studio" tab. `newtab URL` creates two tabs, and `closetab N` also closes N-1 and any portal opened from it.
- **Fix:** list tabs before and after your own `newtab`; tabs that existed before are the human's. `export PEGA_TAB=<own id>` before any studio script.
- **Verify:** the tab list after the run shows the human's tabs unchanged.
- Source: [PROVEN] · Applies to: gstack browse with Infinity '25

### Every rule prints "View XML: nomenu"
- **Symptom:** `ds_xml.sh` prints "View XML: nomenu" for every rule, while forms still open in Dev Studio in the background.
- **Cause:** the tab is in App Studio.
- **Fix:** `. scripts/as-lib.sh; to_devstudio` first. The forms opened in the background are yours: read them, then close them one by one.
- **Verify:** `ds_xml.sh` writes the XML file.
- Source: [PROVEN] · Applies to: Infinity '25

### An App Studio save did not persist
- **Symptom:** the header Save in App Studio showed no error, but the change is not in the rule.
- **Cause:** not proven.
- **Fix:** always confirm an App Studio save from the saved rule (view XML, flow XML). To discard unsaved App Studio edits, close your own tab without saving.
- **Verify:** the change is in the XML with a new `pxUpdateDateTime`.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### A key press in the App Studio step panel opened the wrong list
- **Symptom:** an ArrowDown (or other key) in the step panel opens the "Set case status" list.
- **Cause:** focus was on a hidden input.
- **Fix:** never send arrow keys in the step panel; click the target, then check `document.activeElement` before typing.
- **Verify:** no status was changed (re-read the step).
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

## Rules (session)
- Fresh rules are missing from the header search for a while. Open them with `pega.desktop.openRuleByClassAndName("CLASS!NAME","Rule-…")`. Source: [PROVEN]
- Every Dev Studio form contains a hidden "Unsaved changes" dialog template; that text does not mean the form is dirty. Source: [PROVEN]
- Every "add row until N" loop needs a cap: an unsaved report resolved by ID once added about 40 blank rows. Source: [PROVEN]

---

## Build gotchas found while automating

### Report definition: names do not stick, or the rule disappears
- **Symptom:** a column or filter set by name leaves the heading blank; a new report is gone after its tab closes.
- **Cause:** column and filter names are autocompletes. "Create and open" leaves the rule unsaved until the first Save.
- **Fix:** real click + type + Tab for names (`scripts/ds_rd.sh`); Save right after creating. Delete grid rows through the outer row's delete icon. Parameter rows 2 and up have unnamed inputs: add them with the + under the grid and type by position.
- **Verify:** `ds_rd.sh <RULE> show`, and a search hit for the new rule.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### A Constraints rule does not block a Constellation form
- **Symptom:** a Constraints rule on an embedded data class lets a Create submit through. `When .IntProp != ""` is false for 0.
- **Cause:** the constraint did not fire on the form submit; `""` is coerced to 0 for numbers.
- **Fix:** for form-entry checks use a validate rule on the flow action (`ds_validate_lib.sh`, `ds_fa_validate.sh`). Keep Constraints for record saves (they fired on a DX data object PATCH).
- **Verify:** the form shows the message; a DX PATCH on the record returns the constraint message.
- Source: [PROVEN] · Applies to: Infinity '25 (Constellation, Dev Studio)

### Embedded data cannot be made read-only
- **Symptom:** an embedded data field in a Constellation view offers only Form / Combo-box display, no read-only.
- **Cause:** Constellation has no read-only setting for embedded data.
- **Fix:** make a second view on the data class with every field "Disabled: Always", and embed that one.
- **Verify:** the persona form shows the values without inputs.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio views)

## Rules (build)
- App Studio "Remove this property" deletes the field at once: no confirmation, no impact list. Check its users first. Source: [PROVEN]
- Opening the Optimize-for-reporting wizard is no check: it always lists the classes mapped to a BLOB table. Never run a script that closes all Dev Studio tabs in a shared browser; use `ds_optimize_prop.sh`. Source: [PROVEN]
- A parameterised data reference in a table row works inline: column gear › Data page › Parameters › Field › "Current context: <row class>". Source: [PROVEN]
