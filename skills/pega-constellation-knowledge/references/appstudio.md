# App Studio gotchas (Infinity '25 Constellation)

Scope: problems seen while building a Constellation application in App Studio: case lifecycle saves, data model and
picklists, the view editor, personas, access and portals, data object records, the REST data-source wizard, and
application settings (the one settings task that has to go through Dev Studio). It also covers what breaks when App
Studio is driven by a script. The recipes and scripts live in `skills/pega-appstudio/SKILL.md`; this file explains the
traps behind them. Blueprint problems are in `blueprint.md`, Explore Data and insights in `insights.md`.

Entries:
- Lifecycle and flows: [Step save blanks Dev Studio routing](#an-app-studio-step-save-blanks-dev-studio-routing) · [Work status hidden on assignments](#work-status-is-hidden-on-constellation-assignment-dialogs)
- Data model: [Built-on data object missing from the reference picker](#a-built-on-data-object-is-missing-from-the-data-reference-picker) · [Trimming a picklist breaks a data transform](#trimming-a-picklist-breaks-a-data-transform-that-sets-the-removed-value) · [Picklist saved as one choice](#a-picklist-is-saved-with-one-long-choice) · [Data-reference dropdown shows blank options](#a-data-reference-dropdown-shows-blank-options)
- Views: [Wrong view opened for a step](#the-view-editor-opens-the-process-not-the-step) · ["…" rows](#field-rows-show-as-) · [Column order](#table-columns-come-out-in-the-wrong-order) · [Modal table skips Required](#a-modal-edit-table-does-not-validate-a-pre-added-blank-row) · [Create Case "Map fields" discarded](#create-case-map-fields-is-discarded-or-creates-extra-views)
- Personas, access, portals: [Persona on the wrong stage](#a-persona-lands-on-the-wrong-stage) · [Persona access grid](#persona-access-changes-land-in-a-managed-role-and-one-tick-is-shared) · [New portal not the login default](#a-new-portal-is-not-the-login-default) · [Todo widget hides work queues](#the-todo-widget-does-not-list-a-work-queue)
- Records: [Records grid edits not saved](#records-grid-edits-are-not-saved-or-a-row-is-deleted) · [User reference picker misses operators](#user-reference-picker-does-not-list-the-operator-you-need)
- REST wizard: [No POST body](#rest-wizard-has-no-post-body-editor) · [Array mapped to a single page](#rest-wizard-refuses-to-map-an-array-to-a-single-page) · [Duplicate rules per run](#each-rest-wizard-run-creates-new-copies)
- Settings: [Application Settings will not save](#application-settings-will-not-create-or-save)
- Scripting App Studio: [Silent header Save](#header-save-silently-did-nothing) · [Pickers and dialogs](#type-picker-picks-the-wrong-row-or-the-dialog-closes) · [Shadow DOM and frames](#scripts-cannot-find-elements-that-are-on-screen) · [Embedded fields in pickers](#field-pickers-cannot-expand-embedded-fields) · [Wrapped table cells](#a-field-is-skipped-because-a-table-cell-wrapped)
- [Rules](#rules)

## Lifecycle and flows

### An App Studio step save blanks Dev Studio routing
- **Symptom:** after you save the case type in App Studio, a case reaches an assignment and stops with "No routing
  information was provided for this assignment"; the assignment goes to the Broken Processes queue. Or a flow action
  loses its pre/post-processing data transforms or its validation.
- **Cause:** saving a step in App Studio (its view, its pre/post processing, or a table mode change such as modal to
  inline) regenerates that step's flow and flow action. Anything App Studio cannot show is written back blank: a work
  queue it does not list, a custom router, Dev Studio-only pre/post settings. Other shapes (Decision, Change stage)
  survive. It happened on several case types and several authors in one day, so it is not rare.
- **Fix:** before the save, read the stage's flow from the rule XML (`scripts/ds_flow_baseline.sh`). After the save,
  read it again and compare (`scripts/flow_routing_diff.py BEFORE AFTER`), then re-set any lost routing in Dev Studio.
  Put pre/post processing on such steps in Dev Studio (flow action form) and note why.
- **Verify:** per assignment, the routing (`Workbasket` / router parameter) and the flow action's pre/post rules match
  the baseline; run the case through the step at runtime.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

### Work status is hidden on Constellation assignment dialogs
- **Symptom:** you want a step to set the case status, but the flow Assignment dialog has no "Work status" field.
- **Cause:** in Constellation the field sits in a hidden section of the dialog.
- **Fix:** set the status on the stage instead: stage settings, "Set case status on stage entry". This stage-level
  save changed only the case type rule; no flow was regenerated and routing was untouched.
- **Verify:** compare the flows' update times and routing before and after the save; open a case and check the status
  on stage entry.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

## Data model

### A built-on data object is missing from the data reference picker
- **Symptom:** in a child application, Add Field › Data reference offers only "Define new data object". The App
  Studio Data list shows only the child app's own objects. A script reports "no option" for the target object.
- **Cause:** the picker lists only data objects on the application rule's **Cases & data › Data** list. Objects from a
  built-on application are not there until you add them.
- **Fix:** either App Studio › Library › Data objects › the tile's menu › *Add to application* (it references the
  built-on class, no copy), or Dev Studio › application rule › Cases & data › Data: type the data class (for example
  `MyOrg-Ent-Data-Location`, not the History- class), pick the suggestion, Add, Save. The application rule is not
  locked by a ruleset version, so this edit is cheap. The Library tile menu has no text: `scripts/as_kebab.js` finds it.
- **Verify:** the object shows in the App Studio Data list; add the field, then read it back as a Data reference to the
  object in the field list (`scripts/as_fields.js`).
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

### Trimming a picklist breaks a data transform that sets the removed value
- **Symptom:** after removing a value from a property's prompt list (to hide it in a dropdown), a submit that used to
  work fails with HTTP 422 "Entered value Urgent for Priority is not valid".
- **Cause:** prompt lists validate. A data transform, utility or declare expression on another path still sets the
  removed value, and the save rejects it. Read-back of the property looks fine; only the runtime path shows it.
- **Fix:** before removing a value, find every rule that sets it (data transforms, utilities, declare expressions). To
  hide an option on one view, use a separate view-only field, or a validation on that flow action, not the property
  definition. Restoring the value later is a fresh change to a shared rule and needs approval again.
- **Verify:** run every path that sets the value at runtime, the same day; `scripts/ds_picklist_check.sh` compares the
  saved choices with an expect file.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio / DX v2)

### A picklist is saved with one long choice
- **Symptom:** a picklist meant to hold "A", "B", "C" holds a single choice "A · B · C". The field list read-back looks
  the same as the plan, so nothing seems wrong.
- **Cause:** the script looped over the choices with `for v in $1` under zsh, which does not word-split.
- **Fix:** split the list line by line (`while read` over a `sed` that turns the separator into newlines), and assert
  the number of choices after saving.
- **Verify:** reopen the field's settings dialog and count the choices; `scripts/ds_picklist_check.sh`.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### A data-reference dropdown shows blank options
- **Symptom:** a data-reference field renders a dropdown with the right number of options, all blank.
- **Cause:** the reference's display field is empty on every record (for example an optional e-mail field).
- **Fix:** set the display field to a field that is always filled (Name). The field picker in that dialog is not
  scriptable, so a human sets it.
- **Verify:** open the view at runtime and read the option texts.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

## Views

### The view editor opens the process, not the step
- **Symptom:** opening a step's view lands in edit mode on the process title instead.
- **Cause:** Blueprint-generated processes often share their step's name; the first match on the page is the process.
- **Fix:** open the **last** match for the step name (`ve_open_step CT "<step>" last` in `scripts/as-lib.sh`).
- **Verify:** the editor header shows the step's view and its fields.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### Field rows show as "…"
- **Symptom:** a view's field list has rows that show only "…".
- **Cause:** the field behind the row errored (deleted, renamed or broken reference).
- **Fix:** remove the row with its Remove button (mark it, then a real click), then add the right field.
- **Verify:** the field list has no "…" rows; save, leave the case type and reopen.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### Table columns come out in the wrong order
- **Symptom:** columns added in one multi-select Add appear in a different order.
- **Cause:** a multi-select Add reorders the selection.
- **Fix:** one Add per column. A data-reference column appears in the picker as "<label> collapsed. Arrow right to expand."
- **Verify:** read the column list in the editor; `scripts/ds_view_xml.sh` for the saved order.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### A modal edit table does not validate a pre-added blank row
- **Symptom:** a table set to edit mode **Modal** with Required columns lets the user submit with an empty row.
- **Cause:** the modal validates only rows edited in the modal; a blank row added up front is never validated.
- **Fix:** use edit mode "Table rows" (inline) and mark the columns Required.
- **Verify:** at runtime, submit with an empty row and expect the Required message.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### Create Case "Map fields" is discarded or creates extra views
- **Symptom:** the Create Case step's field mapping is gone after Save, or new sections and views named after the child
  case appear.
- **Cause:** clicking a row checkbox that is scrolled out of view lands outside the dialog and closes it, discarding
  everything. Pressing the header Save while the dialog is open also discards the mapping, but the save still runs and
  the default-ticked "Add mapped fields to view" generates views. The dialog maps only whole top-level fields; an
  embedded page cannot be expanded.
- **Fix:** untick "Add mapped fields to view" first; scroll each checkbox into view and click it; click OK; reopen
  "Modify fields" to confirm, OK, then header Save. Carry scalars on the iterated row when you need nested values.
- **Verify:** leave the case type, reopen the step and check "Modify fields".
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

## Personas, access, portals

### A persona lands on the wrong stage
- **Symptom:** two personas end up swapped between stages; the script said "saved".
- **Cause:** a stage with no persona shows "+ PERSONA" in the top row. Once a stage has a persona, its link moves below
  the persona card. Counting links in the top row therefore counts only the empty stages.
- **Fix:** place personas by stage **name**: `scripts/mk_persona.sh "<Case type>" "<Stage name>" "<Persona>"` resolves
  the stage column from the header position. Removing a misplaced card (its trash icon) is an irreversible delete:
  hand it to a human.
- **Verify:** after a batch, compare each persona card's x position with its stage header.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### Persona access changes land in a managed role, and one tick is shared
- **Symptom:** unticking "View audit history" on one case type removes it on every case type.
- **Cause:** App Studio › Users › User management › persona › Access writes access-of-role-to-object rules into the
  persona's managed role (named on the access group, `<App>:<Persona>Managed`). "View audit history" is a single rule on
  the application's History- work class, shared by all case types.
- **Fix:** leave "View audit history" ticked when restricting. Script: `scripts/as_persona_access.sh "<Persona>"
  "Case Types|Data Objects" '<Row>={"Modify":true}'`. Notes: the case type dialog has only Open / Run reports / Modify /
  View audit history, with no Create tick (the portal Create menu controls creation). Data objects default to Run
  reports only, and Read falls through to the standard user role. If no step saves a data object, the defaults are
  enough. "User management" needs a real click; the grid is in the App Studio frame and rows render lazily.
- **Verify:** `scripts/ds_role_grid.sh <App>:<Persona>Managed` (open one role at a time). Data object Modify shows as
  Write instances 5.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

### A new portal is not the login default
- **Symptom:** a persona still logs in to the old portal after you added the new portal to it in App Studio.
- **Cause:** adding a persona to a portal appends the portal to the persona's access group after the existing default
  (WebPortal). The default does not change.
- **Fix:** `scripts/as_portal.sh` builds the portal; `scripts/ds_ag_default_portal.sh <AG> <Portal>` ticks the Default
  radio on the access group. The portal rule name is the portal name without spaces.
- **Verify:** `scripts/ds_ag_read.sh <AG>` (it prints which portal is the default); log in as the persona.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

### The Todo widget does not list a work queue
- **Symptom:** operators can use Get Next Work, but the portal's Todo widget ("Work Queues" ticked) shows no queue, or
  shows every queue to every operator.
- **Cause:** the Todo list reads `D_pyWorkBasketsInDefaultWorkGroup`: only queues whose work group equals the
  operator's **default** work group, not filtered by the operator's own queue list. Get Next Work uses the operator's
  own queue list, so it works either way.
- **Fix:** add a landing page with "Enable Get Next Work" and the Todo widget, put it in Main navigation, Save the
  portal. Set each queue's work group (`scripts/ds_wq_set_workgroup.sh QUEUE WORKGROUP`, an admin record: get
  approval). For per-persona queue lists, use one work group per persona.
- **Verify:** log in as each persona and read the Todo queue list.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

## Records

### Records grid edits are not saved, or a row is deleted
- **Symptom:** a script reports "saved" but the record is unchanged; or a row disappears.
- **Cause:** the data object Records grid lives in shadow DOM of the main page. A JS `.click()` on the header Save
  returns without saving. Pressing Tab from the last cell moves focus to the row's Delete icon.
- **Fix:** click a cell to put the row in edit mode, type, then real-click the header Save. Never press Tab or Enter
  after the last cell. If you leave with reverted edits, "Unsaved changes – discard?" is safe only if every edit was
  reverted.
- **Verify:** a fresh lookup, not the cached list:
  `PCore.getDataPageUtils().getPageDataAsync('D_Item','',{pyGUID:'…'},{invalidateCache:true})`, then compare the field
  and `pxUpdateDateTime`.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / DX v2)

### User reference picker does not list the operator you need
- **Symptom:** a user-reference column's search lists only a few author operators, not the application's operators,
  even after a fresh login.
- **Cause:** the picker's source is filtered (proven, reason not traced).
- **Fix:** Records › Import › "Add or update", with a CSV keyed by `pyGUID` that carries all current values plus the
  operator ID. The record is updated in place. The browser tool can only upload from the folders it permits.
- **Verify:** run the list data page: same record count, same GUIDs and creation times, new operator value.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

## REST wizard

### REST wizard has no POST body editor
- **Symptom:** the data-source wizard for a POST endpoint offers no place for a request body; "Add sample request"
  returns an "Invalid inputs" error from the target.
- **Cause:** the wizard has no body editor, and "Add sample request" fires a **live** call. An error from the target
  still proves the connection and authentication work.
- **Fix:** after the wizard, set the body in the generated request data transform:
  `Set .pyRequestData = "<json>" + Param.X + …`. The connector sends `.pyRequestData`; the data page passes its
  parameter page by default.
- **Verify:** run the data page with real parameters and read the response.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

### REST wizard refuses to map an array to a single page
- **Symptom:** mapping fails with "only fields from array can be mapped to list".
- **Cause:** if "Map from" was the response root on the first run, the data page became Single page. "Replace source"
  keeps that type.
- **Fix:** set "Map from" to the array (for example `data`), then drag each field onto a data object field (dragging
  is a human step; "+" in Fields creates fields that persist even if you cancel). If the page is already Single, change
  the data page Structure to List in Dev Studio. A list page needs its response data transform in `Code-Pega-List`; the
  form says "does not exist" otherwise. "Create and open" does not save: press Save.
- **Verify:** run the data page and check `pxResults` has one row per array element.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

### Each REST wizard run creates new copies
- **Symptom:** after a second run there are `…1` copies of the connector, data transforms and application settings,
  and new authentication profiles.
- **Cause:** every run creates a new Connect-REST rule, new request/response transforms, new base-URL and
  auth-profile settings, and three authentication profiles (one per production level). It never reuses a stored
  profile, so the secret must be typed each run. No integration classes are generated; the rules live in the data class.
- **Fix:** before the wizard, make sure the target data page will be a List and plan the request body. Afterwards,
  repoint the connector to the agreed profile ("Use authentication profile") and delete the orphans with approval
  (`scripts/ds_delete_checked.sh`; deleting authentication profiles by script may be blocked, then a human does it).
  `scripts/as_rest_source_fill.sh` fills the connection step up to the secret.
- **Verify:** search for the connector and profile names: one of each in use; run the data page.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio / Dev Studio)

## Settings

### Application Settings will not create or save
- **Symptom:** Create fails with "Owning Ruleset cannot be blank", or Save fails with "Selected category is invalid"
  and the Category box shows no suggestions.
- **Cause:** the Application Settings rule has no Apply-to class; its key is Owning Ruleset + name. Category must be
  an existing Category record.
- **Fix:** create the Category first (Create › SysAdmin › Category: name and short description; it is a data record
  with no ruleset, so add it to the product rule for packaging). Then create the setting with the owning ruleset set.
  Each production-level value input has a hidden twin: type into the visible one. Script: `scripts/ds_appsetting.sh
  NAME VALUE [CATEGORY]` creates, saves and checks; `scripts/ds_appsetting_set.sh` changes an existing value.
- **Verify:** run `D_pxGetApplicationSettingValue` with OwningRuleset and Purpose (`scripts/ds_dp_run_multi.sh`) and
  read `pySettingValue`.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

## Scripting App Studio

### Header Save silently did nothing
- **Symptom:** view edits are gone the next time you open the case type, though the script clicked Save.
- **Cause:** the snapshot ref for the case type header Save matched several (hidden) elements and the click failed;
  the error was sent to `/dev/null`. Re-reading on the same page shows the in-memory state, not the saved one.
- **Fix:** click the visible header Save by JS (text "Save", near the top of the page) and never discard a Save's
  output. The last Submit in the view editor can close the whole editor; then use the header Save.
- **Verify:** navigate away, reopen, and read the result.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### Type picker picks the wrong row, or the dialog closes
- **Symptom:** the field type picker selects the wrong type, its filter shows "No results found", or the whole Add
  Field dialog disappears.
- **Cause:** the type picker (anypicker) ignores synthetic mouse events; Escape closes the Add Field dialog, not just
  the picker.
- **Fix:** mark the `li[role=treeitem]`, scroll it into view, then a real click (`scripts/as_pick.js`). Close the
  dialog with Cancel. Probe a new field type's dialog once before adding it to plans.
- **Verify:** read the field list back against the plan (`scripts/as_fields.js`).
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### Scripts cannot find elements that are on screen
- **Symptom:** `innerText` and `querySelector` miss a dialog or grid you can see; a "modal open?" check is true with
  no modal; a link in a long Data list is not found.
- **Cause:** newer App Studio dialogs (Configure Primary Fields, Records grid, portal editors) are web components in a
  shadow root. App Studio is top level after the studio switcher but inside an iframe after a reload. Empty
  `[role=dialog]` leftovers stay in the DOM. Long lists render only visible rows.
- **Fix:** walk shadow roots and set a marker attribute, then real-click it (`scripts/as_shadowmark.js`,
  `scripts/as_sbtn.js`); re-resolve the frame after any reload; count only dialogs that contain text; filter long
  lists with their search box first. Confirm a page by its state (heading plus an expected button), not by text.
- **Verify:** the marker finds exactly one element before you click.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### Field pickers cannot expand embedded fields
- **Symptom:** a nested pick (a data page parameter field, a Condition Builder field) cannot be made; the picker shows
  "<label> collapsed…" and nothing opens.
- **Cause:** pickers list fields by **label**, and embedded rows did not expand by click, ArrowRight or Shift+Space.
  The browser tool's badge can also cover the picker's "Add N" button.
- **Fix:** hand nested picks to a human with the exact label path; click "Add N" by JS.
- **Verify:** read the saved rule XML (`scripts/ds_view_xml.sh`), not the label shown in App Studio.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

### A field is skipped because a table cell wrapped
- **Symptom:** a plan skips a field as "already exists" though it does not.
- **Cause:** field-list cells wrap ("Calculated\n Read-only"), and a stray wrapped line was parsed as a field ID.
- **Fix:** join lines before splitting rows and accept only complete rows (all cells present).
- **Verify:** finish every plan with a model-versus-live comparison.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

## Rules
- App Studio has no "Save data page" step and no Decision step: add both in the flow modeler (Dev Studio). Stage
  resolution settings are not on the App Studio stage menu; read them in the Dev Studio case designer. [PROVEN]
- A persona-only or stage-level App Studio save did not regenerate flows; a step save does. Baseline the flows before
  any step save. [PROVEN]
- A picklist sourced from a data page: Add Field › Picklist › "Data page", choose the page, map its parameters to
  fields, set Identifier and Display. Script: `scripts/as_picklist_dp.sh`. [PROVEN]
- Insights on a landing page: never on the shared home page (`pyHome`, used by every portal); give each portal its own
  landing page. See `insights.md`. [PROVEN]
- Reordering portal main navigation needs a drag: a human step. [PROVEN]
- Views created from a landing page (Create View › Table) save at once; the portal navigation saves only from Main
  navigation › Save. [PROVEN]
- Source for all items above: [PROVEN] · Applies to: Infinity '25 (App Studio)
