# Approach guide: from a business brief to a Pega Constellation solution design

Scope: how to think about and approach a Pega Infinity '25 Constellation solution design when you are handed a written
business brief. It covers the architect mindset, the solutioning sequence, the six pillars of a high-fidelity
functional description, and the data, security and build rules that keep the design buildable. Pair it with
`../../pega-constellation-knowledge/references/build-playbook.md` (Constellation limits, build order,
decide-before-build checklist). Applies to: Infinity '25 (App Studio / Dev Studio / DX v2).

Source tags: **[TRN]** experienced-architect (trainer) guidance, highest weight on conflicts · **[PEGA]** Pega
documentation and Academy · **[WEB]** community and public sources (Pega Community, forums, blogs; collected by
research, not all re-checked) · **[PROVEN]** observed on a real instance.

## Contents
1. Mindset
2. Solutioning sequence
3. High-fidelity functional description: six pillars
4. Data model rules
5. Security rules
6. Build rules
7. What a high-fidelity Blueprint looks like
8. Best-practice direction
9. Source conflicts and the ruling

---

## 1. Mindset

### Rules
- **Working end to end first, then rule quality.** People judge an application as end users first, then read the
  rules. Prove the happy path from the first screen to resolution before polishing. Source: [TRN]
- **The nine factors**: performance, scalability, security, user experience, reusability, maintenance, time, cost,
  effort. Every design decision names the factor it serves. Source: [TRN]
- **Divide and conquer, with three tests for a "small unit"**: separation of concerns (one responsibility), a clear
  business objective, a meaningful and measurable outcome. Do not over-split, and do not create an application per data
  type. Source: [TRN]
- **Align with the stated requirements, not assumptions.** Do not design for imagined future needs, and do not push
  things into the enterprise layer "just in case". If something is not required, do not build it. Source: [TRN]
- **Measure twice, cut once.** Freeze the case lifecycle before importing the Blueprint, and keep the build matching
  that frozen case design. Source: [TRN]
- **Declarative over procedural, OOTB over custom, configuration over code.** Source: [TRN], [PEGA]
- **Act like an architect on operations**: take regular backups (exports) during the build, keep separate dev and test
  environments, and write a deployment guide that makes the next person's job easy. Source: [TRN]
- **Show the reasoning.** For each key decision give the recommendation plus the alternatives with pros and cons, use
  diagrams, and write so a non-technical reader can follow. Source: [WEB]
- **Leave no manual setup for the tester.** The happy path must run without hand configuration, and placeholders must
  not block users. Source: [WEB]

---

## 2. Solutioning sequence
Each step feeds the next.

