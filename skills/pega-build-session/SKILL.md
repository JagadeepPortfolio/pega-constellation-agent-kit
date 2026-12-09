---
name: pega-build-session
description: >-
  Run a Pega Infinity build session safely and resumably through the browser
  (gstack browse + kit scripts, no authoring plugin): session-start health
  checks, approval gates, check-out / check-in, optional branch merge in Dev
  Studio, spike-before-scale for risky mechanics, and end-of-item checkpoints
  (handoff file, tracker, memory). Use at the start of any Pega
  build/configuration session, when the user says "continue P<n>", "resume the
  build", "next phase", or after a context reset. Trigger phrases: "continue
  the build", "resume", "P4 continue", "/pega-build-session".
---

# Pega build session protocol

The kit builds through the browser only: Dev Studio / App Studio forms driven by scripts, with every change read back. It never uses the pega-infinity-authoring plugin or AI authoring tools.

Companion skills:
- `pega-browser-driver` for data records, deletes, imports and merges;
- `pega-devstudio-forms` for rule building and read-back (reports, data pages, associations, Save As, flow XML);
- `pega-dx-runtime-test` to prove runtime behaviour.

## 1. Session start (before any rule work)
1. **Read the resume point:** the project's HANDOFF "RESUME HERE" block (or the latest `SESSION-HANDOFF-*.md`), the tools README and the tracker's current phase rows. Read the project memory too, but verify any rule, file or flag it names still exists before relying on it.
2. **Instance health:** `curl -s -o /dev/null -w '%{http_code}' <instance>/prweb/`. **503** means the instance is stopped: ask the user to restart it, and don't loop on retries.
3. **Config:** `. "$KIT_ROOT/config/pega.env"` (`PEGA_HOST`, `PEGA_CTX`, `PEGA_RS`, `PEGA_RSV`). Scripts stop if any is missing.
4. **Browser:** `$B tabs`, then pick the tab. Tab ids change between sessions, and scripts only drive tabs on `PEGA_HOST`. Open a Work Portal tab only when a DX test is due (Launch Portal › Work Portal).
5. **Never type the user's credentials.** If a login page shows in the studio tab, stop and ask the user to sign in.

## 2. Plan the item: name the riskiest assumption
- In 3–5 lines, state the design, the rule list, and **the one runtime mechanic you are least sure of** (save plans, DX payload rules, commit behaviour, expression resolution, wizard behaviour).
- **Spike it first:** one class or record end to end, with a runtime test (`pega-dx-runtime-test`). Replicate only after it's proven, using a generator.
- Choose the runtime test path *before* building. App Studio Records does not exercise savable pages, and DX rejects fields that aren't on a view.

## 3. Build
1. Rules go into an unlocked dev ruleset version (`PEGA_RS` / `PEGA_RSV`), or into a branch if the project uses branches (see 3.4).
2. Build with `pega-devstudio-forms` and the App Studio scripts. Prefer App Studio; fall back to Dev Studio only when App Studio can't do it, and say why.
3. **Check out → Save → check in** for every rule change when check-out is enabled on the ruleset.
4. **Branch builds (optional):** create the branch in the UI, build into it, then merge in Dev Studio: `merge25.sh APPNODE BRANCH`, then `domerge.sh "<version>"`. Re-verify after the merge (the rule's ruleset is `<RS>` and the target version). A password-locked target means choosing "Create new version". Ask before locking rulesets; the user may prefer to lock them themselves.
5. **Hand the user the steps automation can't do**, with exact values (When conditions, pickers, flow shapes; see the automation-limits catalog), then **read them back** (`ds_flow_xml.sh`, `ds_rd.sh show`, `ds_xml.sh`).

## 4. Approvals and communication
- Ask per item for deletes, security records, shared-data changes and anything with a secret. Destructive or outward-facing actions (delete, merge, lock, re-parent, data changes on shared records, deleting branches) need explicit approval each time.
- When the user answers "yes" to a numbered list of approval questions, say how you read it ("approval for all three") before acting.
- Never close or overwrite the user's open Dev Studio tabs.
- Post a one-line status before each block of tool calls ("next: X, because Y"). Long silent runs aren't acceptable; the user follows from another device.
- Report outcomes faithfully. Keep **compiled**, **verified at runtime** and **assumed** separate.

## 5. Checkpoint after every completed item (unprompted)
1. Update the tracker: edit the tracker data, regenerate the workbook (it keeps user-typed statuses), then `set_status.py TASK "Done – verified|Done – not runtime-tested|In progress" "evidence"`.
2. Append evidence to the project's evidence folder (`$PEGA_EVIDENCE_DIR`).
3. Rewrite the handoff from `handoff-template.md` (dated entry plus the "RESUME HERE" block).
4. Update the project memory state file. Add a feedback memory for any mistake that cost more than one retry.
5. Keep reusable scripts in `<project>/tools/`. Never leave them only in the session scratchpad, which is deleted.

**Status honesty:**
- "Done – verified" needs runtime proof (case ID, DX result, data page Run rows).
- A read-back alone is "Done – not runtime-tested".
- A script that printed "saved" isn't proof: read the banner and the values after Actions › Refresh.

## 6. Efficiency
- Prefer narrow, filtered searches (by class or rule name) over broad discovery; check the evidence docs first.
- Versioned rule keys include a timestamp. Read them from the search results; don't guess them.
- Decide, then build. Don't re-derive the same options across several long thinking passes.

## 7. Known '25 traps (learned the hard way)
- **"Create and open" ≠ saved:** three validate rules logged as created never existed. After every create: Save, confirm the Delete button + a search hit; never log "created" earlier.
- **Read back what the user (or App Studio) changed** before building on it: an App Studio decision once didn't persist, and App Studio saves can regenerate flow actions (re-check Validation / routing). Close All first – open tabs return stale XML; never close the user's dirty forms.
- **Copy-run beats screenshots** for runtime proof: DX `viewType=none` for status/stage/assignments, `ds_dt_run_case.sh` for case data.
- **Speed preference:** when the user says read-backs are too slow, trust the script's own App Studio read-back and keep XML reads for ambiguous outputs only.
- **End of session:** HANDOFF "RESUME HERE" block (state, IDs, next steps, learnings), tracker statuses, memory, skill/tool updates – the user expects this without asking.
- **App Studio data object tables are fully exposed (no BLOB).** Add fields in App Studio's Data model, or set Max length and run `optprop.sh` for properties created in Dev Studio. A non-column property makes Obj-Save fail silently. Page properties can't be stored.
- **When a step fails with no message,** do one debug-block bisection, then ask the user to run the Tracer while you fire the call. Never author Java steps.
- **Custom save-plan activities:** DX doesn't commit them (add `Commit`), and Obj-Save doesn't stamp px create/update (use Property-Set-Special).
- **Data object forms** come from `pyPrimaryFields` (also the DX field allow-list). Records Manager and Explore Data read the class's default list page `D_<Class>List`.
- **Browser:** reload only the `Developer` iframe to refresh the Branches explorer; never reload a portal tab mid-test (it can fall back to another app); App Studio editors need `deep.sh` (shadow DOM).

## References
- `references/lessons.md`: known traps as symptom → cause → fix → verify.

## All scripts owned by this skill
<!-- scripts:start -->
This skill owns no scripts.
<!-- scripts:end -->
