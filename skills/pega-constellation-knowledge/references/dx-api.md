# DX API v2: gotchas

Scope: calling the Constellation DX API v2 (`/prweb/api/application/v2/...`) to test or read a running application:
case and assignment lookups, list data views, data object create and update, and persona tests. The scripts and the
full test protocol live in the `pega-dx-runtime-test` skill (`skills/pega-dx-runtime-test/SKILL.md`). This file is the
symptom index: find the symptom, then follow the fix. Each entry says what was proven on an Infinity '25 instance.

Entries:
- Case lookup returns 404 "Case not found"
- `viewType=full` returns 400 "Invalid inputs"
- List data view does not return the related-class fields
- Create or update rejects fields with `ERROR_INVALID_REQUEST_PAYLOAD`
- A create with only `{pyGUID}` succeeds and leaves an empty record
- A browser fetch to `/prweb/api/v1/...` hangs or opens a sign-in dialog
- A negative test through DX passes, but the form would have blocked it
- Persona tests sign the developer out, or Dev Studio scripts say "not on host"
- A JSON body default in a shell script gains a stray `}`
- Rules

---

### Case lookup returns 404 "Case not found"
- **Symptom:** `GET /api/application/v2/cases/MyOrg-MyApp-Work-Request%20C-5` returns 404 for a case that exists.
- **Cause:** the case key uses the **work-pool class**, not the case-type class.
- **Fix:** key = work-pool class + space + case ID, URL-encoded: `GET /api/application/v2/cases/MyOrg-MyApp-WORK%20C-5?viewType=none`. Use `scripts/dx_full.sh` (full JSON) or `scripts/dxurl.sh` from the portal tab.
- **Verify:** the response has the status, `stageLabel` / `stageID`, `createTime` and the open assignments.
- Source: [PROVEN] · Applies to: Infinity '25 (DX v2)

### `viewType=full` returns 400 "Invalid inputs"
- **Symptom:** `GET /cases/<key>?viewType=full` returns 400 "Invalid inputs", for open and resolved cases. With `viewType=none` the `content` block is empty.
- **Cause:** not proven. `viewType=none` only returns case metadata, not case data.
- **Fix:** use `viewType=none` for the status, stage and assignments. To read case data (embedded pages, lists), run a data transform on a **copy** of the case: `scripts/ds_dt_run_case.sh DT_TAB CASEID 'Prop1|Prop2'`. Nothing is saved, but sequence counters (for example `pzGenerateUniqueID`) do advance.
- **Verify:** the script prints the first value found for each property name. Check it against what the form shows.
- Source: [PROVEN] · Applies to: Infinity '25 (DX v2, Dev Studio)

### List data view does not return the related-class fields
- **Symptom:** `POST /api/application/v2/data_views/D_ItemList` returns only the page class's own properties. Asking for a related field with the dot form (`Asset.Status`) gives 500 "Property 'Asset' does not exist on class …". With a class join, "Allow querying any column" makes the query fail: "Property 'D' does not exist".
- **Cause:** DX returns related-class fields only through an **association** (Rule-Obj-Association) on the source report, and only when the body asks for them. Class-join columns are never returned.
- **Fix:**
  1. Build the report with an association, not a class join (`scripts/ds_assoc.sh`, columns with `scripts/ds_rd.sh`).
  2. Tick "Allow querying any column" on the data page.
  3. List the fields in `query.select` with the **colon** form: `query:{select:[{field:"Name"},{field:"Asset:Status"}]}`.
  4. Give external consumers that select list.
- **Verify:** a positive call (known key → rows with the related fields filled) and a negative one (unknown key → `resultCount:0`). Detail: `pega-dx-runtime-test` › "List data views".
- Source: [PROVEN] · Applies to: Infinity '25 (DX v2, Dev Studio)

### Create or update rejects fields with `ERROR_INVALID_REQUEST_PAYLOAD`
- **Symptom:** `createDataObject` / `updateDataObject` on `D_<Object>Savable` of an App Studio data object fails with `ERROR_INVALID_REQUEST_PAYLOAD` for fields that exist on the class.
- **Cause:** DX accepts only fields that are in the object's **primary fields**. A form view under "Other views" does not count. The object's Create form embeds the "Primary fields" view.
- **Fix:** add the fields to the primary fields first (`set_primary "<label>"…` in `scripts/as-lib.sh`), then create with `{pyGUID:"<new>", Field:"…", Ref:{pyGUID:"<target>"}}` through `scripts/dxapi.sh` or `dxu` in `scripts/dxq.sh`. Data references cannot be loaded by App Studio CSV import, so seed reference fields this way.
- **Verify:** re-read the record (`dxq` in `scripts/dxq.sh`, or the data page Run with `scripts/ds_dp_run.sh`) and check every field, including the reference GUID.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio data objects, DX v2)

