# Debugging method

Scope: how to find the real cause of a failure in a Pega Infinity '25 Constellation build before changing the design.
It covers reading the Pega log for the exception headline, checking the instance before retrying authentication,
making silent failures visible, and the test conditions that repeatedly hid bugs (input order, one-entry lists,
child order, a fresh login). Topic-specific fixes live in `rules.md`, `data-pages.md` and `case-types.md`; this file
points to them. Example names are placeholders.

Entries:
1. Problem flow with a generic error: read the full log before redesigning
2. Remote tool reports an auth or connection error
3. A step fails silently
4. The build-time test passes but the real screen is wrong
5. The error message points at the wrong thing

Rules: see the end of this file.

---

### 1. Problem flow with a generic error: read the full log before redesigning
- **Symptom:** a case goes to a problem flow with a generic message. The last 40 log lines show only the end of a
  stack trace, which seems to blame a rule (for example a decision table cell that looks up a list).
- **Cause:** the exception headline is hundreds of lines above the tail. In the observed case the real cause was
  `RuleNotFoundException … defined in rulesets which are not in your rulesetlist: {MyAppProd…}`: the application
  rule's ruleset stack had been changed (a ruleset moved to the production rulesets only). A redesign of the
  decision table followed the truncated tail and fixed nothing.
- **Fix:** pull a long log slice and grep the headlines before changing any rule:
  `scripts/pegalog.sh "<OPERATOR>" 600 PEGA > log.txt` then `grep -n -E "^20|Caused by|Exception:" log.txt`.
  Fix what the headline names. After any application-rule or access-group change, re-test an unchanged baseline
  case.
- **Verify:** the same scenario runs on a new case without the problem flow, and the log shows no new exception
  headline for that operator.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio log viewer, Constellation runtime)

### 2. Remote tool reports an auth or connection error
- **Symptom:** a script, the DX API or a browser session reports 401, a login page, a timeout or "connection
  refused".
- **Cause:** often the instance is down, restarting or asleep, not a credential problem. Retrying the login against
  a dead host wastes rounds and can lock the operator.
- **Fix:** check the target first: `curl -s -o /dev/null -w '%{http_code}' https://<host>/prweb/`. Only when the host
  answers, look at authentication (operator disabled, secret, session). Read the SECURITYEVENT log with
  `scripts/pegalog.sh "<OPERATOR>" 100 SECURITYEVENT`. Do not fetch `/prweb/DiagnosticData` or `/prweb/api/v1` from a
  browser tab: they sit behind HTTP Basic auth and hang or open a native sign-in dialog.
- **Verify:** the host returns a normal status code and the retried call succeeds.
- Source: working practice; log type and Basic-auth behaviour [PROVEN] · Applies to: Infinity '25

### 3. A step fails silently
- **Symptom:** a save, loop or data change "works" (no error dialog), but the data is wrong or missing.
- **Cause:** many failures in the rule forms and at runtime are silent: data transform save errors appear only in
  the message line; an activity can save key-only records with no log entry; a loop can drop rows without an error.
- **Fix:** make the failure visible instead of guessing repeatedly:
  - read the message line after every save (`dt_save` in `scripts/ds_dt_lib.sh`, `scripts/ds_de_value.sh`);
  - add a temporary trace row to a data transform loop (`Primary.pyDescription = Primary.pyDescription + Param.X`),
    copy-run it with `scripts/ds_dt_run_case.sh`, then remove the row;
  - compare log WARN lines for the rule before and after the change (`scripts/pegalog.sh "<rule or D_page>" 200`);
  - read the single saved record right after the step and compare its update time and fields (`data-pages.md`).
- **Verify:** the instrumentation shows the expected value at each step; then remove it.
- Source: [PROVEN] · Applies to: Infinity '25

### 4. The build-time test passes but the real screen is wrong
- **Symptom:** a rule passed its test, yet users see wrong values.
- **Cause:** the test conditions differed from real use. Seen repeatedly:
  - declare expression inputs set in a different order than the view sets them (`rules.md` entry 1);
  - list logic tested with one entry, where a -1 vs 0 bug cannot show (`rules.md` entry 6);
  - child cases tested with the rejecting child last, hiding uncommitted data (`case-types.md` entry 6);
  - a cached live check tested across logins instead of twice in one session (`data-pages.md` entry 1).
- **Fix:** write the test to match real use: UI input order, two or more list entries, every child order that
  changes the outcome, repeated actions in one session.
- **Verify:** the test fails on the old rule and passes on the fixed one.
- Source: [PROVEN] · Applies to: Infinity '25

### 5. The error message points at the wrong thing
- **Symptom:** the message suggests a missing rule, a missing key or a wrong expression, and the obvious fix does not
  help.
- **Cause / Fix (known cases):**
  - "No candidates found [possible function name, ruleset/version or number of parameter problem]": the function
    needs `tools` as its first argument (`rules.md` entry 7).
  - "Required parameters : pyGUID. cannot be blank" after the fix: a cached errored data page; re-login
    (`data-pages.md` entry 2).
  - Record update time moves but the value does not: a different data page instance, not a wrong key
    (`data-pages.md` entry 3).
  - A truncated stack trace naming a decision table: a ruleset stack change (entry 1).
- **Verify:** apply the fix for the real cause and re-run the same scenario on a new case.
- Source: [PROVEN] · Applies to: Infinity '25

---

## Rules
- Before redesigning anything after a runtime failure, find the exception headline in a long log slice (entry 1).
  Source: [PROVEN].
- Check that the instance is up before retrying authentication (entry 2). Source: working practice.
- When a step fails silently, instrument it (message line, trace row, log compare, single-record read) rather than
  guess again (entry 3). Source: [PROVEN].
- If a diagnosis survives only one test case, it is not proven; test a second, different case. Source: [PROVEN].
- After an application-rule, access-group or ruleset-stack change, re-test an unchanged baseline scenario.
  Source: [PROVEN].
