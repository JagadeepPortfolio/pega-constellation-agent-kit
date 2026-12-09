---
name: pega-appstudio
description: >-
  Build Pega Infinity '25 Constellation apps in App Studio through the browser: data objects and
  fields, case lifecycle (stages, steps, alternate stages), views and tables, personas and the access grid, portals,
  configuration sets, CSV import, REST wizard, insights. Each recipe reads its result back. Use for any App Studio
  build step (App Studio first, Dev Studio only as a stated fallback). Trigger phrases: "add the field", "build the
  view", "create the data object", "add a persona", "/pega-appstudio".
---

# Pega App Studio recipes

> **Status (v0.1-draft):** the scripts were proven on Pega Infinity '25 during a reference build, then ported zsh → bash and stub-tested. They have not been re-run on a live instance since the port. Read back every result.

Load `scripts/as-lib.sh` (see `pega-browser-driver`). **Prefer App Studio.** Use Dev Studio (`pega-devstudio-forms`) only when App Studio can't do the step, and say why.

## Data model from the App Spec
`generators/gen_build_plans.py SPEC.yaml` writes one plan per data object and per case type data model to `$PEGA_WORKDIR/plan/<app>/`, plus `RUN-ORDER.txt`.
- **How a plan works:** it checks the application (`require_app`), opens or creates the object, adds each missing field (`af` skips IDs that already exist), then reads the fields back against its `.expect` file (`verify_expect` fixes labels and reports type mismatches).
- **Running:** run the plans top to bottom from `RUN-ORDER.txt`. Every plan is safe to re-run.
- **DEFER lines** list fields a plan can't add. Examples: picklists sourced from a data page, query fields, and embedded or attachment fields on data objects.
- **Integration objects get no plan:** the REST wizard creates them.
- **Proof:** on the reference build's design (43 plans), the generator matched the earlier proven plans field for field.

## Known behaviour (read back after these)
- **An App Studio step save regenerates the flow.** It can blank routing set in Dev Studio (work queue / custom routing). Re-read the routing after any such save (`ds_flow_xml.sh`).
- **Pickers:**
  - anypicker fields need a real click, and Escape closes the whole dialog.
  - A picklist sourced from a data page must keep its display field set, or the dropdown shows blank.
- **View tables:** one Add per column. "…" rows have to be opened. When step names repeat, use the last one.
- **Records grid:** it's in shadow DOM, Save needs a real click, and Tab can land on Delete. To update user-reference fields, use Import ("Add or update" with a pyGUID CSV).
- **Trimming a picklist** can break data transforms that set the removed value (422). Hide options per view instead.
- **Personas:** "+ PERSONA" links move under the stage cards, so place them by stage name (`mk_persona.sh`). Removing a card is a human step.
- **REST wizard:** it has no POST body editor. Each run creates new auth profiles and settings, so repoint and clean up afterwards.

## Hand to the human
Anything the scripts stop on (`STOP` / `READY:` lines), with exact values: table-designer cells, client secrets, card removal.

## Scripts
<!-- scripts:start -->
Scripts owned by this skill (23), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/as-lib.sh` | — App Studio data-object helpers (Pega '25), built on the pega-browser-automation skill's pega-lib.sh. |
| `scripts/as_acccb.js` | In the open "Configure access to '<X>'" dialog: report checkbox states; if window.__set = {label:true\|false,...}, click those whose state differs. Shadow-DOM aware. |
| `scripts/as_accgear.js` | App Studio persona Access grid: click the gear (last button) on the row whose first cell text === window.__row. Shadow-DOM aware. |
| `scripts/as_admin_tab.sh` | "Tab name" "View name" "Data page option text" "Field label\|Field label\|..."   (PEGA_TAB set; App Studio must be |
| `scripts/as_config_dt.sh` | "APP NAME" "CONFIG SET" "CASE TYPE" "NAME" "DESCRIPTION" "EMBED FIELD LABEL" "COL\|COMPARATOR" ... |
| `scripts/as_dblxy.js` | Double-click the deepest element at viewport point window.__xy (CSS px), descending same-origin iframes and shadow roots. |
| `scripts/as_fields.js` | Field rows of the open App Studio data object: "Label\|ID\|Type\|Options\|Layer" joined by ';' (Pega Platform rows skipped). |
| `scripts/as_flist.js` | Fields list of the open Edit View panel (shadow-aware). window.__cfg = N (1-based) clicks row N's Configure; else lists rows. |
| `scripts/as_grpbtn.js` | In the right-hand Fields panel, click button window.__btn ("Add"\|"Remove"\|"Configure") on the row whose label starts with window.__row. |
| `scripts/as_kebab.js` | Mark the top-right menu control of the Library card whose text starts with window.__tile + ' ' + window.__layer. |
| `scripts/as_pfmark.js` | Mark the checkbox for the field labelled window.__pf in the open "Add primary fields" popover (data-pick=pfcb). |
| `scripts/as_pick.js` | Select an option in the visible App Studio anypicker popup by exact text. Usage: set window.__pick = "Text (paragraph)" then eval. |
| `scripts/as_picklist_dp.sh` | "LABEL" ID DATAPAGE "ParamField1\|ParamField2\|…" "IDENTIFIER FIELD LABEL" "DISPLAY FIELD LABEL" |
| `scripts/as_popadd.js` | Mark (data-pick=popadd) the Add button of the open multi-select popover (the container holding the "Filter by name..." input). |
| `scripts/as_portal.sh` | "Portal Name" "Description" "Keep create case types (comma, or -)" "Persona 1,Persona 2" |
| `scripts/as_rest_source_fill.sh` | — App Studio REST data source wizard, connection step (proven on a build instance: MyApp2 reading an Item list from MyApp over DX v2). |
| `scripts/as_rowbtn.js` | Click (JS) the button labelled window.__btn in the row whose text starts with window.__row (shadow-DOM aware). |
| `scripts/as_sbtn.js` | Mark (data-pick=sbtn) the visible button with text window.__btn inside the visible dialog whose text includes window.__dlg (shadow DOM aware). |
| `scripts/as_tile.js` | Mark the "More" control of the Library tile whose title == window.__tile and layer == window.__layer. Returns its info. |
| `scripts/createmenu.sh` | "CATEGORY" "ITEM" — open Dev Studio Create → CATEGORY → ITEM (e.g. "Security" "Access of Role to Object", "SysAdmin" "Settings"). |
| `scripts/fields.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/mkdo.sh` | "Label" — App Studio: create a local (Pega) data object in the current app, data model Manually |
| `scripts/rmfield.js` | browser JS snippet, injected by pega-lib.sh |
<!-- scripts:end -->