### A create with only `{pyGUID}` succeeds and leaves an empty record
- **Symptom:** a "probe" call with `{data:{pyGUID:"…"}}` returns success, and a new record with all fields empty appears.
- **Cause:** a payload with only the key is valid. DX creates the record.
- **Fix:** never probe with the key alone. Test payload rules on a scratch object, or delete the stray record (`deleteDataObject`, see the skill's Delete recipe) after the human approves.
- **Verify:** the record list (Records grid or data page Run) has no blank rows.
- Source: [PROVEN] · Applies to: Infinity '25 (DX v2)

### A browser fetch to `/prweb/api/v1/...` hangs or opens a sign-in dialog
- **Symptom:** `fetch('/prweb/api/v1/data/D_ItemList')` from a Dev Studio frame never resolves. curl shows `401` with `WWW-Authenticate: Basic`. A headed browser can show a native sign-in dialog.
- **Cause:** API v1 does not use the studio session. It asks for Basic authentication.
- **Fix:** never call API v1 from the shared browser. Read data with the data page Run (`scripts/ds_dp_run.sh`, `scripts/ds_dp_run_multi.sh`), the App Studio Records grid, or DX v2 from a portal tab (`scripts/dx_full.sh`, `scripts/dxurl.sh`, which reuse the portal token). If a dialog appeared, ask the human to press Cancel, and never let them type credentials into it.
- **Verify:** the replacement call returns rows; no browser dialog is open.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, DX v2)

### A negative test through DX passes, but the form would have blocked it
- **Symptom:** an assignment PATCH without a field that the view marks Required succeeds.
- **Cause:** the server does not enforce a view's **conditional** Required (an expression or a when condition). Only the client form does.
- **Fix:** test conditional Required in the portal form (`pega-ui-persona-test`). Use DX only for server-side checks: validate rules, constraints, routing, stage moves. If the rule must hold for API callers too, add a validate rule on the flow action (`scripts/ds_fa_validate.sh`).
- **Verify:** the form shows the message and blocks Submit; a DX call proves only the server-side rules.
- Source: [PROVEN] · Applies to: Infinity '25 (DX v2, Constellation views)

### Persona tests sign the developer out, or Dev Studio scripts say "not on host"
- **Symptom:** logging in as a test operator in the shared browser ends the developer's session. Or, after a persona test, a Dev Studio script fails with "PEGA_TAB is not on host".
- **Cause:** one browser profile holds one Pega session. The persona daemon setting stays in the shell and redirects later scripts.
- **Fix:**
  1. Run persona tests in a separate headless browse daemon with its own cookies: `BROWSE_STATE_FILE=<project>/.gstack-persona/browse.json`. Log in with `scripts/persona_check.sh OPERATOR`.
  2. Submit steps with `scripts/dx_act.sh CASEID ACTION '{content}'`: it GETs the assignment for the eTag (`r.headers.etag`), then PATCHes `/assignments/{ID}/actions/{ACTION}` with `If-Match`. A persona whose access group has the work queue can submit a queue assignment directly.
  3. `unset BROWSE_STATE_FILE` before running Dev Studio scripts in the same shell.
- **Verify:** the developer's studio tab is still signed in; `dx_act.sh CASEID` (no action) shows the next assignment or stage.
- Source: [PROVEN] · Applies to: Infinity '25 (DX v2, gstack browse)

### A JSON body default in a shell script gains a stray `}`
- **Symptom:** a script called with a body `'{x:1}'` sends `{x:1}}` and the call fails to parse.
- **Cause:** in both bash and zsh, `${3:-{}}` ends the expansion at the first `}`, so a given argument gets a literal `}` appended. Escaping (`${3:-\{\}}`) is not portable: bash then keeps the backslashes.
- **Fix:** put the default in a variable: `d='{}'; body=${3:-$d}`.
- **Verify:** `set -- a b '{x:1}'; echo "${3:-$d}"` prints `{x:1}`; with no third argument it prints `{}`.
- Source: [PROVEN] (bash 3.2 and zsh) · Applies to: any shell wrapper around DX calls

## Rules
- Run DX calls from a portal tab in the developer's session (Dev Studio › Launch Portal), so nobody is logged out. Setup: `pega-dx-runtime-test` › Setup. Source: [PROVEN]
- A 200 is not proof of a save. Re-read the record and any side-effect rows. Source: [PROVEN]
- Queue contents without the UI: as the persona, `POST /api/application/v2/data_views/D_WorkBasket {dataViewParameters:{WorkBasket:"<queue>"}}` lists the queue items. Source: [PROVEN]
- What a Constellation dropdown will show: `POST /data_views/D_X` with `query.select` = the display fields. All-null display values mean blank options. Source: [PROVEN]
- Imported integration operators can be disabled and answer 401 with a valid token: see `import-deploy.md`. Source: [PROVEN]
