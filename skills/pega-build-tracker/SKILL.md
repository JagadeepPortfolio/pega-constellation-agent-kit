---
name: pega-build-tracker
description: >-
  Track a Pega build as a task workbook: design → tasks with phases, dependencies and effort;
  status updates with evidence; progress roll-up by task count and effort; workbook comparison. Use to plan a build,
  record "Done – verified / Done – not runtime-tested", or report progress. Trigger phrases: "update the tracker",
  "build progress", "generate the tasks", "/pega-build-tracker".
---

# Pega build tracker

## Tools
- `generators/gen_tasks.py SPEC.yaml`: builds `$PEGA_WORKDIR/BUILD-TASKS.xlsx` from the App Spec.
  - **Sheets:** Read Me, Tasks, Tests, Decisions, Summary.
  - **Task IDs** are stable names (`DO.Equipment`, `CT.LoanRequest.lifecycle`, `SE.Clerk.access`, …). Rerunning after a spec change keeps Status / Evidence / Owner / Comments and test Result / Evidence, and backs up the old workbook first.
  - **Each task** lists its dependencies, an effort estimate and the recipe (kit skill or generated plan).
- `tools/build-tracker/set_status.py TASK-ID "Done – verified|Done – not runtime-tested|In progress|…" "evidence"`: updates one task without regenerating.
- `tools/build-tracker/progress.py`: % done by task count and by effort, per area.
- `tools/build-tracker/compare_xlsx.py A B`: proves a generator change altered nothing.

## Status rules
- "Done – verified" needs runtime proof (case ID, DX result, data page rows).
- A read-back alone is "Done – not runtime-tested".

## Scripts
<!-- scripts:start -->
This skill owns no scripts.
<!-- scripts:end -->
