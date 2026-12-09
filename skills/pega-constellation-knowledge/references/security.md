# Security: gotchas

Scope: access roles, Access of Role to Object (ARO) records, operators and secrets, set up through the browser. The
approval-gated build plans and the scripts live in the `pega-security-setup` skill
(`skills/pega-security-setup/SKILL.md`). Every change here is a security record: get the human's explicit yes for each
item, and read each one back.

Entries:
- `aro.sh` prints "saved" but no ARO exists
- ARO Role Name will not take a scripted value
- Role identifier gets the application prefix twice
- Integration operator or persona is rejected after an import (pointer)
- Rules

---

### `aro.sh` prints "saved" but no ARO exists
- **Symptom:** the ARO script prints `saved: MyApp:Reviewer MyOrg-MyApp-Data-Asset …` and closes its tab, but the record is not in Recents and the role's Access Class grid is empty. Header search does not find AROs, and `pega.desktop.openRule('RULE-ACCESS-ROLE-OBJ <ROLE> <CLASS>')` fails, so neither proves anything.
- **Cause:** a JavaScript error during the save was not caught, and the script reported success. The kit's `aro.sh` now fails when no Delete button appears after Save, but a script result is still not proof.
- **Fix:** after every ARO create, read the role: `scripts/ds_role_grid.sh MyApp:Reviewer` (Access Role Name form › Actions › Refresh › Access Class grid). If the row is missing, do not loop: hand the ARO to the human with exact values (role, class, ruleset, the five levels, description, usage). See `automation-limits.md`.
- **Verify:** the grid shows the class with the expected levels (Read / Write / Delete instances, Exec reports, Exec activities).
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### ARO Role Name will not take a scripted value
- **Symptom:** on the Access of Role to Object create form, the set-by-name helper (`ds_setn.sh`) cannot target the Role Name input, so the field stays empty.
- **Cause:** Role Name is an autocomplete. It needs a real pick from the suggestion list.
- **Fix:** try `scripts/aro.sh` once. If the Role Name does not resolve, ask the human to fill it (or the whole ARO) with exact values. A duplicate create form opened on top of the human's tab costs more than the hand-over.
- **Verify:** `scripts/ds_role_grid.sh <role>` shows the row.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### Role identifier gets the application prefix twice
- **Symptom:** an Access Role Name created with the label `MyApp:Reviewer` gets the identifier `MyApp:MyAppReviewer`.
- **Cause:** the '25 create form generates the identifier itself: it puts `<application>:` in front of the label (with the colon removed from the label).
- **Fix:** enter the label `Reviewer`; the identifier becomes `MyApp:Reviewer`.
- **Verify:** the saved form's identifier, and the access group's role list, show `MyApp:Reviewer`.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### Integration operator or persona is rejected after an import
- **Symptom:** 401 "There is an issue. Please contact administrator" with a valid token, or a persona that cannot log in.
- **Fix:** imported operators can arrive with Disable Operator ticked. Check with `scripts/ds_op_disabled.sh`; the full entry is in `import-deploy.md`.
- Source: [PROVEN] · Applies to: Infinity '25

## Rules
- **AROs are unversioned:** the form offers only rulesets, so `aro.sh` writes straight into the named ruleset, not into a branch. Get approval for the target ruleset. Source: [PROVEN]
- **ARO levels:** blank = no impact (falls through to dependent roles); 0 = explicit deny. Description and usage are mandatory, or Save fails with "A full description must be provided". Source: [PROVEN]
- **Persona access in App Studio** writes AROs into the persona's managed role (`MyApp:<Persona>Managed`). Script: `scripts/as_persona_access.sh`; read back with `ds_role_grid.sh`. Source: [PROVEN]
- **Shared tab strip:** Dev Studio document tabs belong to the session, so a script that closes all tabs discards the human's unsaved forms. Check the header of `mkrole2.sh` and any "Close All" step before running it while the human is working. Source: [PROVEN]
- **Secrets:** the agent never types, prints or stores OAuth client secrets or real passwords. Test operator passwords come from the human for the session only (`PEGA_TEST_PASSWORD`, `PEGA_PERSONA_PW`); fill them with `"$(…)"` and never echo them. Tests that need a client secret run in the human's own terminal. Source: [PROVEN]
