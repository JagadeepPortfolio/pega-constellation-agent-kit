---
name: pega-ui-persona-test
description: >-
  Test a Pega Constellation app the way a tester does: real UI clicks as each persona in an
  isolated browser daemon (create case, fill forms, Get next work, queues, approvals), screenshots with captions, an
  issue log, insight visibility per persona. Use for functional/regression runs and persona login checks. Never
  progress cases through the API in a tester run. Trigger phrases: "run the test scenarios", "test as the manager",
  "persona login check", "/pega-ui-persona-test".
---

# Pega UI persona tests

> **Status (v0.1-draft):** the scripts were proven on Pega Infinity '25 during a reference build, then ported zsh → bash and stub-tested. They have not been re-run on a live instance since the port. Read back every result.

## Plan
`generators/gen_test_plan.py SPEC.yaml` writes `$PEGA_WORKDIR/tests/TEST-PLAN.md` and `scenarios.json`: a persona login check (portal, work queues, which insights each persona must and must not see) plus each scenario as persona → operator → action → expected.

## Evidence
`ui_lib.sh` writes the run folder (`$PEGA_EVIDENCE_DIR/test-evidence`):
- `ui_shot SCEN "caption"`: screenshots.
- `ui_issue SCEN STEP PERSONA "issue" SEVERITY "expected" "actual"`: the issue log.
- `ui_result SCEN "Passed|Partly run|Failed" "CASES" "note"`: one result per scenario.

Then `tools/testdoc/build_evidence.py` builds the Word document (pega-docgen).

## Rules
- **UI only:** no DX calls to move cases forward in a tester run. Take screenshots for the evidence document. **Log issues, don't fix them** during the run, and ask only when blocked.
- **Isolated daemon only** (`PEGA_PERSONA_BROWSE_STATE`). Never use the human's studio tab.
- **Login:**
  - Always reopen the neutral `/prweb/app/` login URL. A login page left on an app alias signs the next operator into that app.
  - `ui_login` verifies the operator and stops on a mismatch.
- **Queues:** re-login per cycle (queue lists go stale) and click "Show more".
- **Checkboxes:** use the label, not the input. Retry the Create menu once.
- **Insights:** sharing lists may need a fresh login before a new access group appears.

## References
- `references/lessons.md`: known traps as symptom → cause → fix → verify.

## Scripts
<!-- scripts:start -->
Scripts owned by this skill (4), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/insight_visibility.sh` | OP... — read-only check: per persona, the portal, main navigation and which of the |
| `scripts/persona_case_details.sh` | OPERATOR CASEID — persona daemon: log in, open CASEID via header search, print the Details panel text |
| `scripts/persona_check.sh` | OPERATOR — persona login check in an ISOLATED headless browse daemon (own cookies; the developer's GStack tab |
| `scripts/ui_lib.sh` | — drive the Constellation UI like a tester (real Playwright clicks/fills) in the ISOLATED persona daemon, |
<!-- scripts:end -->
