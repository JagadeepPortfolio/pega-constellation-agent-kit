# Browser driver: known traps

Scope: traps met while driving Pega Infinity '25 (Dev Studio, App Studio, Constellation portals) and local HTML pages
through the gstack browse daemon from shell scripts. They cover tabs, focus, loops, output capture, daemons, screenshots
and the JS runtime. The rules in `SKILL.md` (host lock, focus before typing, capped loops, last-line output) are the
short form; each entry here adds the symptom so you can recognise the trap when you meet it.

Entries:
1. JS result looks empty or a field "isn't there"
2. A read loop closed a tab the human had open
3. A new tab without an id drove the human's tab
4. Scripts on a second instance fail or run in the wrong tab
5. Typing landed in the wrong field after a failed click
6. An "add rows until N" loop never stops
7. You cannot see the human's headed browser
8. Restarting the headed browser
9. Branch contents grid has no rows to select
10. Screenshots of a long or wide page show the wrong part
11. `node` will not start

## Entries

### 1. JS result looks empty or a field "isn't there"
- **Symptom:** a dump of form fields (Connect-REST, data page, parameter grid) prints one item or nothing. It looks like hidden inputs, frames or shadow DOM, and you retry many times.
- **Cause:** `mjs` in `scripts/as-lib.sh` and `scripts/dsf-lib.sh` is `"$B" js "..." | tail -1`. A result joined with `"\n"` loses every line but the last.
- **Fix:** in `mjs`, return one line: `.join(" ;; ")` or `JSON.stringify(...)`. For a full dump call `"$B" js` directly. When a field "is missing", suspect the output first, not the DOM.
- **Verify:** the same probe joined with " ;; " lists every expected field.
- Source: [PROVEN] · Applies to: gstack browse, any Pega studio

### 2. A read loop closed a tab the human had open
- **Symptom:** after a read-back loop (`openRule` → read → close the selected tab), tabs the human had open in Dev Studio are gone.
- **Cause:** Dev Studio reuses the existing tab for a record that is already open. `openRule` focuses the human's tab, so "the selected tab" is not proof that your script opened it.
- **Fix:** before the loop, snapshot the visible tab labels. After each read, close with `scripts/ds_close_own.sh "<label>"` only if that label was NOT in the snapshot. Never close a dirty form (`ds_close_own.sh` prints DIRTY and stops).
- **Verify:** the tab labels after the loop equal the snapshot taken before it.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 3. A new tab without an id drove the human's tab
- **Symptom:** a script meant for its own tab navigated the human's first Dev Studio tab.
- **Cause:** `"$B" newtab` sometimes prints no "tab N". `PEGA_TAB` was then empty, and `pega_tab` fell back to the first studio tab on `PEGA_HOST`.
- **Fix:** right after `newtab`, stop when the id is missing: `[ -n "$T" ] || exit 1`, then `export PEGA_TAB=$T`.
- **Verify:** `"$B" tabs` shows the new tab active and the human's tabs on their original URLs.
- Source: [PROVEN] · Applies to: gstack browse

### 4. Scripts on a second instance fail or run in the wrong tab
- **Symptom:** on another host (for example an import test instance), `pega_tab` prints `ERR PEGA_TAB n is not on host <host>`. Scripts that ignore the error (`scripts/ds_dp_run.sh`) run in whatever tab is active; scripts that check it (`scripts/ds_close_own.sh`) exit 1, sometimes with no visible output.
- **Cause:** `config/pega.env` pins `PEGA_HOST` to the main instance. `scripts/dsf.env` keeps a `PEGA_HOST` that is already set.
- **Fix:** for the other host: `. "$KIT_ROOT/config/pega.env"; export PEGA_HOST=<other host> PEGA_TAB=<tab id>` before running the scripts. For a lasting second target use `config/pega.<name>.env` with `PEGA_APP=<name>`.
- **Verify:** `pega_tab && "$B" js 'location.host'` prints the other host. A run that "worked" by luck does not count; check the host.
- Source: [PROVEN] · Applies to: kit scripts, any instance

### 5. Typing landed in the wrong field after a failed click
- **Symptom:** values show up in the wrong field: a message body in a recipient property, two values joined in one subject line. You only notice on read-back.
- **Cause:** `"$B" click '[name=...]'` timed out (overlay, hidden tab), but the next `"$B" type` still ran into the field that had focus. A tab switch by a stale label (a tab title gains "has errors") failed the same silent way.
- **Fix:** focus by JS and check it: `e.focus();e.select();return document.activeElement===e`. Type only when that returns true, otherwise abort (`scripts/as_focus.js` does this through shadow roots). Match tab labels by prefix.
- **Verify:** read every field back before Save.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio and App Studio forms

