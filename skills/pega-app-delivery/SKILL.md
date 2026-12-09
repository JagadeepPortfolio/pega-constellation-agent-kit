---
name: pega-app-delivery
description: >-
  Orchestrate building a Pega Infinity '25 Constellation application end to end through the
  kit: brief → design (human decisions) → optional Blueprint → build in order with read-back → security → integrations
  → reports → persona tests → package and import smoke → docs. Decides what to script and what to hand to the human.
  Use when asked to build or continue a whole app. Trigger phrases: "build this app", "deliver the application",
  "/pega-app-delivery".
---

# Pega app delivery (orchestrator)

> Draft: finalized in P5 after the golden end-to-end run.

**Backbone:** one App Spec (`spec/`). The generators turn it into build plans, the task tracker, the test plan and the design doc. When the design changes, change the spec and regenerate; never hand-edit generated files.

## Order of work
1. `pega-build-session`: session start, config, approvals, checkpoints.
2. `pega-solution-design`: App Spec written and validated, decisions recorded (the human decides). Then generate the tracker, design doc, test plan and build plans.
3. *(optional)* `pega-blueprint`: generate, curate, import.
4. **Build** (`pega-appstudio` first, `pega-devstudio-forms` as fallback), in this order: case type lifecycles (create the case types), then the generated data model plans (`RUN-ORDER.txt`), then views → routing → validation → data pages / reports. `pega-rule-readback` after each step.
5. `pega-security-setup` (approval-gated).
6. **Integrations and runtime proof:** `pega-dx-runtime-test`.
7. `pega-ui-persona-test`: scenarios as each persona.
8. `pega-package-deploy`: export, import to a fresh environment, smoke test.
9. `pega-docgen`, plus `pega-build-tracker` throughout.

## Scale
- **Simple** (1 app, 1–2 case types): App Studio plans plus a persona smoke test.
- **Medium:** tracker, read-back for every step, security, UI and DX tests, package.
- **Large** (multiple apps, shared enterprise layer, OAuth app-to-app): spike before scale for every risky mechanic, approvals, regression after a fresh import.

## Scripts
<!-- scripts:start -->
This skill owns no scripts.
<!-- scripts:end -->
