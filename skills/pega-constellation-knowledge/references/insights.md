# Insights and Explore Data gotchas (Infinity '25 Constellation)

Scope: building insights in Explore Data, sharing them with personas, and placing them on portal landing pages. The
problems below come from per-session caches, missing relative-date filters, and visibility rules. Field preparation
(Optimize for reporting, why declare expressions do not show in insights) is in `build-playbook.md`; portal and landing
page building is in `appstudio.md` and `skills/pega-appstudio/SKILL.md`.

Entries:
- [No "current month" filter](#no-current-month-filter-is-possible)
- [A newly optimized field is missing](#a-newly-optimized-field-is-missing-from-explore-data)
- [Share picker shows "No items"](#share-with-access-group-shows-no-items)
- [Insight missing from the landing page picker](#an-insight-is-missing-from-the-landing-page-insight-picker)
- [Rules](#rules)

### No "current month" filter is possible
- **Symptom:** you need an insight limited to "this month", but the date filter offers only between / not between /
  is equal to / before / after / on or before / on or after / is null / is not null. There is no "Generate with AI".
  A calculated "Difference in months (date)" against Today returns fractions (45 days → 1.50).
- **Cause:** on an instance without GenAI in Explore Data there is no relative-date operator, and "Difference in
  months" is days / 30, not calendar months. Where GenAI is enabled, it can generate an "is current month" filter.
- **Fix:** group by the date's **Month**, add a filter "is not null" on the date, and add the date as a **promoted
  filter** so the viewer picks the range at runtime. To type into a promoted date filter, click "Clear current date"
  first, then type MMDDYYYY in one go.
- **Verify:** open the insight as a viewer, set the range to one month, and compare the count with a list of the
  same records.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio Explore Data)

### A newly optimized field is missing from Explore Data
- **Symptom:** after you optimize a property for reporting, Explore Data does not offer it.
- **Cause:** the Explore Data field list is cached per requestor session.
- **Fix:** sign out and sign in again (a new session), then reopen Explore Data.
- **Verify:** the field appears under available fields ("Actions - <field>").
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio Explore Data)

### Share with Access Group shows "No items"
- **Symptom:** insight visibility "Shared – users with access" › Specific › Access Group: typing an access group of
  another application returns "No items".
- **Cause:** the same per-session cache. The author switched application in the same session, and the picker still
  lists the first application's groups.
- **Fix:** sign in fresh in the target application, then share. Do not pick "Current access group": that is the
  author's access group, not the persona's.
- **Verify:** sign in as each persona and check which insights Explore Data lists (`scripts/insight_visibility.sh
  OP...`, read-only, uses an isolated browser session).
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio Explore Data)

### An insight is missing from the landing page insight picker
- **Symptom:** an insight saved by a business user does not appear when adding insights to a portal landing page.
- **Cause:** a non-admin user can save insights only as Private or Shared; the App Studio landing page picker lists
  Public insights.
- **Fix:** build portal insights as the developer (author) operator and save them as Public. Recipe: available field
  "Actions - <field>" › Add to Measures / Dimensions / Filters / Promoted filters; measure Actions › Distinct count;
  filter editor: field, comparator, value, Submit; Display as › Chart. Then portal › Content › Landing pages › Add ›
  Region A › Add › Insights › filter and tick › "Add N".
- **Verify:** sign in as the persona and open the landing page; the widget renders the chart.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio)

## Rules
- Never put insights on the shared home page (`pyHome`): every portal uses it. Give each portal its own landing
  page. [PROVEN]
- A landing page widget renders an insight even when the viewer cannot see that insight in Explore Data. Check both
  places when testing visibility. [PROVEN]
- After any change to reportable fields or to access groups, test in a new session; the field list and the share
  picker are cached per session. [PROVEN]
- Source for all items above: [PROVEN] · Applies to: Infinity '25 (App Studio Explore Data)
