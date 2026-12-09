# Pega Blueprint — Automation Playbook

Hard-won knowledge for driving **Pega GenAI Blueprint** (pega.com) via the gstack
headless browser. This is the durable IP behind the `/pega-blueprint` skill.
Selectors and gotchas were verified live on Blueprint (Infinity '25 era, blueprint
`BPSG-000000`). Re-verify against the live UI if Pega ships a redesign.

---

## 0. The browser: gstack `browse`

Discover the binary and drive with it (`$B`):

```bash
B="$HOME/.claude/skills/gstack/browse/dist/browse"
"$B" status            # confirm Mode: headed
"$B" goto <url>
"$B" eval <file.js>    # run JS in the page, return the value
"$B" fill @eN "text"   # after snapshot -i
"$B" click @eN | press <key> | type "text"
"$B" snapshot -i       # interactive elements with @e refs
```

- Blueprint needs a **Pega Community login**. The agent cannot handle credentials —
  the human logs in once in the headed window.
- `eval` returns the value of the last expression. Prefer `eval <file>` for anything
  non-trivial (quoting hell otherwise).

---

## 1. Intake screen — the mechanical steps + the traps

Flow: `pega.com/blueprint/create` → **Industry** (step 1) → **Purpose + Description**
(step 2) → **Generate**.

### Selectors
| Thing | Selector |
|-------|----------|
| Industry radios | `#industry1-<slug>` (e.g. `#industry1-other`), each wrapped in a `<label>` |
| Application Purpose | `[data-testid="application-step-3:form:input"]` (a Downshift combobox) |
| Functional Description | `#description` / `[data-testid="application-step-3:form:textarea"]` |
| Language | `#language` (defaults English) · Location | `#location` (optional) |
| Generate | `button` whose text === `Generate` (disabled until valid) |

### 🔴 Trap 1 — Application Purpose has a silent 64-char limit
There is **no `maxLength` attribute** and **no `aria-invalid`**, so diagnostics look
clean while **Generate stays disabled**. The only signal is a visible field message
"Please shorten to 64 characters or less." **Always keep Purpose ≤ 64 chars**; put all
detail in the Description. This single gotcha cost the most time in the reference run.

### 🔴 Trap 2 — radio inputs time out on Playwright click
The `<input type=radio>` is visually hidden under a styled `<label>`. `$B click @eN`
**times out (5s)**. Click via JS on the label instead:

```js
(() => { const i=document.getElementById('industry1-other');
  (i.closest('label')||i).click(); return i.checked; })()
```

### 🔴 Trap 3 — React controlled inputs need a nudge
`$B fill` sets the DOM value and it displays, but a Downshift/validated field may not
re-run validation. Nudge with real keys: focus → `press End` → `type " "` →
`press Backspace`. Then re-read the Generate disabled state.

### Generate + poll
Click Generate, then poll the URL until it leaves `/create` and becomes
`/blueprint/<ID>/workflows` (generation takes ~30–90s). Read the real URL from the
`snapshot`/`text` source header if `url` looks stale.

---

## 2. Navigating the generated Blueprint

Views are client-side routes — navigate by URL (no anchor tags to click):

```
/blueprint/<ID>/workflows          case type cards
/blueprint/<ID>/workflow-details   case life cycles (stages/steps) + case selector
/blueprint/<ID>/personas           persona cards
/blueprint/<ID>/data-integrations  data objects + integrations
/blueprint/<ID>/summary            export: Download PDF / Download Blueprint / Preview
```