| # | Step | Output | Key rules |
|---|---|---|---|
| 0 | **Read the brief several times; number every requirement** | Numbered requirements (R-01 …), tagged case / data / security / integration / SLA / UI / report / design-question | Separate **build** requirements from **design-only questions**, which get a written answer only [TRN] |
| 1 | **Personas / actors** | Application user or not, responsibilities, which work they touch | Keep only personas with real responsibilities; Blueprint tends to add extra ones [WEB] |
| 2 | Organisation and **enterprise layer** | Organisation name, enterprise application, layer cake | Always create a **thin enterprise layer**. It keeps the default `MyOrg-ENT-Work` class but **no case types**; only data reused across applications goes there [TRN] |
| 3 | Number of applications | Applications, their layers and built-on relationships | Apply the three small-unit tests. One Blueprint per production application. Build the enterprise layer by hand, or from a dummy Blueprint whose case type you skip at import [TRN] |
| 4 | Case types per application | Case, child case, subprocess or data | **Child case if** it needs separate persistence, reporting or different security (even one restricted report is enough). One case type with a type field beats near-duplicates [TRN]. Pure record maintenance is data (Records Manager), not a case [PEGA] |
| 5 | **Structural pattern per case** | Data-instance-first / case-first / data-only / limited availability and concurrency | Pick one of the four patterns per case, for example capture → persist → validate → create the case [TRN] |
| 6 | **Case lifecycle** | Stages, steps, alternate stages, optional actions | An empty Create stage is fine [TRN] |
| 7 | Data objects and **data modelling** | Classes, keys, properties, inheritance, ERD | §4 |
| 8 | Data references and data pages | Embedded / reference / query; lookup vs list data pages | **All reads and writes go through data pages; use savable data pages for writes** [TRN] |
| 9 | **Business rules and configuration data** | Decision tables, when rules, declare expressions, constraints, validation; reference and configuration tables | Declare Expressions for calculations, Declare Constraints over procedural validation. Configuration lives in data or Application Settings, never hard-coded; cutoff times go in **Application Settings** [TRN] |
| 10 | **Routing and work assignment** | Work queues, work groups, operator work queue setup, **Get Next Work** | Plan a **Get Next Work customization**: urgency (for example by create date/time), list view or sort, the operator's work queue order. Edit the get-content activity only if you must [TRN] |
| 11 | **SLAs, waits, background processing** | SLA rules, wait shapes, job schedulers, queue processors | Configure SLAs and waits on the rule form. **Document how a tester can exercise time-based rules** without waiting days [TRN] |
| 12 | **Integrations** | Interaction diagram, integration table, OAuth 2.0 profile | Use **OAuth 2.0**. Use the **DX API** between Pega applications; remote case types may not fit. Document how to generate credentials and which URLs to update [TRN]. Handle errors on every data page [PEGA] |
| 13 | **Notifications / correspondence** | Notification rules | Attach the notification or email to the case, so it can be checked without a real mail account [TRN] |
| 14 | Views / UX (Constellation) | Views per step, portals, landing pages, dashboards | Configuration over customization; no logic in the UI [PEGA] |
| 15 | Reporting | Insights / report definitions, optimized columns | Reporting needs drive the case-vs-data decision (step 4) [TRN] |
| 16 | Security | Security matrix, access groups, roles, ABAC policies | §5 |
| 17 | **Non-functional and design questions** | Performance (data page scope and refresh), concurrency and locking, audit, error handling | Answer design-only questions in the document; do not implement them [TRN] |
| 18 | **Rulesets and packaging plan** | Ruleset per application, a **separate delegated ruleset (unlocked)**, all others **locked** | No ruleset per case type needed. Unlocked rulesets are a serious security issue [TRN] |

---

## 3. High-fidelity functional description: six pillars [TRN]
1. Business problem and scope
2. Business outcome
3. Business process / functionality
4. Data elements and integration
5. Business rules and constraints
6. Personas and their responsibilities

A clear description means fewer Blueprint refinement cycles. Plan time for refinement: delete what Blueprint
over-generates and add what it misses. Source: [TRN]. For the Blueprint mechanics, see the `pega-blueprint` skill.

---

## 4. Data model rules
- Decide each data object's **scope first, then its layer**. Reused across the organisation → enterprise layer. Used by
  one application (for example Asset in MyApp) → stays in that application. Source: [TRN]
- **Singular names** with no extra words: `MyOrg-Data-Asset`, not `Assets` or `AssetDetails`. Source: [TRN]
- **Do not use the work pool class as a reusable container.** Avoid single-value properties on the work class; use
  pages and page lists. Put unrelated case fields in a data class that mirrors the case (for example
  `MyOrg-MyApp-Data-RequestCaseFields`), referenced as a page. Source: [TRN]
- **Keys**: pyGUID plus a business unique key (for example CustomerID) plus foreign keys for relationships. Source: [TRN]
- Look for an OOTB parent data type before creating a new one. Source: [TRN]
- Field-type choice (embedded / reference / query) and the rework traps: see `build-playbook.md` §2.2 and §9.

---

## 5. Security rules
- **RBAC first, ABAC only where needed, privileges as a last resort** (they do not scale). Source: [TRN]
- Use **dependent roles**: each application role depends on an OOTB role (for example `MyApp:Manager` →
  `PegaRULES:Manager`), and you define only the access-of-role-to-object overrides. Source: [WEB]
- ABAC is for attribute-scoped visibility ("a unit sees only its own requests" → ABAC on Unit), for search
  (Discover), and for **masking** (for example showing only the last 4 digits of a card). Document the policy and its
  condition. Source: [TRN], [PEGA]
