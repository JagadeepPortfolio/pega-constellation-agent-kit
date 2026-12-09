# Data pages and report definitions

Scope: problems met with data pages and the report definitions that source them in a Pega Infinity '25
Constellation application: caching (scope and refresh strategy), errored instances that stay in the session,
savable data pages and their parameter identity, saving from activities, and report filters with optional
parameters. For a parent case reading data saved by its last child case, see `case-types.md`. Example names
(D_ItemList, D_ItemSavable, MyOrg-MyApp-Data-Item) are placeholders.

Entries:
1. A live check (duplicate, availability) misses on the second try in the same session
2. A data page still fails after the rule was fixed
3. Save Data Page "saves" but the value does not change
4. An activity loop saves key-only records
5. A report-sourced data page returns 0 rows when a parameter is blank

Rules: see the end of this file.

---

### 1. A live check (duplicate, availability) misses on the second try in the same session
- **Symptom:** a lookup data page used as a runtime check (for example "is there already an active Item with this
  code?") works for the first case, then misses a real duplicate for the next case created in the same login
  session. After a fresh login it works again.
- **Cause:** in Constellation, one user's case actions share one thread. A thread-scoped data page with refresh
  strategy "never" is loaded once (here with 0 matches) and reused for the rest of the session.
- **Fix:** for every data page used as a live check (duplicates, availability, counts), set Load Management ›
  **Reload once per interaction**.
- **Verify:** test the check twice in **one** session: create a record, then create its duplicate without logging
  out. A test across logins hides the bug.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, Constellation runtime)

### 2. A data page still fails after the rule was fixed
- **Symptom:** a thread-scoped savable page failed to load ("Required parameter pyGUID"). After the rule is fixed
  (for example the parameter made optional and a data transform source used when it is blank), Run in Dev Studio
  works, but case runs in the same portal session still fail with "Data page has errors and cannot proceed with save :
  Unable to load data page … Required parameters : pyGUID. cannot be blank".
- **Cause:** the errored page instance stays cached in the requestor. The log shows no new load attempt after the
  fix, only `DataPageSaverImpl … has errors and cannot proceed`.
- **Fix:** log out and back in (or flush the page instance) before the next runtime test.
- **Verify:** compare the data page's load WARN lines before and after the fix with `scripts/pegalog.sh "D_ItemSavable"
  200`; after re-login a new load attempt appears and the case step saves.
- Source: [PROVEN] · Applies to: Infinity '25 (Constellation runtime)

### 3. Save Data Page "saves" but the value does not change
- **Symptom:** the record's `pxUpdateDateTime` moves, but the field you set keeps its old value; or the save fails
  with "No records were found for the lookup".
- **Cause:** data page instances are keyed by the **whole parameter set**, including Boolean flags. A data transform
  that sets `D_ItemSavable[pyGUID:.ItemGUID].Status` and a Save Data Page shape that passes `pyGUID` plus
  `NewRecord=false` (an unticked checkbox still sends false) work on two different instances. The shape loads a
  fresh copy by lookup and saves it unchanged.
- **Fix:** write the data transform target with exactly the parameters the shape sends:
  `D_ItemSavable[pyGUID:.ItemGUID,NewRecord:false].Status`. Do not "fix" it by pointing the key at a shared
  reference record; that overwrites the shared record instead.
- **Verify:** read the single record right after the step with
  `getPageDataAsync('D_ItemSavable','',{pyGUID:...},{invalidateCache:true})` (see the `pega-dx-runtime-test` skill;
  `scripts/dx_dp_page.sh` reads a page data page as a given operator) and compare `pxUpdateDateTime` and the field.
  List pages can be stale. If the update time moved, the key was right and the parameters are the problem.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, Constellation runtime, DX v2)

### 4. An activity loop saves key-only records
- **Symptom:** an activity that Property-Sets `D_ItemSavable[pyGUID:.pyGUID,NewRecord:true].Field` for each row and
  then runs the Save-DataPage method in a second loop creates records with the key filled and every other field
  null. No log errors.
- **Cause:** the parameterized instance filled in the first loop does not survive until the second loop, so each
  save works on a fresh, empty instance.
- **Fix:** prefer the data transform + flow "Save data page" shape route; it saves full records. If an activity is
  needed, put Save-DataPage as a **child step** (1.1) of the For Each Property-Set step, so each row is filled and
  saved in the same iteration. Save options: `pyIsDelete`, `pyIsPatch` (simple patch) or always (simple save).
- **Verify:** read one saved record right after the run (as in entry 3) and check that every field is filled, for
  more than one row.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 5. A report-sourced data page returns 0 rows when a parameter is blank
- **Symptom:** a list data page sourced by a report definition returns 0 rows whenever an optional parameter is left
  blank.
- **Cause:** the filter has **"Use null if empty" ON**, which turns a blank parameter into `column IS NULL`.
- **Fix:** for optional filters (blank = no filter) leave "Use null if empty" OFF:
  `scripts/ds_rd.sh RULEID nullif N off`. Make the key parameter required on the data page instead. OFF raises the
  guardrail warning ParamReferenceInFilter; justify it (`scripts/ds_justify.sh`). Use ON only when "blank must match
  nothing" is the intended behaviour.
- **Verify:** `scripts/ds_rd.sh RULEID show` lists each filter's flag; run the data page with a real key and with the
  optional parameter blank (`scripts/ds_dp_run.sh`), and check the row count.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

---

## Rules
- Always run a report-sourced data page with a real key before calling the report done
  (`scripts/ds_dp_run.sh RULEID VALUE`). Source: [PROVEN].
- After fixing a data page that failed at runtime, re-login before re-testing (entry 2). Source: [PROVEN].
- Prove every save by reading the single record afterwards, not a list page. Source: [PROVEN].
- Data page instance identity = page name + every parameter value. Any reference that should hit "the same page"
  must pass the same parameter set. Source: [PROVEN].
