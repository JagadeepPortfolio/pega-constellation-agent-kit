---
name: pega-dx-runtime-test
description: >-
  Runtime-test Pega Constellation behaviour (savable data pages and their save
  plans, data object create/update/delete, data views with parameters,
  validation messages) by calling the DX API v2 from an open Constellation
  portal tab, reusing the author's session so nobody is logged out. Use after
  authoring rules that only prove themselves at runtime: save plans, validate
  rules on data objects, change logs, data page parameters. Trigger phrases:
  "test the save plan", "does it actually save", "call the DX API",
  "/pega-dx-runtime-test".
---

# Pega DX runtime tests from the portal tab

**Why this skill exists:** "it compiles" is not "it works". A data page Run is read-only, and App Studio's data object **Records tab uses the legacy table editor, not the savable data page**, so neither one exercises a save plan.

## Setup (once per session)
1. In Dev Studio, go to header → Launch Portal → **Work Portal** (or the app's Constellation portal). By script: the "Launch Portal" link is in the `Developer` iframe (`devframe`), then click the menu item "Work Portal"; the new tab's URL ends `?portal=WebPortal`. It opens a new tab in the **same session**, sees branch rules on the app, and doesn't log anyone out. Never log in as another operator in the shared browser.
2. The scripts find the portal tab themselves (the first URL with `portal=`), or you can set `PEGA_PORTAL_TAB`.

## Scripts
| Script | Use |
|---|---|
| `scripts/dxurl.sh METHOD /api/application/v2/... ['body-js']` | Any endpoint, e.g. `POST /api/application/v2/data_views/D_X '{dataViewParameters:{...}}'` |
| `scripts/dxapi.sh NAME 'options-js'` | Named PCore APIs: `createDataObject`, `updateDataObject`, `deleteDataObject` with `{queryPayload:{data_view_ID:"D_XSavable"},body:{data:{...}}}` |
| `scripts/dxnames.sh n1 n2…` | Check which PCore REST API names exist |

The output is `OK <status> <json>` or `ERR <status> <method url> <json>`. Bodies are JS object literals, not strings.

## Known behaviour ('25.1.4)
- POST and PATCH go to `/api/application/v2/data/{dataViewID}` with body `{data:{...}}`.
- **Fields must be on a view of the data object.** Otherwise you get `ERROR_INVALID_REQUEST_PAYLOAD`. With no views, only `{data:{}}` or `{data:{pyGUID:"…"}}` are accepted, so build the Create/Edit views before testing field values.
- For an update, the savable page is first loaded from its source (the full record), then the payload is applied.
- Save-plan options are **first match**, in order.
- Messages added during the save plan (for example by Obj-Validate) come back as **HTTP 500 "Execution error"**. `errorDetails[].erroneousInputOutputIdentifier` names the field.
- **A 200 is not proof of a save.** Always re-read the record (`run-data-page D_X` by key: did pxUpdateDateTime change?) and any side-effect rows such as audit or change-log tables.
- **Activity save options (proven 2026-10-21):**
  - The DX data-object API does **not** commit an activity save option's deferred saves. End the activity with an explicit `Commit` (with an on-fail message).
  - `Obj-Save` does **not** stamp pxCreate*/pxUpdate*, but the stock App Studio save does. Stamp them with `Property-Set-Special`, otherwise "last updated" goes stale and a no-change test proves nothing.
  - App Studio data object tables are **fully exposed** (no BLOB). Any non-column property on a saved page makes Obj-Save fail with **no page message**, and only the Tracer shows it. Expose columns first.
  - Make every save step jump to a `Property-Set-Messages` block on failure (Field must be non-blank, e.g. `.pyGUID`) so failures become DX 500s instead of a silent 200.
- **Delete:** `deleteDataObject` with `{queryPayload:{data_view_ID:"D_XSavable",dataViewParameters:encodeURIComponent(JSON.stringify({pyGUID:"…"}))}}`. Without the parameters you get `Error_Malformed_Query_Param`; unencoded JSON gives a Tomcat 400.

## Cases (proven 2026-11-08, MyApp2)
- **Case key = work-pool class + space + ID**: `GET /api/application/v2/cases/MyOrg-MyApp-WORK%20C-5?viewType=none` (the case-type class `MyOrg-MyApp-Work-Request C-5` → 404 "Case not found").
- `viewType=none` gives status, stageLabel/stageID, createTime and open assignments – enough to prove a decision/stage path. `viewType=full` returned **400 "Invalid inputs"** (open and resolved cases), and `content` is empty with none.
- To read case **data** (embedded pages, lists), run a data transform on a COPY of the case with `scripts/ds_dt_run_case.sh DT_TAB CASEID 'P1|P2'` (nothing saved).
- A data view called from the portal (`POST /data_views/D_X` with `query.select`) is the quickest check of what a Constellation dropdown will show (e.g. all-null display field = blank options).

## List data views: what DX returns (proven 2026-11-05)
- `POST /api/application/v2/data_views/D_X {dataViewParameters:{…}}` with no `query` returns only the page class's **own** properties.
- **Report class-join columns** (prefix `D.`) are never returned. With "Allow querying any column" on, the query then fails: "Property 'D' does not exist".
- **Association columns** come back when the data page has "Allow querying any column" ✓ **and** the body lists them in `query.select` using the **colon** form, e.g. `query:{select:[{field:"RegionCode"},{field:"Asset:Status"}]}`. The dot form `Asset.Status` gives a 500 error, "Property 'Asset' does not exist on class …". So for an external consumer, build the report with an association (Rule-Obj-Association), not a class join, and give the consumer the select list.
- A required data-page parameter must be in `dataViewParameters`. A blank key with a report filter whose "Use null if empty" is ON returns 0 rows, which is a good negative test.
- Always run a positive test (known key → rows, with the related fields filled) and a negative one (unknown key → `resultCount:0`).

## Test protocol
1. Pick a **scratch record**, or one with no dependants, and note how to restore it (CSV or a field snapshot) before testing an update.
2. Negative test first: invalid payload → expect the field messages.
3. Positive test → re-read the record and the side-effect rows.
4. Report what was proven and what wasn't, separately.

## All scripts owned by this skill
<!-- scripts:start -->
Scripts owned by this skill (10), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/dx-lib.sh` | — DX API calls from an open Constellation portal tab (same session, PCore handles auth). |
| `scripts/dx_act.sh` | CASEID [ACTION] ['content-js'] — as the persona signed in to the ISOLATED browse daemon (.gstack-persona), find the case's |
| `scripts/dx_dp_page.sh` | OPERATOR D_PAGE "F1,F2,…" — log in OPERATOR in the ISOLATED persona daemon (persona_check.sh) and read a page data page |
| `scripts/dx_form_fields.sh` | "ASSIGNMENT ID" — persona daemon: GET the assignment (viewType=form) and print the action IDs and the editable |
| `scripts/dx_form_list.sh` | CASEID LISTPROP "F1,F2,…" — as the persona signed in to the ISOLATED daemon, GET the case's open assignment with |
| `scripts/dx_full.sh` | METHOD /api/application/v2/... ['body-js'] > out.json |
| `scripts/dxapi.sh` | NAME 'options-js'  — PCore.getRestClient().invokeRestApi(NAME, OPTIONS) |
| `scripts/dxnames.sh` | name1 name2 ...  — which PCore REST API names exist (doesRestApiExist) |
| `scripts/dxq.sh` | – source after ui_lib.sh (portal session in the persona daemon). Read/update data objects via PCore (2026-11-13, rj8bfno1 re-save test) |
| `scripts/dxurl.sh` | METHOD /api/application/v2/... ['body-js']  — invokeCustomRestApi with portal auth |
<!-- scripts:end -->