### 🔴 Trap 4 — the pega.com mega-nav pollutes the DOM
Generic `text`/heading scraping returns the marketing nav/footer. **Always target
testids**, not free text:
| Region | Anchor |
|--------|--------|
| Case type cards | headings under the canvas; `case-types:step:*` |
| Case selector (which case's life cycle) | `[data-testid*="case-type-selector"]` |
| Stages / steps | testids ending `:stage:` and `<stage>_<step>:step:` |
| Data objects | `button[aria-label^="Drag to reorder "]`, or `data-integrations:step:body` innerText between `LOCAL` and `EXTERNAL` |
| Add Integration System dialog | heading `Add Integration System` |

See `lib/*.js` for verified extractors.

---

## 3. Curation ruleset — what Blueprint predictably gets wrong

Blueprint's first cut is good on structure but has repeatable biases. Apply these.
Most edits are fastest via the **AI Assistant** panel (natural language); deletions
via the card's ⋮/trash control.

### Over-models — REMOVE
- **Personas that aren't real app users.** It invents actors like `Technician` (field
  worker, no login) and `Business Client` (a duplicate of the customer-facing role).
  **Rule:** enumerate persona cards *generically* (do NOT match a known-name list — that
  is how a real persona gets missed), then drop any persona the brief doesn't give
  application access.
- **Duplicated lifecycle across cases.** It embeds a "renewal"/secondary stage *inside*
  a primary case (e.g. a Membership Renewal stage inside Client Registration, with
  "spinoff X case" + "wait for X case" steps). That holds the parent case open for
  months and duplicates logic. **Delete the stage**; the standalone case owns it.

### Under-models — ADD
- **Reference / config data objects** it never infers: lookup/config tables the rules
  need (tax rates, discount config, region/metro, status catalogs). Add them so pricing/
  tax/discount are **data-driven, not hard-coded**.
- **External integrations.** It rarely wires the systems named in the brief. Add each as
  an external system (see §4) and **link the owning data object to its SOR**
  (e.g. a Rating object → the ratings system; an Invoice object → the accounting system).

### Verify — the classic case-vs-data traps
- Config/catalog entities modeled as **data objects**, not case types (e.g. plans,
  categories, memberships).
- One case type with a **type/kind field** instead of near-duplicate case types.
- Genuinely dependent work modeled as a **child case**, not a top-level case.

---

## 4. Add Integration System wizard (Data & Integrations → Add System)

3 steps: **Overview → Resources → Settings**.

- **Overview:** data-entry = *Enter details manually*; system = **Custom** (for bespoke
  systems); connection type = **API** (REST); name (required); description.
- **Resources** = the data entities the system provides. Give a resource name +
  description, then **+ Add field** for each attribute (name + description only — field
  *types* are set later at build).
- **Settings:** Authentication scheme = **OAuth 2.0**; **Base URL** =
  `https://api.<system>.example.com/v1` (the `/v1` gives URI versioning; it's the shared
  root for all endpoints). **+ Add Endpoint** for each operation (name, method, path).

Placeholders are fine — the shape is what matters; real hosts/creds come at build.

**Changes verified 2026-10-31 (BPSG-000000):**
- The dialog is "Add Integration System". Overview offers *Import an Integration definition file* as well as manual entry. Custom is preselected (`.c-dco-sor-select-tile--active`). Inputs are `#edit-sor-name` and `#edit-sor-description`.
- Resources: **Add Resource** opens an inline form (`resource-name-…`, `resource-desc-…`). **Add Field** adds a row (`field-name-<uuid>`, a Type combobox with options Text/Integer/Decimal/Currency/Percentage/Date/DateTime/Time/Email/Phone/URL/Boolean/Object/Array, and `field-desc-<uuid>`). The inline **Add** button commits the resource. Field types are now set here.
- Settings: `#edit-sor-auth-key` combobox (None/Basic/OAuth 2.0/API Key/Bearer Token) and `#edit-sor-endpoint-url`. A Base URL containing `<…>` is aria-invalid, so use `example.com` hosts. Endpoints are **per resource**: "Add endpoint" opens a menu (Read a record/Read a list/Create/Partially update/Update/Delete a record), then `op-method-<uuid>` (default GET) and `op-path-<uuid>`.
- Link a data object to its SOR: the data object's ⋮ → Edit → step **Integrations** → `#integration-sor` (Pega(Local) → system) and `#integration-resource`. Field mappings (Add field / Generate Mappings) are optional. Once linked, the object is listed under the system's RESOURCES, not under Application Data.
- Save can take more than 10 s to close the dialog. Read back before you retry.
- Script: `tools/blueprint/bp_add_system.py` in the $PEGA_WORKDIR project.

