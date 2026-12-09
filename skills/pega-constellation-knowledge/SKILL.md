---
name: pega-constellation-knowledge
description: >-
  Reference library for Pega Infinity '25 Constellation builds: what Constellation supports,
  build order, data model and view rules, case design, App Studio vs Dev Studio, rework traps, the automation-limits
  catalog (what must be done by a human and why), and gotchas as symptom → cause → fix → verify. Read it before
  designing or when a build step behaves unexpectedly. Trigger phrases: "why does Pega do this", "is this supported in
  Constellation", "known gotcha", "/pega-constellation-knowledge".
---

# Pega Constellation knowledge

## How to use
- **Something failed or behaves oddly:** open the topic file below, search for the message text or UI behaviour, and
  follow the entry: symptom → cause → fix → verify. Each skill also has its own `references/lessons.md` for traps in its
  scripts.
- **Before a design or a build step:** read `build-playbook.md` (rules, order, rework traps) and `method.md`.
- **Before automating a step:** check `automation-limits.md`. If the step is listed under "Hand to the human", hand it
  over with exact values and read it back afterwards.

## References
| File | Covers |
|---|---|
| `references/method.md` | Working method: source precedence, spike before scale, decide and record, verified vs assumed, approvals, handoffs |
| `references/build-playbook.md` | Architect rules [TRN], data model and views, build order, class/ruleset structure, what is expensive to change, Constellation limits, decide-before-build checklist |
| `references/automation-limits.md` | What an agent must hand to the human and why; hand-over recipe and read-back; what is safe to script |
| `references/appstudio.md` | App Studio: lifecycle saves, data model and picklists, views, personas, portals, Records grid, REST wizard, Application Settings |
| `references/blueprint.md` | Blueprint generation and curation traps (details in `pega-blueprint/PLAYBOOK.md`) |
| `references/insights.md` | Insights / Explore Data: date filters, sharing, landing pages |
| `references/rules.md` | Data transforms, declare expressions, validate rules, functions, decision-style rules |
| `references/case-types.md` | Case ID prefix, flows and data transforms, child/parent cases, notifications, PDF output |
| `references/data-pages.md` | Data pages (caching, savable pages, parameters) and report definitions |
| `references/dx-api.md` | DX API v2: case keys, associations, create/update payloads, runtime tests as personas |
| `references/import-deploy.md` | Application import, packaging, operators, OAuth after import, reference data |
| `references/security.md` | Access roles, AROs, access groups, persona roles |
| `references/debugging.md` | Debugging method and log reading, misleading errors |

## Source tags
- **[PROVEN]**: observed on a real Infinity '25 instance while building; the entry says how it was checked.
- **[TRN]**: experienced-architect (trainer) guidance. It has the highest weight on design conflicts.
- **[PEGA]**: public Pega documentation and Academy material.
- **[WEB]**: community sources (forums, blogs).

Precedence: what was proven on the instance beats any written claim about that instance; for design choices, your
organisation's architect guidance > official product docs > community. See `references/method.md`.

## Scripts
<!-- scripts:start -->
This skill owns no scripts.
<!-- scripts:end -->
