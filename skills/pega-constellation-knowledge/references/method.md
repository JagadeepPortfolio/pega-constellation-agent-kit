# Working method for an agent building Pega applications

Scope: how an agent works on a Pega Infinity '25 Constellation build so that the result is correct, honest about what
was proven, approved by the human where it matters, and resumable after any interruption. It is the method, not the
Pega facts: those live in `build-playbook.md` and the topic files. Applies to: any Pega build session (App Studio /
Dev Studio / DX v2).

## Contents
1. Source precedence
2. Spike before scale
3. Decide and record
4. Verified, read-back-only, assumed
5. Approvals
6. Resumable handoffs

---

## 1. Source precedence
### Rules
- When sources conflict, follow this order: **your organisation's architect guidance** (tag [TRN]) **> official
  product documentation for the release you build on** (tag [PEGA]) **> community sources** (tag [WEB]). What you
  proved on the instance yourself (tag [PROVEN]) beats any written claim about that instance.
- Tag every recommendation with its source. When you follow the higher source over a lower one, **name the conflict**
  and the ruling, so the human can overrule it.
- Research claims you did not re-check stay marked as unverified until a read-back or runtime test confirms them.
- Read the project's own docs and notes before running broad discovery queries; prefer narrow, filtered queries over
  calls that return platform noise.

## 2. Spike before scale
### Rules
- Before building many similar pieces (rules, data pages, views, roles), name the **one assumption you are least sure
  of**, build the smallest end-to-end slice and **test it at runtime** before replicating. Source: [PROVEN]
- Decide how you will test **before** building, and check that the test path really exercises the code (a UI editor
  that bypasses the API you changed proves nothing).
- "Saved", "compiles" or "returns 200" is not "works". Verify the side effect: re-read the record, check the row was
  written, open the page as the persona. A new rule form persists only on Save; a "created and opened" form is not a
  rule yet. Source: [PROVEN]
- Every scripted "repeat until N" loop has a hard cap and a check after each pass. An uncapped UI loop can add rows or
  records you did not intend. Source: [PROVEN]
- When a step fails silently, instrument it (log, surface a message, read the server log for the exception headline)
  before redesigning. Source: [PROVEN]
- When a remote tool reports auth or connection errors, first check that the target is up before retrying the auth.

## 3. Decide and record
### Rules
- The **human owns architecture decisions**. Present 2–3 options with trade-offs and a recommendation, then record the
  decision and its reason in the project's decisions file.
- For routine build choices, decide and act. State the design in a few lines rather than re-deriving options.
- Before proposing a change to an existing rule: find what uses it, re-check that it is still needed, and state the
  impact. Source: [PROVEN]

## 4. Verified, read-back-only, assumed
### Rules
Keep three columns apart in every report and handoff:
- **Verified**: proven at runtime (case created and moved, record written and re-read, persona saw the page).
- **Read-back only**: the rule exists and its configuration was read back (rule form, XML), but it was not exercised.
- **Assumed**: configured or scripted, not read back or not tested.

Do not promote an item to "verified" because a tool reported success; some tools report "saved" without a record.
Source: [PROVEN]

## 5. Approvals
### Rules
- **Destructive or outward-facing actions** (delete, merge, lock, import, export, publish, send) need explicit approval
  **each time**. Earlier approval does not carry over.
- When asking for several approvals at once, number them and say up front that a bare "yes" means all of them.
- Do not touch the human's own open tabs, sessions or work in progress; open your own.
- Things the agent cannot do reliably go to the human as exact manual steps (values, class, rule, where to click);
  read the result back when they say done. See `automation-limits.md`.

## 6. Resumable handoffs
### Rules
- A session can end at any moment. After each completed unit of work, update the project's **handoff file** (state,
  rule and record names, blockers, next step) and the **tracker**, without being asked.
- Post a one-line status before each block of tool calls ("next: X, because Y"); avoid long silent stretches.
- Keep reusable scripts and generated payloads in a durable project folder, never only in a scratch area that is
  cleared between sessions. Generate large or repetitive payloads with a script, not by hand.
- Record any mistake that cost more than one retry as a lesson (symptom, cause, fix, verify) so the next session does
  not repeat it.
- At session end, leave a resume block: where things stand, what is verified vs assumed, the next three actions.
