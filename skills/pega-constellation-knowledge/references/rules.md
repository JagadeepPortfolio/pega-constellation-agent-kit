# Rules: data transforms, declare expressions, validate rules, functions, decision tables

Scope: problems met while building and testing rule logic in a Pega Infinity '25 Constellation application.
It covers data transforms (For Each loops, list handling, editing the rule grid by script), declare expressions
(change tracking and chaining), validate rules on page lists, functions called from expressions, and the choice of
rule type for format checks. Decision tables are read back with `scripts/ds_dt_table_read.sh`; a decision table that
seems to fail at runtime is often a log-reading problem, see `debugging.md`. Example names (MyOrg-MyApp-Work-Request,
D_ItemList, Item) are placeholders.

Entries:
1. A declare expression does not recompute when its input is another declare expression
2. For Each in a data transform: "Property <case class>.X is undefined"
3. Data page rows in a data transform: "@baseclass.Prop is undefined"
4. Data transform rows edited by script land in the wrong field or the wrong place
5. A data transform save is rejected but nothing seems wrong
6. @IndexInPageList dedupe test never matches
7. Function call fails with "No candidates found"
8. A validate rule on a page list never fires for an empty list
9. Validate rule save error on a data reference inside a list
10. List-level validation message does not show, or a blank row passes
11. Validate rule exists but the action is never blocked

Rules: see the end of this file.

---

### 1. A declare expression does not recompute when its input is another declare expression
- **Symptom:** a calculated date or value shows a default (for example `start date + 0 days`) and never updates on
  the screen, although a build-time test gave the right result.
- **Cause:** declare expression A is "Whenever inputs change"; its input B is a declare expression that reads a data
  page (`D_ItemDetails[pyGUID:.Item.pyGUID].LeadDays`). Declare expressions that read a data page come out as
  "Whenever used", and a "Whenever used" expression raises no change event. If the UI sets A's other input first, A is
  computed once with B empty and never again. The build-time test set the inputs in a different order, so it passed.
- **Fix:** give both expressions the same mode, "Whenever used" (or test the chain on purpose). In the '25 form the
  Calculate Value option is hidden: Actions › "Use legacy expression" › Change Tracking tab. Create the rule with
  `scripts/ds_declare_expr.sh`, change the expression with `scripts/ds_de_value.sh`.
- **Verify:** set the inputs in the exact order the real view sets them, in the portal, and watch the target change
  after the last input.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, Constellation runtime)

### 2. For Each in a data transform: "Property <case class>.X is undefined"
- **Symptom:** saving a data transform with a "For Each Page In" row fails with `Property MyOrg-MyApp-Work-Request.X
  is undefined` for a property that exists on the list row class.
- **Cause:** without "Also use each page as source context", sources written as `.Prop` resolve against the primary
  page (the case), not the current row.
- **Fix:** on the For Each row tick **"Also use each page as source context"** (field `pyUpdateSourceContext`; by
  script it needs a JS click). Inside the loop, reach case values with `Primary.X`. With `scripts/ds_dt_lib.sh`:
  `dt_action PATH "For Each Page In"`, then set the checkbox and the child rows with `dt_set`.
- **Verify:** the rule saves; run it on a copy of a real case with `scripts/ds_dt_run_case.sh` and print the target
  properties.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 3. Data page rows in a data transform: "@baseclass.Prop is undefined"
- **Symptom:** a source like `D_ItemList.pxResults(1).Prop` or `@IndexInPageList(.Code,"Code",D_ItemList.pxResults)`
  fails to save with `@baseclass.Prop is undefined`.
- **Cause:** the rule form cannot infer the class of the data page's `pxResults` rows.
- **Fix:** add a Pages & Classes row `D_ItemList.pxResults` = the row class (for example `MyOrg-MyApp-Data-Item`).
- **Verify:** the rule saves; a copy-run (`scripts/ds_dt_run_case.sh`) shows the expected values.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 4. Data transform rows edited by script land in the wrong field or the wrong place
- **Symptom:** after a batch of click-and-type steps a row holds text meant for another field, a new row appears
  inside the wrong When, or a read-back shows a When with no children.
- **Cause:** (a) when a click misses, typing goes into whatever field has focus, and a batch keeps going after a
  failed step; (b) choosing the action "When" adds a child row by itself; (c) "Add a row" inserts a sibling right
  after the focused row (after a When's children; focusing a For Each adds a top-level row); (d) matching a row path
  by suffix lets `$l1$l2` also hit row 1.1.2; (e) collapsed child rows are not rendered, so a reader sees nothing.
- **Fix:** use `scripts/ds_dt_lib.sh`: `dt_add`, `dt_when`, `dt_action`, `dt_set` (sets a value by exact field name
  and fires input/change/blur; values JSON-quoted), `dt_del` for stray rows, `dt_save`. Do one step at a time, print
  `dt_acts` after every add, stop at the first missing row. Row paths are matched exactly.
- **Verify:** reopen the rule and read every row with `scripts/ds_dt_rows.sh` (it expands collapsed rows first).
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, browser automation)

### 5. A data transform save is rejected but nothing seems wrong
- **Symptom:** Save appears to do nothing; no dialog, no field marked red.
- **Cause:** save errors appear only in the form's message line. One case: a target named `pxUrgencyWorkAdjust`; the
  property is `pyUrgencyWorkAdjust`.
- **Fix:** read the message line after every save (`dt_save` in `scripts/ds_dt_lib.sh` prints it) and correct the
  named property.
