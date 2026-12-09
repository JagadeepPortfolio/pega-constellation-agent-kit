---
name: pega-devstudio-forms
description: >-
  Build and read Pega Infinity '25 Dev Studio rule forms through the gstack browser with tested scripts, without the
  authoring plugin: create rules into the right context and ruleset, Save As, set any form field by name, report
  definitions (columns, filters, Use null if empty, class joins, associations), list data pages sourced by reports and
  their Run output, associations, flow read-back from the rule XML, declare expressions, data transforms, and the
  security chain (role, access of role to object, access group, operator). Use for browser-only Pega builds and to
  verify (read back) rules the user configured by hand. Trigger phrases: "create the report definition", "make a data
  page", "read back the flow", "Save As the rule", "build it in Dev Studio", "/pega-devstudio-forms".
---

# Pega Dev Studio rule forms (browser-only builds)

Companion skills:
- `pega-browser-driver` provides `pega-lib.sh` (`$B`, `devframe`, `gadget`), `createmenu.sh`, operators, work queues and deletes;
- `pega-dx-runtime-test` proves behaviour through the DX API from a portal tab;
- `pega-build-session` covers session protocol and checkpoints (it has a browser-only mode).

This skill grew out of the MyApp build (2026-11-03 to 05), where every rule was built through the browser.

## Setup (once per project)
```sh
export PEGA_CTX='MYAPP!01.01.01'   # value of the application-context radio on Create / Save As forms
export PEGA_RS=MYAPP PEGA_RSV=01-01-03
S=$KIT_ROOT/scripts
```
- Keep these in `config/pega.env` (`scripts/dsf.env` loads and checks it).
- The browser is the user's headed gstack daemon (see `pega-lib.sh` for `PEGA_BROWSE_STATE`).
- Check the instance is up first: `curl -s -o /dev/null -w '%{http_code}' <host>/prweb/`.

## Scripts (`$KIT_ROOT/scripts/`)
**FRAME|RULEID:** these scripts accept a gadget frame name, or a rule ID. Given a rule ID, they activate its Dev Studio tab and find the gadget. `ds_open` falls back to opening the rule.

**Status codes in the table below:**
- ✔ = proven as a script.
- ◐ = every step was proven by hand, then assembled into the script; not yet run end to end as a script.

