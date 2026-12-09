# Dev Studio forms: known traps

Scope: traps met while building and editing Pega Infinity '25 Dev Studio rule forms with the kit scripts: check-out on
rulesets, ruleset choice on create forms, editing rows of an existing report definition, checkbox and grid-icon
reads, the data page parameter popup, and losing unsaved edits. The `SKILL.md` Gotchas section
covers the general form traps (focus before typing, "Create and open" is not saved, stale XML, Escape in dialogs).

Entries:
1. A saved change does not show for other operators
2. Editing an existing report row adds blank rows
3. Actions › Refresh threw away unsaved edits
4. The create form offers only the production ruleset, or the wrong one
5. A checkbox always reads "true"
6. A grid row icon picked by position deleted a row
7. A data page source's parameter popup blocks the form

## Entries

### 1. A saved change does not show for other operators
- **Symptom:** the rule is saved and reads back correctly for you, but persona operators (and anyone else) still run the old version.
- **Cause:** check-out is enabled on the ruleset. A saved but not checked-in change lives only in the author's private copy.
- **Fix:** for every rule change, source `scripts/ds_checkout_lib.sh` after `dsf-lib.sh`, then `co_checkout FRAME` → edit → Save → `co_checkin FRAME "comment"`. Notes for scripting it:
  - The check-in dialog is not a `[role=dialog]`. It is the container of the memo textarea (`...$ppyMemo`) with its own "Check in" button. The toolbar's "Check in" button opens it; clicking the toolbar button again does nothing.
  - The tab must show Dev Studio (`to_devstudio`). After App Studio work the Dev Studio frames are hidden and buttons have no rects, so the click silently misses.
  - Configuration values edited in App Studio › Configurations are data, not rules: no check-out needed.
- **Verify:** the form shows the "Check out" button again (checked in), and a persona session sees the new behaviour.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 2. Editing an existing report row adds blank rows
- **Symptom:** `scripts/ds_rd.sh RULEID filter N ...` or `col N ...` on a report that already has rows adds three blank rows (`join` adds two) instead of setting row N.
- **Cause:** the helper's row count built `new RegExp('<pattern>')` inside a JS string literal, where `\d` became `d`. The count was always 0, so the loop kept adding rows. It is fixed in the kit: the pattern is JSON-quoted. The general trap stays: a regex passed from shell into a JS string literal loses its backslashes.
- **Fix:** to change an existing row, set it by name with `scripts/ds_setn.sh FRAME 'pyFilter$l2$ppyFilterName' VALUE` (or `'pyUIFields$l18$ppyFieldName'` for a column). For join conditions: real-click the Nth "Edit conditions" button, then `ds_setn` on `pyJoinInfo$lN$ppyFilters$ppyFilter$l1$ppyFilterName` (or `...$ppyValue`), then Submit. When you pass regexes into browser JS, JSON-quote them.
- **Verify:** `scripts/ds_rd.sh RULEID show` lists the same number of rows as before, with the new value in row N.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio report definitions

### 3. Actions › Refresh threw away unsaved edits
- **Symptom:** after Actions › Refresh, the form is back to its last saved state; an unsaved Save As copy is gone.
- **Cause:** Refresh reloads the form from the database and discards unsaved edits without any warning dialog.
- **Fix:** Save first, then Refresh to read back. On a form with stray blank rows from a failed script, it can be the quickest way back, but only when losing every unsaved edit is acceptable.
- **Verify:** the banner shows the save before you refresh (`ds_banner`).
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 4. The create form offers only the production ruleset, or the wrong one
- **Symptom:** on a Dev Studio rule create form, the "Add to ruleset" list shows only the production ruleset; or a script picked a ruleset whose name merely contains the one you wanted.
- **Cause:** the ruleset list depends on the context radio. With the access-group context selected, only the production ruleset is offered. A substring match on the option list selects the first option that contains the text.
- **Fix:** select the application context radio first (`PEGA_CTX`), then pick the ruleset and version by exact option text. `scripts/ds_rule_create.sh` does both and refuses when the selected ruleset differs from the one asked for.
- **Verify:** after Create and open and Save, the form header shows the chosen ruleset and version.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 5. A checkbox always reads "true"
- **Symptom:** a read-back reports a Dev Studio checkbox as ticked although it is clear on screen.
- **Cause:** a Pega checkbox input's `value` attribute is always "true". It says nothing about the state.
- **Fix:** read `.checked`, never `.value` or `getAttribute('value')`.
- **Verify:** toggle the box once by hand and see `.checked` follow it.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio forms

### 6. A grid row icon picked by position deleted a row
- **Symptom:** a script meant to open a row's settings removed a report filter instead.
- **Cause:** when the icon was not found by its label, a positional fallback ("the Nth icon in the row") hit the trash icon.
- **Fix:** match row icons by exact `title` or `aria-label` only. If nothing matches, abort with `ERR`; never fall back to a position.
- **Verify:** `scripts/ds_rd.sh RULEID show` lists the same rows as before the step.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio grids

### 7. A data page source's parameter popup blocks the form
- **Symptom:** after choosing a data transform as a data page source, the form does not respond to the next step.
- **Cause:** the source's parameters open in a "Parameters for <data transform>" popup that stays on top. Escape is not the way out.
- **Fix:** set the parameters, then close the popup with its own Cancel button (scope the selector to that popup), never with Escape. Then continue with the form.
- **Verify:** no popup remains open, and after Save the Definition tab shows the source with its parameters.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio data pages
