# Working habits (all projects)

These come from mistakes in earlier sessions. Follow them unless the user says otherwise.

## Prove the risky part first
- Before building many similar pieces (rules, endpoints, components, migrations), name the one assumption you are least sure of. Build the smallest end-to-end slice and **test it at runtime** before replicating.
- "Compiles" / "returns 200" is not "works". Verify the side effect: re-read the record, check the row was written, open the page.
- Decide how you will test *before* building, and check that the test path actually exercises the code (for example, a UI editor that bypasses the API you changed proves nothing).
- When you report results, keep **verified**, **compiled or untested** and **assumed** separate.

## Keep the user in the loop
- Post a one-line status before each block of tool calls ("next: X, because Y"). Never run long silent stretches; the user often follows from another device.
- Decide and act. State the design in a few lines rather than re-deriving the options repeatedly.
- Destructive or outward-facing actions need explicit approval each time; earlier approval doesn't carry over.

## Make work resumable
- After each completed unit of work, update the project's handoff or progress file (state, IDs, blockers, next steps) and its plan or tracker without being asked. A session can end at any moment.
- Put reusable scripts and generated payloads in a durable project folder (for example `<project>/tools/`), never only in the session scratchpad, which is deleted between sessions.
- Save a feedback memory for any mistake that cost more than one retry, including the fix.

## Debug efficiently
- When a remote tool reports auth or connection errors, first check the target is up (for example `curl -s -o /dev/null -w '%{http_code}' <url>`) before retrying the auth.
- Prefer narrow, filtered queries over broad discovery calls that return platform noise. Read the project's own docs and notes first.
- When a step fails silently, instrument it so the failure is visible (log or surface a message) rather than guessing repeatedly.
- Generate large or repetitive payloads with a script, not by hand.

## Domain skills
- Pega Infinity work: start with the `pega-build-session` skill. It links `pega-browser-driver`, `pega-dx-runtime-test` and `pega-payload-generators`.