### 6. An "add rows until N" loop never stops
- **Symptom:** a form fills with blank rows (about ten blank class joins on an Association form) until someone interrupts.
- **Cause:** a Report Definition helper was reused on another rule type. Its loop counted input names (`pyJoinInfo$lN$ppyPrefix`) that do not exist on that form, and the loop had no cap.
- **Fix:** every add-row loop gets a small cap and an `ERR` exit (`scripts/ds_rd.sh` now caps col, filter and join). Before reusing a form helper on a different rule type, add ONE row by hand or JS and read the real input names; only then script it.
- **Verify:** the row count after the script equals the target count; on an unknown form the script stops with `ERR` after at most the cap.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio forms

### 7. You cannot see the human's headed browser
- **Symptom:** `"$B" tabs` shows no tabs, although the human has Pega open in the headed gstack browser.
- **Cause:** each browse daemon belongs to the folder it was started from. Running `browse` from another folder starts a separate headless daemon.
- **Fix:** find the headed daemon: `ps aux | grep browse/src/server.ts`, then `lsof -a -p <pid> -d cwd`. Set `PEGA_STUDIO_DIR` to that folder in `config/pega.env` (the scripts read its `.gstack/browse.json`), or run `"$B"` from that folder. Stay read-only unless the human asks for a change.
- **Verify:** `"$B" tabs` lists the human's Pega tabs.
- Source: [PROVEN] · Applies to: gstack browse

### 8. Restarting the headed browser
- **Symptom:** `browse stop` answers "No active page" and the daemon keeps running.
- **Cause:** `stop` acts on a page, not on the headed daemon.
- **Fix:** only with the human's approval, because it closes every tab in that browser, including non-Pega tabs. Kill the PID from `$PEGA_STUDIO_DIR/.gstack/browse.json` (the JSON has `"pid": N` with a space; grep `'"pid": *[0-9]*'`). Remove that `browse.json` and `~/.gstack/chromium-profile/Singleton*`, then run `"$B" connect` from `PEGA_STUDIO_DIR`. Open the login page and let the human sign in.
- **Verify:** `"$B" tabs` from `PEGA_STUDIO_DIR` shows the new headed session.
- Source: [PROVEN] · Applies to: gstack browse

### 9. Branch contents grid has no rows to select
- **Symptom:** the Dev Studio branch content grid has no `tr` or `role=row` cells, so row selectors find nothing.
- **Cause:** the grid is rendered as layout blocks, not a table.
- **Fix:** enter the rule-form frame (`"$B" frame --name PegaGadget1Ifr`, or `gadget "<text>"`), save `document.body.innerText` to a file, and parse it with `tools/parse_branch_contents.py <in> <out.json>`. Rows end in "N m ago"; Theme, Persona and Product rows have a blank Class cell. Return with `"$B" frame main`.
- **Verify:** the parser's "rows parsed" count matches the count shown on the branch form, with no odd rows.
- Source: [PROVEN] · Applies to: Infinity '25 Dev Studio

### 10. Screenshots of a long or wide page show the wrong part
- **Symptom:** a viewport screenshot shows the top of the page; a wide diagram or table is cut off; after a browse restart `reload` shows a blank page.
- **Cause:** `window.scrollTo` does not move the page, and `scrollIntoView` + `screenshot --viewport` is unreliable. Element screenshots are capped by the page column, and tables with a large `min-width` clip text.
- **Fix:** give the element an id via `js`, then `"$B" screenshot --selector "#id"`. For wide content set `viewport 1900x1100` (or click the page's own fit-to-width control) first. Long-text tables need fixed column widths, not a large min-width. After a daemon restart use `goto` again, not `reload`. Read page status flags from where the page sets them (for example `document.body.getAttribute('data-status')`, not `<html>`).
- **Verify:** open the PNG and check the element is complete.
- Source: [PROVEN] · Applies to: gstack browse (any page)

### 11. `node` will not start
- **Symptom:** `node` fails with `Library not loaded: libsimdjson.<n>.dylib` (or another dynamic-library error) after some other project updated a shared toolchain.
- **Cause:** a package-manager upgrade left node linked to a library version that is no longer installed.
- **Fix:** run kit JS with `$KIT_ROOT/bin/js <script>.js`. It uses `node` when node starts, else `bun` (`~/.bun/bin/bun`, installed with gstack). Do not reinstall or relink node system-wide without the human's approval; it can break their other projects.
- **Verify:** the script's output matches a previous node run.
- Source: [PROVEN] · Applies to: macOS, kit JS tools

## Rules
- Headed-browser screenshots and `eval` files must live under `/private/tmp` or the studio folder; write there, then copy. `scripts/pega-lib.sh` mirrors its `.js` probes to `/private/tmp/pega-browse-js` for this reason. Source: [PROVEN]
- Never log in to Pega for the human in the studio session. Open the login page and wait. Source: [PROVEN]
