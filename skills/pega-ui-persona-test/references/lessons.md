# UI persona tests: known traps

Scope: traps met while driving a Pega Infinity '25 Constellation portal as a tester with `scripts/ui_lib.sh` in the
isolated persona daemon: logins, menus, form controls, screenshots and test data. The run rules (UI only, log issues
without fixing them, isolated daemon, neutral login URL) are in `SKILL.md` › Rules; the reasons are under Rules below.

Entries:
1. Later steps ran as nobody after a login that "worked"
2. A checkbox tick did not happen, and a validation test looked like a bug
3. Clicking a Create menu item does nothing
4. A new screenshot overwrote an earlier one
5. A radio button cannot be found by its group label
6. Submit is blocked although the visible required field is filled
7. A submit was lost after opening the same form twice
8. A step picks the wrong row on another server
9. The notification bell cannot be found by its label

## Entries

### 1. Later steps ran as nobody after a login that "worked"
- **Symptom:** screenshots show a portal for user "?" or a login page, and every later step produced junk evidence.
- **Cause:** the first login on a cold persona daemon often fails. The guard `ui_login X | tail -1 || continue` never fires, because `tail` exits 0.
- **Fix:** use `ui_login_must X || exit 1` (it returns non-zero unless X really signed in) and retry once. Never pipe a check into `tail` and then test the exit code.
- **Verify:** the line printed by `ui_login_must` names the expected operator before the first screenshot.
- Source: [PROVEN] · Applies to: Infinity '25 Constellation, `scripts/ui_lib.sh`

### 2. A checkbox tick did not happen, and a validation test looked like a bug
- **Symptom:** a Playwright click on the checkbox input times out, or seems to work but the box stays clear. The next step fails validation and looks like an app bug.
- **Cause:** a styled label overlays the input, so the input itself is not clickable.
- **Fix:** click `label[for=<id>]` and check that `.checked` changed. `ui_check` does both and prints `ERR ... did not toggle` otherwise.
- **Verify:** `ui_check` prints the new value; log an issue only after a verified tick.
- Source: [PROVEN] · Applies to: Infinity '25 Constellation

### 3. Clicking a Create menu item does nothing
- **Symptom:** right after login (for example after `scripts/persona_check.sh`), a JS click on the Create menu item has no effect.
- **Cause:** the Create menu was left toggled by the previous step, and a JS click does not trigger the menu item's handler.
- **Fix:** real-click `[role=menuitem]:has-text("<case type>")`, then wait for a `[role=dialog] h2` that starts with "Create ". Retry up to three times, reopening the menu if the item is not visible. `ui_create` does this.
- **Verify:** the create dialog title names the case type you asked for.
- Source: [PROVEN] · Applies to: Infinity '25 Constellation

### 4. A new screenshot overwrote an earlier one
- **Symptom:** after one screenshot was deleted, the next one replaced an existing file, and a caption pointed at the wrong image.
- **Cause:** the shot number was the file count + 1.
- **Fix:** number shots as the highest existing number + 1 (`ui_shot` does this). Never delete a shot in the middle of a run; retake it as a new number and fix the caption.
- **Verify:** the `<scenario>.shots.tsv` entries and the files in `img/<scenario>/` match one to one.
- Source: [PROVEN] · Applies to: `scripts/ui_lib.sh`

### 5. A radio button cannot be found by its group label
- **Symptom:** a selector for the radio group by `fieldset`/`legend` finds nothing.
- **Cause:** Constellation radio groups have no `fieldset` or `legend`.
- **Fix:** walk up from each radio to the closest ancestor whose text starts with the group label, then pick the option by its label. `ui_radio "<group>" "<option>"` does this.
- **Verify:** read the radio's `checked` state, or the field value on the next review screen.
- Source: [PROVEN] · Applies to: Infinity '25 Constellation

### 6. Submit is blocked although the visible required field is filled
- **Symptom:** Submit shows a required-field error after you filled the comments box.
- **Cause:** the view holds two required fields with the same label (for example two "comments" text areas from different field groups), and only the first was filled.
- **Fix:** fill every visible field that matches the label, not just the first. Scope selectors to the form, then count the matches before filling.
- **Verify:** Submit moves the case on; the review screen shows both values.
- Source: [PROVEN] · Applies to: Infinity '25 Constellation

### 7. A submit was lost after opening the same form twice
- **Symptom:** the case did not move on after a submit, or the earlier entries are missing.
- **Cause:** the script opened the same assignment twice (once by case lookup, once from the worklist). The first form's submit was not saved.
- **Fix:** open each assignment exactly once per step.
- **Verify:** the case status or stage changed after the submit (`ui_status`).
- Source: [PROVEN] · Applies to: Infinity '25 Constellation

### 8. A step picks the wrong row on another server
- **Symptom:** a run that passed on one server fails on another at a list selection or pick-list step.
- **Cause:** the reference data and its sort order differ between servers. The script relied on a fixed row name or position.
- **Fix:** select the row by the condition the step needs (status, type, first matching row), not by a name or index from another server. Log which row was picked.
- **Verify:** the screenshot caption names the picked row, and the next screen shows it.
- Source: [PROVEN] · Applies to: any multi-server test run

### 9. The notification bell cannot be found by its label
- **Symptom:** a selector for a "Notifications" button with exact text finds nothing.
- **Cause:** the bell's text includes the unread count.
- **Fix:** click the navigation button whose `innerText` contains "Notifications".
- **Verify:** the notification panel opens and lists the expected message.
- Source: [PROVEN] · Applies to: Infinity '25 Constellation

## Rules
- Tester runs go through the UI only (persona login, portal, Create, worklist or Get next work, Submit). Moving a case with the DX API skips the screens you are meant to prove. Source: [PROVEN]
- Log every problem in the issue log (`ui_issue`) and do not fix them during the run. A mid-run fix makes it unclear which version was tested. Ask the human only when blocked. Source: [PROVEN]
- Run in the isolated persona daemon (`PEGA_PERSONA_BROWSE_STATE`), so the human's studio session stays signed in. Source: [PROVEN]
- When a persona does not see an expected assignment in their worklist, check the work queues and any list tab on the case or portal before logging an issue: routing may put it there by design. Source: [PROVEN]
- A list that filters by status (for example "only active items") is good UI proof that a status changed: the item leaves the list. Source: [PROVEN]