| Script | Does | Status |
|---|---|---|
| `dsf-lib.sh` | `mjs` (prints the LAST line only), `pega_tab`, `to_devstudio`, `ds_search`, `ds_tab` (exact label, then prefix), `ds_gadget_for`, `ds_resolve`, `ds_open RULEID [CLASS] [RULETYPE]` (with CLASS the open form must show `CL: CLASS ID: RULEID`, fixed 2026-11-05 for same-named rules like pyDefault), `ds_btn`, `ds_banner`, `modal` | ✔ |
| `ds_rule_create.sh MENU ITEM LABEL CLASS [RS] [VER]` | Create menu → label → context radio (JS click) → class → exact-text ruleset/version → refuses if the ruleset differs → Create and open | ✔ RD, DP, DT, When, Association, Notification |
| `ds_setn.sh FRAME 'NAMESUFFIX' VALUE [notab]` | Set an input by the END of its `name` (e.g. `pyUIFields$l2$ppyFieldName`): JS focus + select, **check activeElement**, then type and Tab. Never types blind. | ✔ |
| `ds_saveas.sh RULEID "NEW LABEL" [CLASS]` | Save As into PEGA_CTX/RS/RSV (the unlabelled arrow button right of Save) | ◐ |
| `ds_rd.sh RULEID show\|col\|filter\|nullif\|join\|param\|save …` | Report definition: read the config, or set columns, filters, Use-null-if-empty, class joins with conditions, parameters | show ✔, rest ◐ |
| `ds_dp_rd.sh FRAME REPORT PARAM [DESC]` | New data page → List · source Report definition · one required param mapped `param.X` · Save | ✔ |
| `ds_dp_run.sh FRAME VALUE [TABPREFIX]` | Actions › Run with the first param, expand every `pxResults(n)`, print the row values (`KEEP=1` keeps the tab) | ✔ |
| `ds_assoc.sh NAME SRC "TARGET LABEL" TARGETCLASS FKPROP` | Association with three autocomplete picks (real click on the marked suggestion) + XML check | ◐ |
| `ds_xml.sh RULEID [CLASS] [RULETYPE]` | Actions › View XML → file (`DSF_XML_OUT`), closes the tab | ✔ |
| `ds_flow_xml.sh FLOWID [CLASS]` | **Flow read-back:** every shape + every connector `FROM -> TO [result]` from the XML | ✔ |
| `ds_flow_shapes.sh FLOWID` (`ALLF=true`) | Double-clicks labelled shapes and dumps dialog fields (decision expression, routing), cancels every dialog | ✔ |
| `ds_view_xml.sh VIEW [CLASS]` | Constellation view → `pxViewMetadata` (fields, visibility/required, data-reference params) | ✔ |
| `ds_declare_expr.sh TARGET CLASS EXPR` / `ds_de_value.sh TARGET EXPR` | Declare Expression create / set "Value of" | ✔ |
| `ds_dt_lib.sh` / `ds_dt_rows.sh TAB` / `ds_dt_run_case.sh DT_TAB CASEID 'P1\|P2'` | Data transform rows (set by name), dump, run on a copy of a case | ✔ |
| `ds_find_form.sh ID` / `ds_find_text.sh TEXT` / `ds_search_list.sh TEXT [TYPEREGEX]` | Locate open forms / search results | ✔ |
| `ds_fa_validate.sh FLOWACTION CLASS VALIDATERULE` | Open a flow action by key, Validation tab › Validate (`pyValidateActivity`) = rule, Save, print the saved value | ✔ (MyApp2 2026-11-07) |
| `ds_delete_checked.sh search\|data KEY ID CLASSRE [REASON]` | **User-approved deletes only.** Opens ONE rule/data instance, asserts `ID:` + a class regex in the form header, Delete, confirms the in-page modal (memo filled). Refuses if forms are dirty or the header doesn't match | ✔ (10 rules, 2026-11-07) |
| `ds_view_baseline.sh OUTDIR CLASS VIEW…` | READ-ONLY: `pxViewMetadata` of many views (Close All between reads) → OUTDIR/<VIEW>.json | ✔ |

## Recipes (all proven on '25)
- **Open a rule deterministically:** `pega.desktop.openRuleByClassAndName("CLASS!NAME", "Rule-Obj-…")` (upper case is fine). Header search misses rules created minutes ago. `pega.desktop.openRule(key)` needs the full pzInsKey with its timestamp.
- **Report through a link table (many-to-many):**
  - Data Access › real-click "Add class join".
  - `COV` = link class on `COV.<Ref>.pyGUID = .pyGUID`. An App Studio data-reference FK is `.<Field>.pyGUID`; read it on the association form.
  - Then `J` = target class on `J.pyGUID = COV.<OtherRef>.pyGUID`. A join condition may reference an earlier prefix.
  - Filter `J.Code = Param.Code`, and tick Remove duplicate rows.
- **Case report on a data reference:** filter `.Asset.pyGUID` directly. It's the association FK and already a column, so there's no need to optimise an embedded copy.
- **Count lookup:** a LIST data page from the report, read through `.pxResultCount`. No summarize column and no response transform needed.
- **"Use null if empty" on report filters:**
  - ON: a blank parameter becomes `IS NULL`, which returns nothing. Right for key filters.
  - OFF: the filter is dropped and the guardrail ParamReferenceInFilter fires. Justify it, and make the key parameter required on the data page.
  - The Options links run one per column first, then one per filter.