---

## 5. Download + Best-Practices popup triage

On **Download Blueprint**, Blueprint may pop a **Best Practices** advisor. These are
**advisories, not blockers** — you can "Download anyway". Standard triage:

| Advisory | Action | Why |
|----------|--------|-----|
| **No access settings** (personas) | **Defer** | RBAC/ABAC is platform-build work, not Blueprint. *But read the persona list it prints — it can surface an over-modeled persona you missed.* |
| **No referenced External SOR** | **Fix** when the app reads an external system; **ignore** when the app is itself the system of record (no external system exists, e.g. MyApp) | Link the owning data objects to the external systems (single source of truth / Live Data). |
| **Data object not referenced by any case type** (your config tables) | **Defer** | Reference/config data gets wired into rules at build, not attached to a case in Blueprint. |
| **Missing steps in stage** (Suggested fix) | **Ignore** if it's an intentionally empty Create stage (child case created by its parent) | An empty Create stage is fine (trainer). |

Deleting case fields typed as data objects (Case Data Model cleanup) makes every data object "not referenced by any case type". That's expected; only case type design is graded from the PDF.

Also grab **Download PDF** — a clean visual of the whole design; good submission artifact.

---

## 6. Build-time reshapes — NEVER attempted in Blueprint

Document these; do them in the Pega platform after *Build from a Blueprint*:
batch/scheduled processing (job schedulers + queue processors), child-case spinoffs,
RBAC + ABAC access policies, Live-Data sourcing from external SORs, reporting, and any
decisioning (decision tables / decision data). Blueprint models structure; the platform
models behavior.

---

## 7. Import into Pega Infinity

