# Pega GenAI Blueprint gotchas

Scope: problems seen while curating a generated Blueprint by script: background generation, the AI Assistant, the
Workflow Details edit dialogs, deletes, and keyboard-driven controls. The selectors, intake traps, curation ruleset
and the full editing notes are in `skills/pega-blueprint/PLAYBOOK.md` (sections 8 and 9); this file keeps the
symptom → cause → fix → verify view and points there for detail. The scripts named here are in `tools/blueprint/`.

Entries:
- [Empty Personas or Data pages, then duplicated personas](#empty-personas-or-data-pages-then-duplicated-personas)
- [AI Assistant says done, but the rule is not attached](#the-ai-assistant-says-done-but-the-rule-is-not-attached)
- [Step edits silently fail (stacked dialogs)](#step-edits-silently-fail-stacked-dialogs)
- [A field delete breaks reports or rules](#a-field-delete-breaks-reports-or-rules)
- [The page moves by itself during a script](#the-page-moves-to-another-step-during-a-script)
- [Rules](#rules)

### Empty Personas or Data pages, then duplicated personas
- **Symptom:** right after generation, Data & Integrations and Personas look empty. Clicking Generate More on Personas
  adds a second full set ("8 Personas added" twice).
- **Cause:** opening Workflow Details starts a background run (process steps, then case data, then integrations, then
  UX) that keeps going after you leave the page. Empty means "not finished yet", not "failed".
- **Fix:** stay on Workflow Details until the progress panel finishes or "Preview my app" appears. Read the polite
  announcements ("N Personas added", "N Data Objects created") before any Generate More. Delete the duplicate set with
  the persona card's Actions › Delete.
- **Verify:** count persona cards and data objects against the announcements (`scripts/list-personas.js`,
  `tools/blueprint/bp_data_objects.py`).
- Source: [PROVEN] · Applies to: Pega GenAI Blueprint (Infinity '25 era). See PLAYBOOK §9.

### The AI Assistant says done, but the rule is not attached
- **Symptom:** the AI Assistant reports that it created *and attached* a business rule. The step does not use it, the
  rule has thresholds you did not ask for, and a follow-up summary contradicts the first. A new case field appears.
- **Cause:** the summary describes what the assistant meant to do, not what was saved. It picks its own values and
  adds fields its conditions need. The step dialog shows outcome actions but not the rule's conditions, so the rule
  looks unreadable (it is not: see Fix).
- **Fix:** snapshot the lifecycle before the prompt (`tools/blueprint/bp-lc-procs.js`). Afterwards: diff the
  lifecycle, re-open the step to check the rule and branches, read the rule on Workflow Details › **Business Rules** ›
  "Actions - <rule>" › Decision Table (close with Cancel), and check Case Data Model for new fields. Rules can be
  edited or deleted from the same menu.
- **Verify:** report only from the read-back, never from the assistant's summary.
- Source: [PROVEN] · Applies to: Pega GenAI Blueprint. See PLAYBOOK §9 "Business rules".

### Step edits silently fail (stacked dialogs)
- **Symptom:** a batch of step edits reports success, but nothing changed; several edit dialogs are open on top of
  each other.
- **Cause:** a failed Save leaves the dialog open, and the next Edit stacks a new one on top. An unscoped
  `document.querySelector('#lifecycle-step-fields-modal-notes')` then writes into the stale first dialog. Cancel does not
  close stacked dialogs; Escape closes the top one.
- **Fix:** close all dialogs first, tag the one you open, scope every selector to it, and abort (then Escape) on a
  failed save. `tools/blueprint/bp_curate.py` does this. Also: a Wait step needs Dependency **and** Wait Condition or
  Save fails silently; dropdowns need the keyboard; a step with an empty name must be renamed before Delete.
- **Verify:** `tools/blueprint/bp_curate.py verify` reads every step back.
- Source: [PROVEN] · Applies to: Pega GenAI Blueprint. See PLAYBOOK §8 "Curation learnings".

### A field delete breaks reports or rules
- **Symptom:** after a bulk delete of case fields, some reports show field IDs instead of names and "Invalid data";
  or a business rule is left with a missing condition field.
- **Cause:** a field delete reaches other artifacts. The confirm dialog lists "Impacted Reports" and says they "will
  also be deleted", but they stay, broken. The confirm does **not** mention business rules at all, so a field used in
  a rule condition goes without warning. A one-item test on a field with no impacts proves nothing.
- **Fix:** cross-reference first: `tools/blueprint/bp_review_case.py <BP>` marks each field as used (by a rule, report
  or decision step) or free. Test on the item with the worst-case impacts. Delete with
  `tools/blueprint/bp_delete_items.py` (it stops on Impacted Reports unless told otherwise; `--dry-run` shows each
  confirm and cancels). Stop on any impact the owner has not approved.
- **Verify:** after each case, `tools/blueprint/bp_after_delete_check.py <BP>`: rules, reports, decision steps and
  lifecycle unchanged, only the listed fields gone.
- Source: [PROVEN] · Applies to: Pega GenAI Blueprint. See PLAYBOOK §9 "Deleting case fields".

### The page moves to another step during a script
- **Symptom:** mid-loop the page jumps from Workflow Details to another stepper page (for example Summary), and later
  snapshots return the same counts for every case.
- **Cause:** a key press (`ArrowDown`/`Enter`) goes to whatever has focus. A failed `focus()` on a missing element is
  silent, so the keys hit another control. On a row's Actions button they could open Edit or Delete.
- **Fix:** before each key press, check the URL is the expected step and `document.activeElement` is the target
  control (`tools/blueprint/bp_curate.py case` does this). In loops, check each command's exit status and stop on
  failure. If the page moves, stop and re-read everything against a saved baseline before any write.
- **Verify:** sanity-check outputs: identical counts for different cases mean you are reading the wrong page.
- Source: [PROVEN] · Applies to: Pega GenAI Blueprint. See PLAYBOOK §9 "Keyboard-driven controls".

## Rules
- Read the state before every action, and never click twice: the human may click buttons too (for example a Generate
  More). [PROVEN]
- Keep each wait or poll short (about a minute per call) and report between polls; long silent loops get
  interrupted. [PROVEN]
- Before any bulk change, list what each item touches (Business Rules › Decision Table; Reports tab), then read back
  every area the change touched afterwards, not just the changed item. [PROVEN]
- Source for all items above: [PROVEN] · Applies to: Pega GenAI Blueprint
