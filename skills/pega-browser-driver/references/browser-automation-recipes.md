---
name: `pega-browser-driver`
description: >-
  Drive Pega Infinity '25 Dev Studio / App Studio UI through the gstack headless
  browser with tested scripts: create operators, work queues, access roles,
  retag data records to a ruleset, re-parent classes, delete rules/classes,
  optimize properties for reporting, App Studio CSV import, data object
  creation, and branch merge. Use for any Pega task done in the browser
  (data records, class edits, merges, deletes, App Studio wizards). Trigger phrases: "do it
  in Dev Studio", "merge the branch", "create operators", "import the CSV",
  "/`pega-browser-driver`".
---

# Pega browser automation (gstack browse, Pega '25)

**The browser is the build path** (the kit never uses the authoring plugin). This skill covers: data records (operators, queues, access groups), in-place class edits, branch merges, rule or class deletion, App Studio wizards, and runtime tests (see `pega-dx-runtime-test`).

**Never type the user's own credentials.** If a login page shows, stop and ask the user to sign in. Never log in as a test persona in the shared browser either, because that logs the author out; persona login tests happen in the user's private window.

## Setup
- The scripts are in `scripts/`. Every script sources `scripts/pega-lib.sh`, which sets:
  - `B`: the browse binary.
  - `BROWSE_STATE_FILE`: override it with `PEGA_BROWSE_STATE`.
  - `PEGA_TOOLS`/`S`: the scripts directory.
- Run the scripts with **zsh** when they use `${=VAR}` (merge25.sh does).
- Project-specific values come from env vars, so nothing about one project is hardcoded:
  - `PEGA_ORG` and `PEGA_DIVISION` (mkop, mkwq).
  - `PEGA_TEST_PASSWORD`: only a password the user approved for test operators, never their own.
- Start of session: run `"$B" tabs` and pick the Pega tab, because tab ids change between sessions. Then `"$B" tab <id>`.

## Frame model (detect, never hardcode)
| Surface | Where it lives | Helper |
|---|---|---|
| Dev Studio | Sometimes iframe `Developer`, sometimes top-level (for example after an instance restart) | `devframe` (main, then `Developer` if present) |
| App Studio | iframe `pxExpress` | `asframe` |
| Rule forms and wizards | `PegaGadgetNIfr`; only the active tab's is visible | `gadget "<text on the form>"` prints the frame name |

- A hidden gadget (inactive tab) reports `offsetParent=null`, and selects time out. Click its tab first.
- Studio switch: `studio "APP STUDIO"` or `studio "DEV STUDIO"`. Launch Portal → "Work Portal" opens the Constellation portal in a new tab with the same session.

## browse rules
- `@eN` refs go stale when the DOM changes. Re-snapshot right before every click. Prefer JS clicks (`[...document.querySelectorAll(...)].find(x=>x.innerText.trim()=="X").click()`) inside the frame you entered.
- `js` doesn't await promises. Use `jsawait '<promise expr>'` from pega-lib.sh (it polls `window.__r`).
- After `reload` or a restart, the browse server can be unavailable for a few seconds; wait, then run `"$B" tabs` again.
- Pega modals:
  - Escape closes the modal and discards the row; use Tab.
  - Autocomplete rows need full pointerdown/mousedown/mouseup/click events.
  - Use `browse dialog-accept` before native-confirm deletes.

## Script catalog (`scripts/`)

For Dev Studio **rule forms** (reports, data pages, associations, Save As, flow read-back, setting fields by name) use the companion skill **`pega-devstudio-forms`**.