- **Verify:** the message line shows no error and a Dev Studio search finds the saved rule.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 6. @IndexInPageList dedupe test never matches
- **Symptom:** a loop that adds a row only "if not already in the list" adds nothing, or only the first row; the
  rest are dropped.
- **Cause:** `@IndexInPageList(value, "Prop", .List)` returns **-1** when the value is not found (also for an empty
  list), not 0. A test `== 0` is always false. A one-entry test case hid this and supported a wrong diagnosis
  ("the list does not exist yet").
- **Fix:** test `@IndexInPageList(...) < 1` for "not found" and `> 0` for "found" (found index is 1 or more).
- **Verify:** copy-run the data transform (`scripts/ds_dt_run_case.sh`) on a case with at least two list entries
  that should both be kept. To bisect a loop that drops rows, add a temporary trace row such as
  `Primary.pyDescription = Primary.pyDescription + Param.X` and print it, then remove it.
- Source: [PROVEN] · Applies to: Infinity '25

### 7. Function call fails with "No candidates found"
- **Symptom:** saving an expression such as `@Utilities.pzGenerateUniqueID("MYAPP-ID")` fails with "Invalid
  expression or reference: No candidates found [possible function name, ruleset/version or number of parameter
  problem]". It reads like a missing or internal (pz) function, but it is not.
- **Cause:** the function's signature starts with a PublicAPI parameter (Dev Studio shows `name--(PublicAPI)`).
  Expressions must pass it explicitly.
- **Fix:** read the function's Parameters tab first. Pass `tools` as the first argument:
  `@Utilities.pzGenerateUniqueID(tools, "MYAPP-ID")`. This returns `MYAPP-ID-1`, `MYAPP-ID-2`, … from Data-UniqueID;
  pad the number in the caller if the ID format needs it.
- **Verify:** the rule saves; a copy-run returns the next number. Note: copy-runs with `scripts/ds_dt_run_case.sh`
  save nothing, but they do advance the sequence counter.
- Source: [PROVEN] · Applies to: Infinity '25

### 8. A validate rule on a page list never fires for an empty list
- **Symptom:** a "list must have at least one row" check passes with zero rows.
- **Cause:** a page-list property typed into a validate rule becomes `.List()`, which means "validate each row". With
  no rows, nothing runs.
- **Fix:** check the size on a list-level row: `@LengthOfPageList(.List) < 1` (Function Utilities, LengthOfPageList).
  `@countInPageList("<row class>","pxObjClass",.List)` also works. In a validate rule the condition is the expression
  that is TRUE when the value is INVALID. Build rows with `scripts/ds_validate_lib.sh` (`vf_addrow`, `vf_cond`).
- **Verify:** submit the action with zero rows and with one row in the portal; only the first shows the message.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, Constellation runtime)

### 9. Validate rule save error on a data reference inside a list
- **Symptom:** a row like `.List().RefPage` fails to save with "call a separate validate rule on the page list
  property".
- **Cause:** a validate rule may not reach an embedded page inside a list row.
- **Fix:** create a row-level validate rule on the row class and call it from the page-list property.
- **Verify:** the rule saves; an invalid row in the portal shows the message.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 10. List-level validation message does not show, or a blank row passes
- **Symptom:** a list-level message has no visible field to sit on; or a "required list" check passes because the
  list holds one empty row.
- **Cause:** list-level checks need a property to attach the message to. A pyDefault (or view) that adds a blank row
  makes the list non-empty.
- **Fix:** attach list-level messages to an off-screen case property such as `.pyDescription`; Constellation shows
  the message in the banner. Pair the list check with a Required column in the table (inline edit mode), so the
  blank row is caught too.
- **Verify:** in the portal, submit with only the blank row; the banner or the column shows an error.
- Source: [PROVEN] · Applies to: Infinity '25 (Constellation runtime)

### 11. Validate rule exists but the action is never blocked
- **Symptom:** the validate rule saves and is correct, but the step submits with invalid data.
- **Cause:** the rule is not attached to the flow action, or it was attached to the wrong one. The first step of a
  case runs the flow action **Create**. An App Studio save of the step can rewrite the flow action.
- **Fix:** flow action › Validation tab › `pyValidateActivity` = the validate rule. Script:
  `scripts/ds_fa_validate.sh FLOWACTION CLASS VALIDATERULE`.
- **Verify:** the script prints the saved value; re-check it after any App Studio save of that step; submit invalid
  data in the portal and see the message.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, App Studio)

---

## Rules
- Do not author Java: no Edit Validate rules (their body is Java), no activity Java steps, no custom Java functions.
  Put format checks in a validate rule on the flow action with out-of-the-box functions, for example
  `!@pxContainsViaRegex(.Code, "^[A-Z]{3}-[0-9]{6}$", false)` as the "invalid" condition. An anchored regex means a
  full match. `pxContainsViaRegex` is in the String library on '25. If a design names an Edit Validate or another
  Java-based rule, propose the no-Java alternative before building. Source: [PEGA] guardrails discourage custom Java
  (https://docs.pega.com, search "guardrail warnings") · function existence [PROVEN].
- To append rows to a list with plain Set rows in a data transform: set `Primary.List(<APPEND>).Prop` for the first
  property, then `Primary.List(<LAST>).Prop` for the others of the same row. Source: [PROVEN].
- Copy-run any data transform with list logic on a case with two or more list entries before calling it verified
  (`scripts/ds_dt_run_case.sh DT CASEID "Prop1|Prop2"`). Source: [PROVEN].
- Test declare expressions in the order the real UI sets their inputs, not in a convenient order. Source: [PROVEN].
