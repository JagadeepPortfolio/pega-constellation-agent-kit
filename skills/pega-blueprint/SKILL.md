---
name: pega-blueprint
description: >-
  Generate a Pega GenAI Blueprint end-to-end by driving the gstack headless
  browser: fill the intake, generate, apply a curation ruleset (fix the
  personas / cases / data / integrations Blueprint predictably gets wrong),
  and export the .blueprint + PDF — with 3 quick human checkpoints. Use when
  the user wants to create/generate/automate a Pega Blueprint for an
  application from a scenario brief. Trigger phrases: "generate a pega
  blueprint", "run the blueprint agent", "/pega-blueprint".
---

# /pega-blueprint — Checkpoint-gated Blueprint generation

Drives **Pega GenAI Blueprint** (pega.com) via the gstack browser to turn a
scenario brief into a curated, export-ready Blueprint. **Read
[PLAYBOOK.md](./PLAYBOOK.md) first** — it holds the selectors, gotchas, and the
curation ruleset this skill executes. Input format: [scenario-template.md](./scenario-template.md).

**Autonomy: checkpoint-gated hybrid.** Auto-drive the mechanics; STOP at 3 gates
for a quick human OK. Never auto-approve a gate.

---

## Inputs

- A **scenario brief**: a path passed as an argument, or an attached/inline brief.
- If none is given, show [scenario-template.md](./scenario-template.md) and ask the
  user to fill it (business overview · numbered workflows · personas *marked as
  app-user or not* · data objects · integrations · deferred/future scope).

Derive two things from the brief before touching the browser:
1. **Purpose** — a single line **≤ 64 characters** (hard limit, see PLAYBOOK Trap 1).
2. **Description** — the full structured brief (numbered workflows, personas, data
   objects, integrations named).

---

## Preflight

```bash
B="$GSTACK_BROWSE"   # from config/pega.env
[ -x "$B" ] || { echo "gstack browse missing — run /connect-chrome first"; exit 1; }
"$B" status 2>&1 | grep -q "headed" || "$B" connect
```

Then tell the user: **"Log into Pega Community in the headed window and stop on the
Blueprint create screen (`pega.com/blueprint/create`)."** Wait for confirmation — the
skill does not handle credentials.

---

## Phase 1 · Intake → Generate  (AUTO)

1. Confirm on `/blueprint/create`. Select **Industry**: map the brief's domain to the
   closest listed industry, else **Other**. Click via JS (radios time out on
   Playwright click — PLAYBOOK Trap 2). Verify `checked`, click **Next**.
2. Fill **Purpose** (`[data-testid="application-step-3:form:input"]`) with the ≤64-char
   line, and **Description** (`#description`) with the full brief. Nudge each field
   (focus → End → type " " → Backspace) so validation re-runs (PLAYBOOK Trap 3).
3. Verify the **Generate** button is enabled. If not, the Purpose is almost certainly
   > 64 chars — shorten and retry.
4. Click **Generate**; poll the URL until it becomes `/blueprint/<ID>/workflows`
   (~30–90s). Capture the **Blueprint ID**.

## 🚩 GATE 1 — review the first cut

Extract and present to the user:
- **Case types** (`lib/list-case-types.js`) and **personas** (`lib/list-personas.js` —
  enumerate generically, do NOT filter to expected names).
- A diff vs the brief: what's present, what's missing, what looks over/under-modeled.

Ask the user to approve or adjust before curation. **Wait for their OK.**

## Phase 2 · Curation  (AUTO, from the ruleset)

Apply PLAYBOOK §3. Prefer the **AI Assistant** for edits; use the card ⋮/trash for
deletes. Typical actions:
- Remove personas that aren't app users in the brief (e.g. field workers, duplicates).
- Delete duplicated lifecycle stages embedded in the wrong case (open the case in
  `/workflow-details` via the case selector; `lib/list-stages.js` to read stages).
- Note (do not build) any case-vs-data or child-case corrections for GATE 2.

## 🚩 GATE 2 — confirm the curation

Present the curated case types / personas / stages. **Wait for confirmation.**

## Phase 3 · Data + Integrations  (AUTO)

1. **Add config/reference data objects** the brief needs (via AI Assistant): the lookup/
   config tables (tax, discount, region, catalogs) — so rules stay data-driven.
   Verify with `lib/list-data-objects.js`.
2. **Add each external system** (Data & Integrations → Add System) per PLAYBOOK §4:
   Custom · API · OAuth 2.0 · base `…/v1`; add resources (with fields) and endpoints.
3. **Link** each owning data object to its SOR (clears the "No referenced SOR" advisory).

## 🚩 GATE 3 — export + best-practices triage

1. Go to `/summary`. Trigger **Download Blueprint** (and **Download PDF**).
2. If the **Best Practices** popup appears, triage per PLAYBOOK §5 (defer access
   settings + unreferenced config; fix unreferenced SORs). Present the triage to the
   user, then **Download anyway** on their OK.
3. Report: Blueprint **ID**, downloaded file path, and the deferred build-time reshapes.

## Phase 4 · Handoff artifacts  (AUTO)

Write a `BUILD-NOTES.md` in the project (or scenario folder): the accept/reject/reshape
curation log + the build-time reshape list (PLAYBOOK §6) + the Infinity import steps
(PLAYBOOK §7). This is the "governed AI usage" evidence for the design doc.

---

## Failure handling

- Radio click timeout → JS label click (Trap 2). · Generate stays disabled → Purpose
  > 64 chars (Trap 1). · Empty extraction → wrong view or mega-nav noise; re-check the
  URL and target testids (Trap 4). · After 2–3 failed attempts on the same control,
  STOP and ask the user rather than looping.
- If Pega has changed the UI (selectors miss), report which selector broke and fall
  back to coaching the user click-by-click; then update PLAYBOOK.md.

## All scripts owned by this skill
<!-- scripts:start -->
Scripts owned by this skill (4), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/list-case-types.js` | — run on /blueprint/<ID>/workflows via `$B eval`. |
| `scripts/list-data-objects.js` | — run on /blueprint/<ID>/data-integrations via `$B eval`. |
| `scripts/list-personas.js` | — run on /blueprint/<ID>/personas via `$B eval`. |
| `scripts/list-stages.js` | — run on /blueprint/<ID>/workflow-details via `$B eval`, AFTER |
<!-- scripts:end -->
