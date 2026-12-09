---
name: pega-solution-design
description: >-
  Turn a business brief into a Pega Infinity '25 Constellation solution design that the
  build can follow: application and layer split, case type granularity, data ownership, security matrix, integration
  choice, decide-before-build checklist. The human owns the architecture decisions; this skill presents options with
  trade-offs and records the decisions. Trigger phrases: "design the solution", "how should we split the apps",
  "case design", "/pega-solution-design".
---

# Pega solution design

## Method
1. **Restate the brief** as personas, outcomes and volumes. List the unknowns.
2. **Decide-before-build** (expensive to change later): application boundaries and layers, case types and granularity, data ownership and sourcing, security model, integration pattern, reporting needs.
3. **For each decision:** give 2–3 options with trade-offs and a recommendation. **The human decides.** Record each decision with its reason in the project's architecture-decisions file.
4. **Write the result as an App Spec** (`spec/app-spec.schema.json`; start from `spec/examples/simple.yaml` or `medium.yaml`). Check it with `python3 generators/spec_lib.py SPEC.yaml`. Record decisions under `decisions:`.
5. **Generate** the design doc (`gen_design_docs.py`), the tracker (`gen_tasks.py`) and the test plan (`gen_test_plan.py`), and review them with the human before building.
6. **Write the design so the build needs little rework:** data model first, then case lifecycle, views, routing, security, integrations, reports.

## References
- `references/approach-guide.md`: approach, functional-description pillars, data / security / build rules, with trainer guidance tagged [TRN].
- `../pega-constellation-knowledge/references/build-playbook.md`: Constellation constraints and the build order.

## Scripts
<!-- scripts:start -->
This skill owns no scripts.
<!-- scripts:end -->