Infinity '23.2+/'24.1+ (target '25): **New Application wizard → Build from a Blueprint**
→ either it lists your blueprint (signed into the same Blueprint account) or upload the
downloaded `.blueprint` file → it generates case types, data objects, personas, UX, and
sample data.

- 🔴 **Step 5 Configurations (seen on '25, Nov 2026):** the **Application ID** names the app ruleset and the
  class-layer **Organization** names the org ruleset. If they're equal (App ID `MyOrg`, Organization `MyOrg`) the
  wizard fails with "There was a problem while creating rulesets versions … pyRuleSetVersionsToCreate(2): This
  instance already exists" and rolls back, so nothing is left to find. Renaming only the Organization *name*
  (org record) doesn't help. Use a distinct App ID for the enterprise app (e.g. `MyOrgEnt`, class layer
  Application `Ent` → `MyOrg-Ent-Work`). Later apps pick the existing organization record with the Down arrow.
- Step 5 fields: Application ID, Version, Base language · Organization name / Division name / Unit name (org
  records; reuse with the Down arrow) · Class layers: Generate division layer, Organization, Application,
  Class group name (default Work). Source: docs `app-dev/creating-new-application-blueprint.html`,
  `app-dev/configuring-advanced-settings.html`.

---

## 8. Editing an existing Blueprint (verified Oct 2026, BPSG-000000/66/67)

- 🔴 **Open it from the Dashboard** (`Edit <name>` button), then click the `3 Workflow Details`
  stepper. A direct `goto /blueprint/<ID>/workflow-details` can load **read-only** (no Add
  Step, step ⋮ shows only "Open"), and a direct `goto …/summary` can render blank.
- **Case selector** is a react-select: focus `#caseKey`, `press ArrowDown`, then click the
  `[option] "<Case>"` ref. Clicking the combobox itself times out.
- **Step ⋮** (`"Actions - <Step> step"`) → `Edit` | `Delete` (Delete asks to confirm).
  Edit dialog: `Type *` (Collect information / Approve/Reject / …), `Name *`, `Route To`
  (personas, Current User), Fields table with per-row `Remove <field>` buttons,
  `Add Field` → **multi-select** checklist + `Add N` button. Save: click the dialog's
  `Save` via JS (the `@ref` resolves to several elements).
- Deleting steps **drops their fields from the form**. After merging steps, re-add the
  fields to the surviving step and check `Route To` (new steps default to Current User).
- Data-model fields **cannot be deleted** in the UI (row ⋮ only offers "Open"). Leave them
  for the build rather than asking the AI Assistant, which over-deletes (it emptied whole stages).
- `$B eval <file>` only accepts files under /tmp or the browser's project dir.

### Curation learnings (verified Oct 31 2026, BPSG-000000)
- Reusable driver: `<project>/tools/blueprint/bp_curate.py` (edit-step / delete-step / delete-stage / rename-stage / case / verify), run from any cwd; it calls browse with cwd = the headed server's project dir.
- **Dialog stacking trap:** if a Save fails, the dialog stays open and the next Edit opens a second dialog on top. Unscoped `document.querySelector('#lifecycle-step-fields-modal-notes')` then writes into the FIRST (stale) dialog. Always: close all dialogs first (Escape closes the top one; Cancel buttons don't close stacked dialogs), tag the one you open, scope every selector to it, and abort + Escape on a failed save.
- Step Edit dialog ids: `lifecycle-step-fields-modal-{type,name,routeTo,notes,waitDependency,waitCondition,decision,createCase}`; decision branches are `<Outcome>-<uuid>-action-select`. Branch options include "Next Stage", "Continue Process", "Go to Stage: X", "Go to Alternate Stage: X".
- Dropdowns are aria-activedescendant comboboxes (not react-select): focus the input, ArrowDown to open, move until `aria-activedescendant` = the target option id, Enter. The listbox `#<input id>-list` renders OUTSIDE the dialog. Synthetic option clicks don't register.
- Change the step **type first**: it decides which fields exist (Route To, Dependency, branches).
- A **Wait** step needs Dependency (a case type or Time) **and** Wait Condition ("Wait for all cases to finish") or Save silently fails.
- Stage Edit dialog = Name only ("Edit Stage" / "Edit Alternate Stage"): you can't switch primary ↔ alternate. Reuse Blueprint's generated alternate stages by renaming them.
- **Delete is disabled for a step with an empty name** ("Actions - step"): rename it first, then delete.
- Persona cards: `Actions - <Persona>` → Delete → confirm.
- Case selector (react-select `#caseKey`): focus, ArrowDown ×k, Enter, check `[class*=singleValue]`; retry k = 0..5.

## 9. Intake and generation changes (verified 2026-10-31, BPSG-000000)
- **Intake has a sub-industry step.** After Industry (`#industry1-<slug>`) comes `#industry2-<slug>` (e.g. Healthcare offers payer, provider and others). Click the label via JS, as in Trap 2.
- **Purpose selector changed:** it is now `#purpose-combobox`. `[data-testid="application-step-3:form:input"]` now matches **Language** and **Location**; writing to it leaves Language as "English" but fills nothing. The project script `tools/blueprint/bp_intake.py` fills, nudges and reads back.
- **Supporting assets → "Analyze content"** turns each file into a GenAI Summary of an app of its own (industry, purpose, workflows, personas, data objects). An OpenAPI YAML gave an extra workflow, 2 personas and 3 data objects, and no external system. Don't upload anything that would duplicate the Description; add systems with Add System after generation.
- **Let generation finish before leaving Workflow Details.** Opening Workflow Details starts the "Center-Out architecture" run: process steps, then case data, then integrations, then UX. Leaving early left Data & Integrations and Personas empty. Clicking Generate More while the run was still going **duplicated the personas**. Wait for "Preview my app" (or the "N Personas added" announcement) before clicking Generate More.
- The stepper `<li>` items don't navigate; use the page's **Next** and **Back** buttons.
- **Stages can be dragged between primary and alternate with the mouse** (verified by the developer on BPSG-000000). Its processes and steps move with it, and the stage Edit dialog then reads "Edit Alternate Stage". This is how to fix a stage generated on the wrong side; the dialog itself has Name only.

### Business rules (verified 2026-10-31, BPSG-000000)
- Workflow Details has tabs: Case Lifecycle, Case Data Model, **Business Rules**, Reports. On the Business Rules tab each row has `button[aria-label="Actions - <rule>"]` → menu **Edit / Decision Table / Delete**, plus **Add Rule**. This is where rules are read, fixed or deleted. The step dialog's Business Rule picker only selects one.
- Decision Table dialog: read cells from `[role=dialog] [role=row]` → `[role=gridcell]` inputs. Close with **Cancel** to leave it unchanged.
- The AI Assistant's summary is not evidence. It reported a rule as "attached" when it was not, and it chose its own thresholds. Snapshot the lifecycle first (`tools/blueprint/bp-lc-procs.js` in the $PEGA_WORKDIR project), then afterwards diff it, re-open the step and read the Decision Table.
- The AI Assistant adds case fields that its conditions need (for example "Repeat field flag", Boolean). Check Case Data Model afterwards.

### Deleting case fields (verified 2026-10-31, BPSG-000000)
- Workflow Details → **Case Data Model** tab → `button[aria-label="Actions - <field>"]` → Edit / Delete → a confirm dialog ("Are you sure you want to delete this?") that lists the steps whose forms lose the field and any **Impacted Reports**. The system fields (Case ID, Work Status, …) have no Actions menu.
- Rule delete confirm: 'Delete "<rule>" Business Rule … This action cannot be undone.'
- Before deleting a field, check which rules use it (Business Rules → Decision Table) and which reports use it (Reports tab). The confirm says impacted reports "will also be deleted", but they stay, now broken (field ids, "Invalid data"). Delete or regenerate those reports deliberately.
- Script: `tools/blueprint/bp_delete_items.py` in the $PEGA_WORKDIR project. It stops on Impacted Reports unless `--allow-report-impact` is passed.
- **The field confirm does not mention business rules** (verified on BPSG-000000): a field used as a rule condition deletes without warning and leaves the rule broken. Cross-reference first: `tools/blueprint/bp_review_case.py <BP>` reads fields, each rule's Decision Table, the report fields and the rule on each Decision step, and marks every field used or free. `bp_delete_items.py --dry-run` shows each confirm and cancels.
- Data-object references (`Asset (Data)`) and embedded types delete like plain fields: the data object stays on Data & Integrations.
- Check after each case: `bp_after_delete_check.py <BP>` (rules, reports, decision steps and lifecycle unchanged; only the listed fields gone).
- While the confirm closes, its Stage/Step table rows are briefly still in the DOM, so a row read straight after a delete can show a stage name as an extra "field".

### Keyboard-driven controls (2026-10-31)
- `browse press` sends keys to whatever has focus. A case switch that pressed ArrowDown/Enter without the selector focused moved the page to step 6 Summary. Before any key press, check the URL and `document.activeElement`. `bp_curate.py case` does this now.
- The stepper buttons are "<n> <Step name>" (for example "3 Workflow Details") in the page header; `tools/blueprint/bp_goto.py` clicks one and waits for the URL.
- `lib/list-data-objects.js` returns nothing on the current Data & Integrations page; `tools/blueprint/bp_data_objects.py` reads the APPLICATION DATA list from the page text.
- The `js` helper returns only the last output line: return `JSON.stringify(...)` for any multi-line text.

### Processes and steps (verified 2026-11-01, BPSG-000000)
- Stage menu (`Actions - <Stage> stage`): Add Process / Edit / Delete. Add Process has a name field only (no start condition).
- A stage with a single process shows no process Actions menu; each process container (`[data-testid="<stage>:process:"]`) has its own **Add Step** button.
- Start conditions, SLAs and routers aren't Blueprint fields: put them in step Notes and configure them after import.
