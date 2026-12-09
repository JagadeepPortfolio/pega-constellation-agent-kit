# Build session: known traps

Scope: working-agreement traps from a browser-only Pega Infinity '25 build done together with a human architect:
approvals, hand-overs, changes to rules that are already built, instance access and session ends. `SKILL.md` §4, §5
and §7 hold the short rules; the entries below add what went wrong and how to check you got it right.

Entries:
1. A bare "yes" to several approval questions
2. Automation keeps retrying a step the human could do in a minute
3. A "small fix" to an existing rule breaks a built path
4. Edits landed on the wrong instance
5. The next session has to rediscover everything

## Entries

### 1. A bare "yes" to several approval questions
- **Symptom:** you asked a numbered list of approval questions (create an operator, add an association, delete a test rule) and the answer is just "yes".
- **Cause:** asking again annoys the human, but acting on an unstated reading is risky for destructive items.
- **Fix:** say in one line how you read it ("approval for all three"), then act. A destructive item still needs its own approval in each later turn; approval does not carry over. Before creating or editing a form, check which Dev Studio tabs the human has open so you do not duplicate or overwrite one (see `pega-browser-driver` lessons, entry 2).
- **Verify:** your one-line reading is visible in the chat before the first change.
- Source: [PROVEN] · Applies to: any build session

### 2. Automation keeps retrying a step the human could do in a minute
- **Symptom:** a script loops on a flow-shape edit, a condition builder row or an autocomplete picker, and the human waits.
- **Cause:** these steps are known automation limits (see `pega-devstudio-forms` SKILL.md "Hand to the user" and `pega-constellation-knowledge/references/automation-limits.md`). The human is faster on them than a retry loop.
- **Fix:** after at most one failed automated attempt, hand the step over with:
  - exactly what to enter: rule, tab, field and value or expression, each in a copy-ready code span;
  - where it lives: the flow name and its class (the human will ask "which flow?" otherwise).

  When the human says "done" or "check", read it back without being asked (`scripts/ds_flow_xml.sh`, `scripts/ds_rd.sh show`, or Refresh and a field read), report the wiring or values, and update the tracker.
- **Verify:** the read-back shows the exact values you handed over.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio and App Studio

### 3. A "small fix" to an existing rule breaks a built path
- **Symptom:** an old tracker note proposes a one-line change to a shared rule. Example: add an `OR Param.pyGUID = ""` branch to the "is this a new record?" When rule of a savable data page. Every update path that calls the page with a blank key would then silently create a stray record, and nothing in the design needed the change.
- **Cause:** tracker items go stale after later design changes. A shared rule (When, data transform, data page, flow, view, case type, role) has callers you no longer have in mind.
- **Fix:** before proposing or making any change to an existing rule:
  1. Find its users: Dev Studio Actions › View references, a grep of the handoff and tracker for the rule name, and the flows and data transforms that call it.
  2. Re-check the item against the current design and what the business asked for, not only the tracker note. Mark it "Not needed" when nothing requires it.
  3. In the proposal, list the impacted rules and paths and why they stay safe, or what must be re-tested. Only then build it or hand it over.
- **Verify:** after the change, re-run the runtime tests of every impacted path you listed.
- Source: [PROVEN] · Applies to: any build session

### 4. Edits landed on the wrong instance
- **Symptom:** a script edits a tab on an older or practice instance that is still open next to the real build target.
- **Cause:** without a host filter, the script picked the first Dev Studio tab it found.
- **Fix:** work on any instance the human gives you this way:
  - read and verify freely in the human's browser;
  - make edits only for items the human approved, and destructive actions only with approval each time;
  - check the URL host before every edit. `pega_tab` filters by `PEGA_HOST` from `config/pega.env`; set it for each instance (see `pega-browser-driver` lessons, entry 4);
  - never log in for the human.

  Treat an instance you cannot reset yourself as costly to damage: read first, change little.
- **Verify:** `"$B" js 'location.host'` in the tab you are about to edit equals `PEGA_HOST`.
- Source: [PROVEN] · Applies to: kit scripts, any instance

### 5. The next session has to rediscover everything
- **Symptom:** a new session spends its first hour finding which rules exist, which IDs were used and what was left half-done.
- **Cause:** the session ended abruptly, and state lived only in the chat.
- **Fix:** keep the handoff current during the session (`SKILL.md` §5). At the end, without being asked: write the "RESUME HERE" block (state, IDs, next steps, learnings), sync tracker statuses, add or refresh memory notes, move proven helpers into the kit scripts or skills, and update the tools README.
- **Verify:** a fresh session can name the next step from the handoff alone.
- Source: [PROVEN] · Applies to: any build session
