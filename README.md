# Pega Constellation agent kit

Skills, scripts and checks that let a coding agent (Claude Code, Codex, others) design, build, test and package
**Pega Infinity '25 Constellation** applications through **browser control** (gstack `browse`). There is no authoring
plugin and no API-only shortcut: every change is made in App Studio / Dev Studio like a developer would, then read back.

> **Status: v0.1-draft (private).** The scripts were proven on Infinity '25 during a reference build, then ported
> zsh → bash and stub-tested. They have not yet been re-run end to end on a live instance (phase P5).

## Requirements
- **gstack `browse`**: the headed browser for the human's studio session, plus an isolated daemon for personas.
- **bash 3.2+** (macOS `/bin/bash` is fine), `python3`. `bun` or `node` for the JS generators (`bin/js` picks whichever works).
- *Optional:*
  - `python-docx` in a venv, for docgen.
  - `shellcheck`, for `tests/lint.sh`.

## Setup
```bash
export KIT_ROOT=/path/to/pega-constellation-agent-kit
cp "$KIT_ROOT/config/pega.env.example" "$KIT_ROOT/config/pega.env"   # gitignored; no passwords in it
$EDITOR "$KIT_ROOT/config/pega.env"    # PEGA_HOST, PEGA_CTX, PEGA_RS, PEGA_RSV, PEGA_STUDIO_DIR, ...
. "$KIT_ROOT/config/pega.env"
```
Scripts stop with a message when a required setting is missing.

**Passwords:** export them only for the session.
- `PEGA_PERSONA_PW`: persona test logins.
- `PEGA_TEST_PASSWORD`: operators created by `mkop.sh`.

**Claude Code:**
- Point it at `skills/`: symlink each folder into `~/.claude/skills/`, or wait for the plugin marketplace in P6.
- Skills from an older setup with the same name should be removed first.

**Other agents:** start from [`AGENTS.md`](AGENTS.md).

## Workflow
1. **Design:** write an App Spec (see [`spec/README.md`](spec/README.md)) and validate it with `python3 generators/spec_lib.py`.
2. **Generate:** the build plans, task workbook, design doc and test plan.
3. **Build** in the browser with the skills and the generated plans, reading back every result.
4. **Test** as personas, then package and deploy.

## Safety model
- **Approval gates:** deletes, security records, shared-data changes, merges, imports, locks and anything involving a secret need the human's explicit yes for each item.
- **Never type the user's credentials.** The studio session belongs to the human. Personas log in only in the isolated daemon.
- **Host lock:** scripts drive only tabs on `PEGA_HOST`, and never close tabs they didn't open.
- **Check-out → save → check-in** on rulesets with check-out enabled.
- **Read back every change.** "Saved" printed by a script is not proof.

## Layout
```
skills/<skill>/SKILL.md     what to do, when, limits; scripts table generated from scripts/INDEX.tsv
skills/<skill>/references/  deep docs, loaded on demand
scripts/                    flat runtime: bash + browser JS snippets + small python helpers (call each other by name)
spec/                       App Spec schema + examples (the design, machine-readable)
generators/                 spec → build plans, task workbook, design doc, test plan
tools/                      build-tracker helpers, blueprint, docx dump, docs fetch
bin/js                      run a JS tool with node, or bun when node is broken
config/pega.env.example     settings template
tests/                      lint.sh (syntax, shellcheck, set +B guard, references, skill frontmatter, script index, generator tests, optional blocklist)
```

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

## Tests
```bash
bash tests/lint.sh                                        # static checks
KIT_BLOCKLIST=/path/outside/repo/blocklist.txt bash tests/lint.sh   # + forbidden-name scan
```
