# Import and deploy: gotchas

Scope: creating an application from a Blueprint, exporting a product package, importing it into another environment,
and the first checks there. The procedure, the post-import checklist and the scripts (`importapp.sh`, `wiz_lib.sh`,
`merge25.sh`, `domerge.sh`, `as_cfg_*.sh`) live in the `pega-package-deploy` skill
(`skills/pega-package-deploy/SKILL.md`). This file explains each checklist item: symptom, cause, fix, proof. Imports,
merges and changes on shared environments are outward-facing: get the human's yes each time.

Entries:
- New Application wizard fails: "pyRuleSetVersionsToCreate(2): This instance already exists"
- Integration call returns 401 "There is an issue. Please contact administrator" with a valid token
- Connector fails after import: "cryptography operation failed, mode:2"
- Token call fails: `SSLProtocolException: Received close_notify during handshake`
- Imported reference records do not join: report-sourced lists return 0 rows
- Persona sees an empty portal after logging in
- Queue-based persona sees no work in "My work"
- Rules (diagnostics, package contents)

---

### New Application wizard fails: "pyRuleSetVersionsToCreate(2): This instance already exists"
- **Symptom:** New Application wizard (build from a Blueprint), final step: "There was a problem while creating rulesets versions … pyRuleSetVersionsToCreate(2): This instance already exists". The wizard rolls back, and the ruleset cannot be found afterwards.
- **Cause:** the **Application ID** names the application ruleset and the class-layer **Organization** names the organization ruleset. When both are the same (for example `MyOrg` / `MyOrg`), the wizard tries to create `MyOrg 01-01-01` twice. Renaming the organization record does not help; only the two ruleset-naming fields matter.
- **Fix:** before Submit, make the Application ID differ from the class-layer Organization (for example Application ID `MyOrgApp`, Organization `MyOrg`). For later applications, pick the existing organization record from the list instead of typing a new one.
- **Verify:** the wizard finishes; the application rule and both rulesets open in Dev Studio (`scripts/ds_rs_versions.sh MyOrgApp MyOrg`).
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio, Blueprint import)

Related [TRN]: if "already exists" names a **different** ruleset or class, suspect leftovers from an earlier failed run. Failed imports can leave class records behind; find and remove them (with approval) before retrying.

### Integration call returns 401 "There is an issue. Please contact administrator" with a valid token
- **Symptom:** a client-credentials token is issued, but the DX data view call returns 401 "There is an issue. Please contact administrator". The PEGA log shows nothing.
- **Cause:** the package import brought the integration operator in with **Disable Operator** ticked. The same flag silently blocks persona logins.
- **Fix:**
  1. Read the SECURITYEVENT log: `scripts/pegalog.sh "<operator ID>" 10 SECURITYEVENT`. A disabled operator shows "Authentication event … Login … failedOperator <operator> … Failure".
  2. Check every operator: `scripts/ds_op_disabled.sh OP1 OP2 …` (read-only).
  3. Untick Security tab › Disable Operator on the affected operators (security record: human approval for each).
- **Verify:** `ds_op_disabled.sh` prints `enabled`; the same call returns 200. Let the human run any test that needs the client secret in their own terminal, so the secret never enters the agent session.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, DX v2, OAuth 2.0)

### Connector fails after import: "cryptography operation failed, mode:2"
- **Symptom:** after importing into another environment, the data page Run that calls the connector shows only `ConnectorException: Caught unhandled exception: PRRuntimeException` (pyErrorPage). PegaRULES.log shows `oauth2.AuthenticationProfileSource.transform → decryptInternal … cryptography operation failed, mode:2`. Base URL, client ID and token URL are correct. "Revoke access and refresh token" does not help.
- **Cause:** the OAuth 2.0 client secret in the imported authentication profile is encrypted with the source environment's keys. Secrets survive a deploy only between servers that share encryption keys.
- **Fix:** in the target environment, **regenerate the client secret** on the provider's OAuth 2.0 client registration, and have the human paste it into the consumer's authentication profile. Never put the secret in a file or a prompt.
- **Verify:** the data page Run (`scripts/ds_dp_run.sh D_X ""`) returns rows; PegaRULES.log shows no decrypt error.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, OAuth 2.0 authentication profiles)

