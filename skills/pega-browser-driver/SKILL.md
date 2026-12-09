---
name: pega-browser-driver
description: >-
  Drive Pega Infinity '25 (Dev Studio, App Studio, Constellation portals) through the
  gstack browse daemon safely: studio session (the human's headed tab, host-locked, never logs out) vs persona
  session (isolated daemon), frame model, gadget lookup, login guard, focus checks before typing, browser JS
  snippets. Every other pega-* skill builds on it. Use when a Pega task must be done in the browser or a
  pega script fails on tabs, frames, focus or login. Trigger phrases: "drive the browser", "which tab",
  "frame not found", "/pega-browser-driver".
---

# Pega browser driver (gstack browse)

> **Status (v0.1-draft):** the scripts were proven on Pega Infinity '25 during a reference build, then ported zsh → bash and stub-tested. They have not been re-run on a live instance since the port. Read back every result.

## Sessions
- **Studio session:** the human's headed gstack browser (`PEGA_STUDIO_DIR`, `PEGA_STUDIO_BROWSE_STATE`). The human logs in, and scripts only use tabs on `PEGA_HOST` (`pega_tab`). Never log in or out here, and never close tabs you didn't open.
- **Persona session:** an isolated daemon (`PEGA_PERSONA_BROWSE_STATE`) for logging in as test operators. The password comes from `PEGA_PERSONA_PW`, which is set for the session only.

## Setup
```bash
export KIT_ROOT=/path/to/pega-constellation-agent-kit
cp "$KIT_ROOT/config/pega.env.example" "$KIT_ROOT/config/pega.env"   # fill in host, context, ruleset, studio dir
. "$KIT_ROOT/config/pega.env"
. "$KIT_ROOT/scripts/as-lib.sh"     # App Studio + general helpers   (or scripts/dsf-lib.sh for Dev Studio forms)
pega_tab || exit 1                  # selects the Dev/App Studio tab on PEGA_HOST, or stops
```

## Rules
- **Never type the user's own credentials.** If the studio tab shows a login page, stop and ask the human.
- **Host lock:** `pega_tab` refuses tabs on any other host. Never point a script at the user's other tabs.
- **Focus before typing:** after a failed click, `type` goes to the previously focused field. Check `document.activeElement` first.
- **Cap every loop** ("add rows until N"), and re-read the page after any navigation.
- **Dialogs:** never trigger `alert`/`confirm`. Scope selectors to the dialog that was just opened, because failed saves stack dialogs.
- `browse js` output: only the last line comes back (`mjs`). Join multi-line results with " ;; ".
- All shell files run under bash 3.2+ with `set +B` (see `tests/lint.sh`).

## References
- `references/browser-automation-recipes.md`: frame model, browse rules, script catalog, App Studio view editor notes.
- `references/lessons.md`: known traps as symptom → cause → fix → verify.

## Scripts
<!-- scripts:start -->
Scripts owned by this skill (38), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/agg.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/as_deep.js` | Deep element at viewport point (window.__xy=[x,y] CSS px), piercing shadow roots and same-origin iframes. Returns a path. |
| `scripts/as_deeptext.js` | Visible text of the page through open shadow roots, skipping SCRIPT/STYLE; window.__from = start marker (optional), window.__len = max chars. |
| `scripts/as_focus.js` | — focus the visible INPUT/TEXTAREA (through shadow roots) and verify it really has focus before typing. |
| `scripts/as_mark.js` | Mark (data-pick=1) and scroll into view the visible li[role=treeitem] whose text equals window.__pick; real-click it afterwards from the shell. |
| `scripts/as_shadowmark.js` | In open shadow roots (Constellation dialogs), find the visible leaf whose text == window.__txt and mark the nearest |
| `scripts/bt.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/cb.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/clicktab.sh` | usage: clicktab.sh <frameName> <role> <exact text> |
| `scripts/clk.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/cm.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/deep.sh` | TAB "click\|list\|exists" "TEXT" [nth]  — find elements by exact visible text through open shadow roots |
| `scripts/devswitch.sh` | "<exact app label>"  e.g. "MyOrg Enterprise", "My Application (MyApp)" |
| `scripts/dl.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/dlg.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/ds_close_own.sh` | "TAB TEXT" — close the SELECTED Dev Studio document tab, only if its label contains TAB TEXT (a rule Claude just |
| `scripts/dsf-lib.sh` | — shared helpers for the pega-devstudio-forms scripts (Pega Infinity '25 Dev Studio, gstack browse daemon). |
| `scripts/dsf.env` | - sourced by every ds_* / as_* wrapper. Loads config/pega.env and refuses to run half-configured. |
| `scripts/f.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/fi.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/frin.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/frtxt.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/ifn.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/inputs.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/lbl.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/lp.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/pat.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/pega-lib.sh` | — shared helpers for the Pega gstack-browse scripts. Source it: . "$(dirname "${BASH_SOURCE[0]:-$0}")/pega-lib.sh" |
| `scripts/pegalog.sh` | [FILTER] [LINES] [LOGTYPE] [TAB] — print the newest LINES lines of a Pega log, filtered by FILTER. |
| `scripts/sel.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/selall.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/selinfo.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/selopts.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/sels.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/srch.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/switchapp.sh` | "<menu label>"  e.g. "Citizen Services Management System (CSMS)" — switch Dev Studio app and return to Dev Studio |
| `scripts/top.js` | browser JS snippet, injected by pega-lib.sh |
| `scripts/txt.js` | browser JS snippet, injected by pega-lib.sh |
<!-- scripts:end -->
