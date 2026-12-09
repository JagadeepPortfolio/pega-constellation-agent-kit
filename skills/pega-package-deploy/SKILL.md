---
name: pega-package-deploy
description: >-
  Package and move a Pega Infinity '25 application: branch merge, product rule export check,
  import wizard, configuration sets, and the post-import checklist (environment config, OAuth secret regeneration,
  disabled operators, reference re-save, timers, cache re-login, smoke test). Use for merges, exports, imports and
  first checks on a new environment. Trigger phrases: "merge the branch", "import the package", "post-import check",
  "/pega-package-deploy".
---

# Pega package and deploy

> **Status (v0.1-draft):** the scripts were proven on Pega Infinity '25 during a reference build, then ported zsh → bash and stub-tested. They have not been re-run on a live instance since the port. Read back every result.

**Merges, imports, locks and config changes on shared environments are outward-facing: ask each time.**

## Post-import checklist (generic)
1. **Rulesets:** versions and locks are as expected, and there is an unlocked build target.
2. **Operators:** imported operators can arrive with Disable Operator ticked. Check them all.
3. **Integrations:**
   - Base URLs and token URLs are per environment.
   - OAuth "cryptography operation failed, mode:2" means: regenerate the client secret in that environment.
4. **Reference data:** imported references may not join until each record is re-saved.
5. **Timers and config sets:** restore the production values after testing.
6. **Caches:**
   - Errored data pages stay cached, so log in again before retesting.
   - Access-group pickers refresh only after a fresh login.
7. **Smoke test:** run one case per case type as a persona (`pega-ui-persona-test`).

## Scripts
<!-- scripts:start -->
Scripts owned by this skill (13), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/as_cfg_add.sh` | "NAME" ID "SET" TYPE VALUE ["DESCRIPTION"] — App Studio › Settings › Configurations › Add configuration (proven 2026-11-12, MyApp2 |
| `scripts/as_cfg_remove.sh` | "<configuration name>" "<configuration set>" [confirm] — App Studio › Settings › Configurations (page must be open): click the row's |
| `scripts/as_cfg_set.sh` | "NAME" VALUE (number or text/URL settings since 2026-11-14) — App Studio › Settings › Configurations › row NAME › Edit this setting › value → real-click Submit; re-reads the list. |
| `scripts/as_cfg_set_before_text.sh` | as_cfg_set.sh "NAME" VALUE — App Studio › Settings › Configurations › row NAME › Edit this setting › value → real-click Submit; re-reads the list. |
| `scripts/domerge.sh` | "<target for l1>" "<target for l2>"   (value text: "Create new version" or a version) |
| `scripts/impall.sh` | "Data object label" CSVFILE — App Studio import, Add only, auto-mapped fields |
| `scripts/impmap.sh` | MATCHFIELD CSVFILE — map import rows (2 of 4): each source field to the same-named target field; set match property |
| `scripts/importapp.sh` | usage: importapp.sh FILE APPID UNIT   (stops on the review screen, does not submit) |
| `scripts/impstart.sh` | "Data object label" CSVFILE — open App Studio data object > Records > Import, upload CSV, go to mapping step |
| `scripts/merge25.sh` | usage: merge25.sh APPNODE BRANCH   -> opens the merge wizard and prints targets (does not click Merge) |
| `scripts/rsfix.sh` | ID RULESET [open\|-] KEYTYPE — retag a data record (operator, work queue) to its app ruleset |
| `scripts/wiz_lib.sh` | – drive the Dev Studio Import wizard in the active tab (2026-11-14). Source after as-lib.sh. |
| `scripts/wizrun.sh` | FRAME CLASS — user-approved Delete a Class run in an already-open wizard frame (no reference search); returns wizard to start via Back |
<!-- scripts:end -->