- **Fields from a related class for DX consumers:** use an **association**, not a class join. In the report, typing column `Assoc.Prop` auto-lists the association. On the data page, tick Allow querying any column. DX then needs `query.select:[{field:"Assoc:Prop"}]` (colon). Joined values show in Dev Studio Run under `pxPages(Assoc)`.
- **Security chain** (verify each record; data records are tagged with the current app's ruleset):
  1. Access Role Name: label "X" gives identifier `APP:X`. Don't type "APP:X" as the label, or the identifier becomes `APP:APPX`. Save first, then Manage dependent roles.
  2. Access of Role to Object per class. **Verify on the role form:** Actions › Refresh, then the Access Class grid (class + levels). AROs aren't found by search.
  3. Access Group: Create gives name + label; then application name/version, `pyUserRoles$l1`, optional portal. An API-only group needs no portal.
  4. Operator: `scripts/mkop.sh` (pega-security-setup), then reopen it and read Profile / Work / Security.

- **Validate rules (proven 2026-11-07):** condition = TRUE when INVALID; message = quoted literal. A page-list property turns into `.List()` = validate EACH row (never runs for 0 rows). A page (e.g. a data reference) inside a page list can't be a row property ("call a separate validate rule on the page list property") → row-level validate rule on the row class. List size = `@LengthOfPageList(.List)` (Function Utilities LengthOfPageList; `@countInPageList("<row class>","pxObjClass",.List)` also works). Put list-level checks on an off-screen case property (e.g. `.pyDescription`) – Constellation shows them in the form banner. Attach on the flow action Validation tab (`pyValidateActivity`, `ds_fa_validate.sh`). App Studio may regenerate the flow action – re-check after App Studio saves. A pre-added blank row counts as a row: pair the count rule with a Required table column.
- **Data transforms:** inside "For Each Page In", tick **"Also use each page as source context"** (`pyProperties$lN$ppyUpdateSourceContext`) or `.Prop` sources resolve on the primary page (save error "Property <Work class>.X is undefined"); use `Primary.` for case values. `D_X.pxResults(n).Prop` / `@IndexInPageList(..., D_X.pxResults)` need a **Pages & Classes** row (`D_X.pxResults` = row class) – else "@baseclass.Prop is undefined". A Constellation case type may have **no pyDefault** of its own (opening by key shows Work-Cover-) → create it on the case class with **Call superclass data transform** ticked.
- **Read case data without the portal UI:** DX `cases/<WORKPOOL> <ID>?viewType=full` returns 400 on many cases; `ds_dt_run_case.sh` runs any open DT on a COPY of the case and prints properties from the result XML (nothing saved; first occurrence per name).
- **Flow action of a Constellation create step:** the create-stage form step uses flow action **Create** on the case class (read the flow XML: `<pyFlowAction>`), not the step name.

## Hand to the user (automation can't do these) with exact values
- **When rules:** the Conditions-tab builder row always validates ("Select a valid field"). The Advanced tab alone doesn't save, and deleting the row clears both. Create the shell, then the user enters the condition.
- **Pickers:** tree pickers and condition-builder rows, App Studio embedded "collapsed" rows, dragging view fields into order.
- **Flow-shape edits** in the modeler: add Decision / Utility / Create Case shapes, connectors. Read them back afterwards with `ds_flow_xml.sh`.
- **The ARO create form's Role Name autocomplete:** if `ds_setn` reports `nf`, ask the user.
- **Secrets** (OAuth client secret, passwords other than the agreed test one) stay with the user.

## Gotchas
- `mjs` returns only the last output line, so join multi-line results with `" ;; "`.
- Hidden gadgets have height 0, so activate the document tab first (`ds_tab` / `ds_resolve`). Tab labels are rule IDs cut at about 13 characters.
- **A timed-out click followed by typing writes into the previous field.** Always use `ds_setn`, which checks focus first.
- In a Run tab, never click the `pxResults` **link**: it opens the platform property rule. Use the "Expand" link before it.
- **"Create and open" leaves the rule UNSAVED** (seen on Notification, Validate, Data Transform): the Edit header with `[Available]` looks saved but isn't. Press Save, then confirm a **Delete** button on the form and a `ds_search` hit before logging "created". Open existing rules by key with `pega.desktop.openRuleByClassAndName("CLASS!NAME","Rule-Obj-…")` (argument order: insName, objClass).
- Never press Escape inside report join / Edit-conditions dialogs or App Studio dialogs: it closes them.
- Dev Studio "Close All" (Currently open menu) before batch reads and before re-reading a rule another studio changed: an already-open tab returns STALE XML. Check `pega.u.d.isFormDirty(true)` on every gadget first – never close a dirty form of the user's.
- A Save that seems to work: always look at the banner (`ds_banner`) and read the values back after Actions › Refresh.

## References
- `references/lessons.md`: known traps as symptom → cause → fix → verify.

## All scripts owned by this skill
<!-- scripts:start -->
Scripts owned by this skill (40), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/brrows.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/delbatch.sh` | KEYFILE LOGFILE "REASON" — user-approved batch deletion (option 1); reloads Dev Studio every 15 rules |
| `scripts/delclass.sh` | CLASSNAME — user-approved (option 2) Delete a Class wizard run; skips the reference search. |
| `scripts/delclass_safe.sh` | CLASSNAME - project copy of the skill's delclass.sh (no fixed tab). Aborts unless the wizard's delete list |
| `scripts/delrule.sh` | "<pzInsKey>"  — user-approved (option 1) deletion of one Blueprint rule in Dev Studio: |
| `scripts/ds_appsetting.sh` | NAME VALUE [CATEGORY]  (2026-11-07) — create an Application Settings rule (Owning ruleset = $PEGA_RS, e.g. PEGA_APP=MyApp2) |
| `scripts/ds_appsetting_set.sh` | NAME VALUE — change the value of an EXISTING Application Settings rule (owning ruleset $PEGA_RS): open by key |
| `scripts/ds_assoc.sh` | NAME SOURCECLASS "TARGET LABEL" TARGETCLASS FKPROP [TARGETKEYLABEL] — create an Association (Data Model › Association) |
| `scripts/ds_checkout_lib.sh` | — check-out / check-in for Dev Studio rule forms (developer enabled check-out on ALL rulesets, 2026-11-12). |
| `scripts/ds_constraints_lib.sh` | — helpers for a Dev Studio Constraints rule form (2026-11-07, MyApp2 ScoreRanges). Source after as-lib.sh; set CF=<gadget frame>. |
| `scripts/ds_de_sumof.sh` | TARGET CLASS ".List().Prop"  (2026-11-07) — Declare Expression "Sum of" in $PEGA_RS $PEGA_RSV (PEGA_APP=MyApp2): |
| `scripts/ds_de_value.sh` | TARGET "EXPRESSION" — on an OPEN Declare Expression form (ID TARGET, e.g. .LeadDays): set "Value of" EXPRESSION, |
| `scripts/ds_declare_expr.sh` | TARGET CLASS "EXPRESSION" [RULESET] [VERSION] |
| `scripts/ds_delete_checked.sh` | MODE KEY ID CLASSRE [REASON] — USER-APPROVED deletes only (2026-11-07, MyApp2 wizard orphans). |
| `scripts/ds_dp_rd.sh` | FRAME\|RULEID REPORT PARAM ["PARAM DESC"] — configure an OPEN new Data Page form (frame FRAME, from ds_rule_create.sh "Data Model" "Data Page") |
| `scripts/ds_dt_cell.sh` | DTNAME CLASS 'CELLREGEX' 'NEWVALUE' [NTH] — Decision table (MyAppDelegated, check-out ruleset): open by class+name, |
| `scripts/ds_dt_checkin.sh` | DTNAME "comment" — Save + Check in the checked-out decision table DTNAME (MyAppDelegated). Prints banner + buttons after. |
| `scripts/ds_dt_create.sh` | "LABEL" CLASS [RULESET] [VERSION] |
| `scripts/ds_dt_lib.sh` | — helpers to EDIT rows of an open Dev Studio Data Transform (Definition grid). Source it, then set DTF. |
| `scripts/ds_dt_run_case.sh` | DT_TAB_LABEL CASEID "Prop1\|Prop2\|..." — run an OPEN data transform (Dev Studio tab label, e.g. InitializeReview) |
| `scripts/ds_fa_post.sh` | FLOWACTION CLASS DATATRANSFORM [FIELDSUFFIX] — open a flow action by key, Action tab, set the |
| `scripts/ds_fa_prepost.sh` | FLOWACTION CLASS PRE_DT\|- POST_DT\|- — set a flow action's pre-processing (pyPreProcessingTransformRule) and/or |
| `scripts/ds_fa_saveas_same.sh` | FLOWACTION CLASS — Save As a flow action into PEGA_CTX/PEGA_RS/PEGA_RSV keeping label + identifier |
| `scripts/ds_fa_validate.sh` | FLOWACTION CLASS VALIDATERULE — open a flow action (Dev Studio search, row type "Flow Action" + CLASS), |
| `scripts/ds_form_inputs.js` | — READ-ONLY: list every visible-or-hidden text input/select in the current rule-form frame as name=value (skips empty). 2026-11-07 |
| `scripts/ds_justify.sh` | RULEKEY RULETYPE "Warning name=justification\|Warning name=justification" ["checkin comment"] |
| `scripts/ds_optimize_prop.sh` | CLASS PROP — "Optimize for reporting" on a TOP-LEVEL property of a class mapped to a table (e.g. case class). |
| `scripts/ds_rd.sh` | FRAME\|RULEID COMMAND … — Report Definition form helper (opens RULEID via search if not open; create it with ds_rule_create.sh "Reports" "Report Definition" LABEL CLASS). |
| `scripts/ds_rule_create.sh` | "MENU" "ITEM" "LABEL" CLASS [RULESET] [VERSION] |
| `scripts/ds_saveas.sh` | RULEID "NEW LABEL" [CLASS] — (env SAVEAS_CLASS = new Apply-to class) Save As of an existing rule into PEGA_CTX / PEGA_RS / PEGA_RSV (identifier follows the label). |
| `scripts/ds_saveas_class.sh` | SRC_CLASS SRC_ID RULETYPE "NEW LABEL" TARGET_CLASS — Save As a rule into another class (MyApp context/ruleset from dsf.env). |
| `scripts/ds_saveas_same.sh` | RULEID CLASS [RULETYPE=Rule-Obj-FlowAction] — Save As a rule into PEGA_CTX/PEGA_RS/PEGA_RSV keeping label + identifier |
| `scripts/ds_search_list.sh` | "TEXT" [TYPEFILTER] — READ-ONLY: Dev Studio search, print result rows "name \| type \| class \| ruleset" (filtered by regex TYPEFILTER on the row text). |
| `scripts/ds_setn.sh` | FRAME\|RULEID 'NAMESUFFIX' 'VALUE' [notab] — set a Dev Studio form input by the END of its name attribute |
| `scripts/ds_validate_lib.sh` | — helpers for a Dev Studio Validate rule form (proven on a build instance). |
| `scripts/dsave.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/optprop.sh` | "<property pzInsKey>" — Optimize for reporting (expose column) on every eligible reference class of the organization (PEGA_ORG) |
| `scripts/reparent.sh` | CLASSKEYNAME NEWPARENT  — open class rule in Dev Studio, set directed parent, save |
| `scripts/save.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/setbo25.sh` | "<app link label prefix>" BUILTON_APP VERSION — current Dev Studio app: open Definition, set built-on (e.g. MyOrgEnterprise 01.01.01), save |
<!-- scripts:end -->