| Script | What it does |
|---|---|
| `mkop.sh OPID "LABEL" AG UNIT WQ\|- [resume]` | Create an operator: access group, org/unit, work group, queue, password (`PEGA_TEST_PASSWORD`). Closes the tab only when there are no errors. |
| `mkwq.sh APP UNIT [resume]` | Create the `<APP>:IntegrationErrors` work queue |
| `rsfix.sh ID RULESET [open\|-] KEYTYPE` / `oprs.sh` | Retag a data record's ruleset via the header [Edit] link (`$PRH_1$ppyRuleSetName`). '25 tags new records with the *current* app's ruleset. |
| `mkrole2.sh ROLE DEP "DESC"` / `mkrole.sh` | Access role with a custom identifier and one dependent role (no branch / in branch). 2026-11-05: no longer closes all tabs. Simpler for '25 apps: label "X" auto-generates identifier `APP:X` (label "APP:X" gives `APP:APPX`) – see pega-devstudio-forms › Security chain. |
| `agrole.sh AG NEW OLD` / `setag.sh AG ROLE MANAGER` | Replace a role row on an access group; set the default portal and base role |
| `reparent.sh CLASS NEWPARENT` | In-place directed-parent change. A class can't be branched, so this bypasses review; get the user's consent first. |
| `delrule.sh KEY "REASON"` / `delbatch.sh KEYFILE LOG "REASON"` | Delete rules. Requires explicit user approval. About 40 s per rule; reloads every 15. |
| `aro.sh ROLE CLASS RULESET "LABEL" OPEN MODIFY DELETE SEARCH EXEC "DESC" "USAGE"` | Create an Access of Role to Object. AROs are unversioned, so it writes straight into RULESET (no branch); get user approval. Levels 0-5; blank = falls through to dependent roles, 0 = explicit deny. Closes the tab on success. Verify on the role form (Actions › Refresh › Access Class grid; search does not find AROs). 2026-11-05: now fails loudly when no Delete button appears (it once printed "saved" without a record). |
| `pegalog.sh [FILTER] [LINES] [LOGTYPE] [TAB]` | Newest lines of PegaRULES.log (or ALERT, SECURITYEVENT…) matching FILTER, read through the Dev Studio log viewer in the logged-in session. Read-only. Never fetch `/prweb/DiagnosticData` directly: it hangs behind HTTP Basic auth. |
| `delclass.sh CLASS` / `wizrun.sh` | Delete a Class wizard (no reference search) |
| `optprop.sh "<property key>"` | Optimize for reporting (expose a column). Set the property's Max length first, otherwise you get VARCHAR(32). |
| `mkdo.sh "Label"` | App Studio: create a local data object (its parent class list is limited to app classes, so re-parent afterwards) |
| `impstart.sh` / `impmap.sh` / `impall.sh "Label" CSV` | App Studio CSV import (Add only; target fields must be exposed columns). The upload path must be under the working directory or /private/tmp. |
| `switchapp.sh "<menu label>"` / `devswitch.sh` | Switch the Dev Studio application |
| `setbo25.sh` / `setorg.sh` / `importapp.sh` | Built-on, organization and Blueprint import helpers (from P0) |
| `merge25.sh APPNODE BRANCH` then `domerge.sh "<target>"…` | Branch merge: open the wizard and print the targets, then pick a version or "Create new version" and Merge. Never run it before the ChangeRequest is approved. |
| `clicktab.sh FRAME ROLE TEXT` | Click a visible tab or link by exact text in main/Developer/pxExpress/named frame |
| `*.js` (`ifn.js` iframe names, `bt.js` body text, `selall.js` selects, …) | `"$B" eval scripts/<f>.js` probes |

`scripts/legacy/` holds the '26-era variants; don't use them on '25.

## App Studio '25 view editor, fields and wizards (proven on a reference build, 2026-11-07/08)
Helpers live in the project lib `$PEGA_KIT_TOOLS/as-lib.sh` (`ve_open_step`, `do_form_view`, `vl_embed`, `vl_required`, and the table block `rm_row`, `ro_table`, `ed_table`, `cond`, `coldis`, `colreq`, `table_editmode`); recipe example `tools/pega/views/MyApp2-views.sh`.
- **Process and step share a name** (Blueprint import) → `ve_open_step CT "<step>" last`; the first match puts the PROCESS title in edit mode. Never type afterwards without a focus check.
- The App Studio portal sits in iframe **pxExpress** after a studio switch (`asframe`); the Data nav link is only found inside it.
- **Errored field rows** show as "..." in the Fields list: remove via that row's Remove button (tag with `data-pick`, real click). Plain `$B click @ref` on Remove did nothing.
- **Embedded page fields** can't be added one by one → form view on the data object + `vl_embed` (context = the embedded property; e.g. `.CurrentSensorReading`).
- **Tables:** click the list field NAME (Edit field panel). Add columns **one Add per column** – a multi-select Add does not keep click order. Column option labels for data references read "<label> collapsed. Arrow right to expand." (match by aria-label prefix). Conditions selects: Allow adding / editing / deleting / row re-ordering. Column gear → Disabled / Required. **Edit mode "Modal" never validates a pre-added row** – use "Table rows" when Required must hold. The last "Submit" can close the whole view editor → then header Save.
- **Data-reference dropdown with blank options** = its display field is null on the records (e.g. an e-mail field left empty) → Display field = Name (the display-field picker is not scriptable: hand it to the user).
- **Picklist field sourced by a data page:** Add Field › Picklist › Picklist options "Data page" (select `ppySourceType` = "Data page") → data page autocomplete → parameter = Field via an **anypicker** (real click on the input, then on the option) → Identifier + Display field.
- **REST data source wizard:** no POST-body editor ("Add sample request" fires a live call); sample response via file upload (path under /private/tmp); "Map from" = the array; mapping is drag-and-drop (user); an array maps only to a **List** data page (list response DT in Code-Pega-List); each run creates new connector/DT/setting copies and 3 auth profiles → repoint + approved cleanup.
- **App Studio step/decision edits can silently not persist** (a decision added in App Studio was missing in the flow XML). Always read the flow back with `ds_flow_xml.sh`, and re-check flow-action Validation after App Studio saves.

## Before running anything destructive or outward-facing
Deleting, merging, locking rulesets, re-parenting and changing data records all need the user's explicit go-ahead for that specific action. Approval earlier in the session doesn't carry over.