- ABAC policies apply to Work-, Data- and Assign- classes; several policies are ANDed, several roles are ORed.
  Source: [WEB]
- Enforce access for data types as well as case types. It is simpler on case types, which is one more input to the
  case-vs-data decision. Source: [TRN]

---

## 6. Build rules
- Constellation only; do not blend Traditional UI. Source: [TRN]
- Guardrail compliance: Pega recommends **≥ 90**, and **≥ 97 before production**; 80–89 needs review, below 80 needs
  immediate action. Source: [WEB]
- Every data page and integration handles its errors (`pyErrorPage`, `.pyStatus`, `.pyStatusMessage`). Source: [PEGA]
- Background processing: queue processors for on-demand work, job schedulers for recurring work, **never legacy
  agents**. Reuse the standard queue processor where it fits. Source: [WEB]
- Use **Branch Development Preferences** so App Studio rules land in the right ruleset. Source: [WEB]

---

## 7. What a high-fidelity Blueprint looks like [WEB]
- Every case type has a logical start stage and **at least one resolution stage**, plus **alternate stages and SLAs**.
- Business and decision logic go **in the Description fields**.
- Remove irrelevant fields and **set primary fields**.
- Every data object has a **system of record**, marked internal or external, with **separate data classes per
  service**. Each integration states its purpose, whether it is new or existing, and its HTTP method.
- Personas reflect real responsibilities and access, with their channels, portals and landing pages. Note any reuse of
  existing assets.
- Importing a Blueprint creates a **branch**: review and refine it, then merge. Import one case type at a time if
  needed, and decide for each fix whether it belongs in Blueprint or in the studio.

---

## 8. Best-practice direction
- **Layer cake:** the enterprise layer is very lightweight (styling, security, authentication). Modules are complete
  blocks for one business entity, integration or utility. **Do not create a framework layer "just in case"**, and do
  not put every data class in the enterprise layer. Source: [WEB]
- **Child case vs subprocess (Pega's fuller list):** use a child case for a distinct lifecycle and outcome, a different
  role, critical reporting, **concurrent users (locking)**, parallel work, a different time frame, or reuse across case
  types. This complements the persistence / reporting / security test. Source: [WEB], [TRN]
- **Data in Constellation:** decide in the order business outcome → data model option → UI control. Data Reference to
  select existing records (search-and-select); Embedded for case-specific entries; Query for read-only lists; Case and
  User references. Source: [WEB]
- Data pages decouple logic from the systems of record. Use savable data pages for writes and avoid Obj-* methods.
  Source: [WEB], [TRN]
- **Reporting:** Insights are the primary reporting experience in Constellation; report definitions source the data
  pages behind the scenes; BIX handles extraction. Source: [WEB]
- Topics worth being fluent in for '25 designs: the data-instance-first pattern, creating an Insight, BIX extraction,
  reusing the standard queue processor, work assignment, landing pages, handling flow changes for cases in flight,
  multiple built-on stacks, enterprise class-structure pitfalls, enterprise data access with data pages, traditional
  reports vs Insights, and Center-out principles. Source: [WEB]
- Use the most OOTB you can, with correct class and ruleset placement, Pega naming and a description on every rule.
  Avoid over-complication; do not reinvent the wheel. Source: [WEB]

---

## 9. Source conflicts and the ruling
Rule: architect guidance ([TRN]) wins over public sources; state the conflict when you apply it.

| Topic | Public sources | Architect guidance | Use |
|---|---|---|---|
| Privileges | "Privileges for fine-grained control" [WEB] | Least priority; they do not scale [TRN] | RBAC → ABAC → privileges only when nothing else works (REST-sourced data pages are the exception, see `build-playbook.md` §8) |
| Enterprise layer | Lightweight; no speculative layers [WEB] | Always create it, and keep it thin [TRN] | Create it; keep it thin |
| Data class layer | Central data classes in the enterprise layer [PEGA] | Scope decides the layer [TRN] | [TRN] |
| Pega-to-Pega integration | Remote case types [PEGA] | DX API with OAuth 2.0 [TRN] | [TRN] |
