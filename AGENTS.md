# AGENTS.md: Pega Constellation agent kit

Entry point for any coding agent. Claude Code users can load the same `skills/` folders as skills.

## Before any Pega work
1. **Read** [`skills/pega-build-session/SKILL.md`](skills/pega-build-session/SKILL.md): session start, approvals, checkpoints.
2. **Load config:** `export KIT_ROOT=<this repo>; . "$KIT_ROOT/config/pega.env"`. Scripts stop if anything is missing.
3. **Browser:** the human runs the headed gstack browser and logs in. You drive it through `scripts/as-lib.sh` / `scripts/dsf-lib.sh` (`pega_tab` first).
   - In a sandbox without browser access, ask the human to run the browse daemon outside the sandbox.

## Design → build
The App Spec (`spec/`) is the single design source. Validate it, then generate the plans, tracker, design doc and test plan with `generators/`. When the design changes, edit the spec and regenerate; don't hand-edit generated files.

## Hard rules
- **Never type the user's credentials, never store passwords in files,** and never drive tabs on another host.
- **Ask before each:** delete, security record, shared-data change, merge, import, lock, anything with a secret. A "yes" to a numbered list means all items; say that before acting.
- **Read back every change.** Keep *verified at runtime*, *read back only* and *assumed* separate when reporting.
- **Prefer App Studio.** Use Dev Studio only as a stated fallback. Never author Java rules.

## Skills
| Skill | Purpose |
|---|---|
| [`pega-app-delivery`](skills/pega-app-delivery/SKILL.md) | Orchestrate building a Pega Infinity '25 Constellation application end to end through the kit: |
| [`pega-appstudio`](skills/pega-appstudio/SKILL.md) | Build Pega Infinity '25 Constellation apps in App Studio through the browser: |
| [`pega-blueprint`](skills/pega-blueprint/SKILL.md) | Generate a Pega GenAI Blueprint end-to-end by driving the gstack headless browser: |
| [`pega-browser-driver`](skills/pega-browser-driver/SKILL.md) | Drive Pega Infinity '25 (Dev Studio, App Studio, Constellation portals) through the gstack browse daemon safely: |
| [`pega-build-session`](skills/pega-build-session/SKILL.md) | Run a Pega Infinity build session safely and resumably through the browser (gstack browse + kit scripts, no authoring plugin): |
| [`pega-build-tracker`](skills/pega-build-tracker/SKILL.md) | Track a Pega build as a task workbook: |
| [`pega-constellation-knowledge`](skills/pega-constellation-knowledge/SKILL.md) | Reference library for Pega Infinity '25 Constellation builds: |
| [`pega-devstudio-forms`](skills/pega-devstudio-forms/SKILL.md) | Build and read Pega Infinity '25 Dev Studio rule forms through the gstack browser with tested scripts, without the authoring plugin: |
| [`pega-docgen`](skills/pega-docgen/SKILL.md) | Generate and edit Pega solution and test documents as Word files: |
| [`pega-dx-runtime-test`](skills/pega-dx-runtime-test/SKILL.md) | Runtime-test Pega Constellation behaviour (savable data pages and their save plans, data object create/update/delete, data views with parameters, validation messages) by calling the DX API v2 from an open Constellation portal tab, reusing the author's session so nobody is logged out. |
| [`pega-package-deploy`](skills/pega-package-deploy/SKILL.md) | Package and move a Pega Infinity '25 application: |
| [`pega-rule-readback`](skills/pega-rule-readback/SKILL.md) | Verify Pega Infinity '25 rules after any change, by reading them back through the browser: |
| [`pega-security-setup`](skills/pega-security-setup/SKILL.md) | Set up Pega Infinity '25 security through the browser, as approval-gated plans: |
| [`pega-solution-design`](skills/pega-solution-design/SKILL.md) | Turn a business brief into a Pega Infinity '25 Constellation solution design that the build can follow: |
| [`pega-ui-persona-test`](skills/pega-ui-persona-test/SKILL.md) | Test a Pega Constellation app the way a tester does: |

## Running scripts
All runtime scripts live in `scripts/` (bash 3.2+). Every skill's `SKILL.md` lists the scripts it owns, with their header lines.
