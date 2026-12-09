---
name: pega-security-setup
description: >-
  Set up Pega Infinity '25 security through the browser, as approval-gated plans: access groups,
  roles and their dependency chain, Access of Role to Object, operators, work queues and work groups, the App Studio
  persona access grid. Each change is read back. Use when creating or changing operators, roles, AROs, access groups or
  queues. Trigger phrases: "create the operators", "add the ARO", "work queue", "access group", "/pega-security-setup".
---

# Pega security setup

> **Status (v0.1-draft):** the scripts were proven on Pega Infinity '25 during a reference build, then ported zsh → bash and stub-tested. They have not been re-run on a live instance since the port. Read back every result.

**Every change here is a security record: get the human's explicit yes for each item.** A "yes" to a numbered list means all of the items; say so before acting.

## Plans from the App Spec
`generators/gen_build_plans.py` also writes, per application:
- `W01-work-queues.sh`: one `mkwq.sh` call per queue.
- `S<NN>-<Persona>.sh`: the persona on its first stage (`mk_persona.sh`), case type and data object access (`as_persona_access.sh`), and test operators (`mkop.sh`).

How they behave:
- **Approval:** these plans **stop unless `APPROVED=yes`**. Show the plan to the human first, and set it only after their explicit yes.
- **Resume:** steps are numbered and not safe to repeat. After a failure, fix the cause and resume with `FROM=<n>`.
- **Access rows** set Open / Run reports / Modify / Delete exactly as the spec says. They never switch off View audit history, which other personas share.
- **DEFER lines** list what stays manual: adding an existing persona to further case types, custom portals, and Create-menu checks.

## Rules
- **Passwords:**
  - New operators get `PEGA_TEST_PASSWORD`. The human chooses it, and it is exported for the session only (`mkop.sh` stops without it).
  - Never print a password, and never store one in a file.
- **AROs:** `aro.sh` can print "saved" without a record. Verify on the role's ARO grid (`ds_role_grid.sh`). Search does not find AROs.
- **Role labels:** don't double the application prefix.
- **`mkrole2.sh`** closes only its own tab (the old close-all-tabs step was removed). Still check no unsaved form of the human is open in the same Dev Studio.
- **Imported operators** may arrive disabled (a DX 401 for an integration operator). Check with `ds_op_disabled.sh`.
- **Work queues:** set the work group and manager (`ds_wq_set_workgroup.sh`), then read them back.

## Scripts
<!-- scripts:start -->
Scripts owned by this skill (20), all in `$KIT_ROOT/scripts/`. Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.

| Script | What it does (header) |
|---|---|
| `scripts/agrole.sh` | AGNAME NEWROLE OLDROLE — replace the organization base role row on a persona access group with the persona role |
| `scripts/aro.sh` | ROLE CLASS RULESET "LABEL" OPEN MODIFY DELETE SEARCH EXEC "DESCRIPTION" "USAGE" |
| `scripts/as_persona_access.sh` | "<Persona>" "Data Objects\|Case Types" '<Row>=<json set>' ['<Row>=<json set>' ...] |
| `scripts/ds_ag_default_portal.sh` | AG PORTAL — Dev Studio: open access group AG, tick the "Default" radio (pyIsDefaultPortal) on the row whose |
| `scripts/ds_ag_read.sh` | AG [AG...] — READ-ONLY: open each access group (openRule DATA-ADMIN-OPERATOR-ACCESSGROUP <AG>), View XML, print |
| `scripts/ds_op_disabled.sh` | OPERATOR... — READ-ONLY (2026-11-07): open each Operator ID by key (Close All between) and print |
| `scripts/ds_op_name.sh` | OPERATOR "Full name" EMAIL — set Operator ID Full name (pyUserName) + email (pyAddresses(Email).pyEmailAddress), |
| `scripts/ds_op_wbfirst.sh` | OPERATOR — Dev Studio: open operator, Work tab, tick "Get from work queues first" (pyWorkbasketFirst), Save, |
| `scripts/ds_role_dependent.sh` | ROLE DEPENDENTROLE — Save As an Access Role Name into PEGA_RS/PEGA_RSV (same name; skipped if it already |
| `scripts/ds_role_grid.sh` | ROLE [ROLE...] — READ-ONLY: open each Access Role Name in Dev Studio (openRuleByClassAndName) and print its |
| `scripts/ds_wq_set_workgroup.sh` | QUEUE WORKGROUP — set a work queue's Work group (Data-Admin-WorkBasket.pyWorkGroup), Save, XML read-back. |
| `scripts/mk_persona.sh` | "<Case type>" <stage-index 0..> "<Persona name>" — MyApp practice instance, developer's GStack Browser. |
| `scripts/mkop.sh` | OPID "LABEL" ACCESSGROUP UNIT WORKQUEUE(-) — P3.04 create one test operator (user-approved standard password) |
| `scripts/mkrole.sh` | ROLE DEPENDENT "DESCRIPTION" "USAGE"  — create access role in current branch (Dev Studio Create > Security), set dependency, check in |
| `scripts/mkrole2.sh` | ROLE DEPENDENT "DESCRIPTION" — create access role in the current app's ruleset (no branch), one dependent role |
| `scripts/mkwq.sh` | APP UNIT [resume] — create work queue <APP>:<WQ_NAME> (WQ_NAME env, default IntegrationErrors) in PEGA_ORG / PEGA_DIVISION / UNIT, |
| `scripts/oprs.sh` | OPID RULESET — retag an operator record to its app ruleset (packaging fix) |
| `scripts/setag.sh` | AGNAME ORGROLE MANAGER(yes\|no) — set default portal WebPortal and the organization base role on a Blueprint persona access group |
| `scripts/setorg.sh` | usage: setorg.sh APPID UNIT APPLAYER   (organization from PEGA_ORG, division from PEGA_DIVISION, default Administration) |
| `scripts/setrm.js` | browser JS snippet, injected by pega-lib.sh |
<!-- scripts:end -->