### Token call fails: `SSLProtocolException: Received close_notify during handshake`
- **Symptom:** after the secret is fixed, the next failure is "Token endpoint invocation failed for authentication profile '<profile>'" with `SSLProtocolException: Received close_notify during handshake`.
- **Cause:** the authentication profile's "Lowest allowable SSL/TLS version" is TLS 1.3, and the target host only negotiates TLS 1.2. It worked on the source host because that host supports 1.3.
- **Fix:** set the lowest allowable version to TLS 1.2, in the target **and** in the source package, so the next import is right.
- **Verify:** `openssl s_client -tls1_3 -connect <host>:443` shows "Cipher is (NONE)" on a 1.2-only host. After the fix, the data page Run returns rows.
- Source: [PROVEN] · Applies to: Infinity '25 (OAuth 2.0 authentication profiles)

### Imported reference records do not join: report-sourced lists return 0 rows
- **Symptom:** after import, the reference records are there with the same pyGUIDs, but list data pages sourced by reports that join on a reference (`LNK.Asset.pyGUID = .pyGUID`) return 0 rows. The first failure can be silent, for example a data transform that builds rows from that list. Cases created before the fix stay empty, because their rows were built at creation.
- **Cause:** the package carries the reference values and the column mapping, but the import does not fill the exposed reference columns. Importing a second time does not help (the rows show as "Update instances" and stay empty). Product-rule options such as "Include data types" do not change it. Only a runtime save fills the columns.
- **Fix:** re-save each affected record unchanged, through the runtime:
  - DX: `updateDataObject` on `D_<Object>Savable` with `{pyGUID, Ref:{pyGUID}}` (`dxu` in `scripts/dxq.sh`, or `scripts/dxapi.sh`); or
  - the Constellation edit form that has the reference dropdown.
  App Studio CSV import cannot map a Data Reference, and a reference-only class has no Records grid. Give such classes a list view with an Edit action so a user can re-save them. Log in again before re-checking, because data pages are cached per requestor.
- **Verify:** after a fresh login, the data page Run returns the expected rows (`scripts/ds_dp_run.sh`), and a new case builds its rows. Decide the fix (a package step or a deploy-guide step) and re-test on a fresh import.
- Source: [PROVEN] · Applies to: Infinity '25 (product import, App Studio data objects with Data References)

### Persona sees an empty portal after logging in
- **Symptom:** a test operator logs in and gets an empty page.
- **Cause:** the login page was opened on an application alias URL, which signs the next operator into that application. An operator without access to it gets nothing.
- **Fix:** start persona logins at `https://<host>/prweb/app/` (no alias), or use `scripts/persona_check.sh`.
- **Verify:** the portal title and navigation match the operator's default access group.
- Source: [PROVEN] · Applies to: Infinity '25 (Constellation portals)

### Queue-based persona sees no work in "My work"
- **Symptom:** on a freshly imported environment, a persona that works from a work queue sees nothing under "My work and queues".
- **Cause:** not proven. "Get next work" did deliver the queue items.
- **Fix:** test queue work with "Get next work", or open the item from the queue list. A case page does not offer a "Go" button for queue items.
- **Verify:** the persona can open and submit the item; `D_WorkBasket` via DX lists it (see `dx-api.md`).
- Source: [PROVEN] · Applies to: Infinity '25 (Constellation portals)

## Rules
- **Is the target up?** curl the endpoint without credentials first: a 401 means it is alive; then debug authentication. Source: [PROVEN]
- **Configuration values:** Run `D_Configuration_<id>` with Setting / Context / ContextRef; it resolves without a work page. Source: [PROVEN]
- **Logs:** read PegaRULES.log and SECURITYEVENT through the Dev Studio log viewer (`scripts/pegalog.sh FILTER LINES LOGTYPE`). Do not fetch `/prweb/DiagnosticData`: it hangs behind Basic auth. A Tracer started from a data page Run window captured nothing. Source: [PROVEN]
- **Errored data pages stay cached:** after fixing a page that failed at runtime, log in again before re-testing. Source: [PROVEN]
- **Package contents:** a product ZIP holds a rules jar (`instances_*.bin`, strings in UTF-16BE: search with `s.encode('utf-16-be')`) and a schema jar (table DDL plus `META-INF/ExternalMapping.properties`). Use them to prove whether a value left the source. Source: [PROVEN]
- **Second import run:** data rows show as "Update instances"; a class rule saved in between shows as "aged update". Source: [PROVEN]
- **Post-import order:** rulesets and locks → operators enabled → integration secrets and TLS → reference re-save → re-login → one smoke case per case type as a persona. Full list: `pega-package-deploy` › Post-import checklist. Source: [PROVEN]
