# Constellation build playbook: design so the build needs little rework

Scope: how to design a Pega Infinity '25 Constellation application so that the build follows the design without
rework. It covers architect rules for data and views [TRN], Pega's guidance on the data model, field types, data
objects, views and UX [PEGA], the build sequence, case type design, class and ruleset structure, what is expensive to
change, App Studio vs Dev Studio, integrations / security / declaratives, the Constellation limits that cause rework,
a generic design-first sequence and a decide-before-build checklist. Applies to: Infinity '25 (App Studio / Dev Studio
/ DX v2).

Source tags: **[TRN]** experienced-architect (trainer) guidance, highest weight on conflicts · **[PEGA]** Pega
documentation and Academy material (page titles are given where known; the claims were collected by research and not
all were re-checked) · **[WEB]** community sources (Pega Forums, blogs) · **[PROVEN]** observed on a real instance.
Precedence on conflicts: see `method.md` and section 10.

## Contents
1. Architect rules for data and Constellation [TRN]
2. Data model and views [PEGA]
3. UX [PEGA]
4. Build sequence and case type design [PEGA]
5. Class and ruleset structure [PEGA]
6. What is expensive to change [PEGA]
7. App Studio vs Dev Studio [PEGA]
8. Integrations, security and declaratives [PEGA]
9. What Constellation does not support (rework traps) [PEGA]
10. Source conflicts and the ruling
11. Design-first sequence (paper, then build order)
12. Decide-before-build checklist

---

## 1. Architect rules for data and Constellation [TRN]

### Rules
- **Build views in the data class**, then reuse them in the work classes. Source: [TRN]
- **No single-value properties on the work class.** Create the data object first, then its properties; the case holds
  pages and page lists of it. Source: [TRN]
- Unrelated case fields go in a **case-fields data class** that mirrors the case (for example
  `MyOrg-MyApp-Data-RequestCaseFields`), held as one page on the case. Source: [TRN]
- **Never use the work pool class as a reusable parent.** Data-related rules (even an SLA tied to data) go in the data
  class; integration rules go in an integration class that the work classes reuse. A dependency on the work pool class
  makes any later refactoring touch everything. Source: [TRN]
- **Scope decides layer.** Data used across the organisation goes in the enterprise (ENT) layer; data used by one
  application stays in that application (for example Customer in ENT, Asset in MyApp). Do not create an application per
  data object. Source: [TRN]
- **Look for an OOTB Pega data type first** and use it as the direct parent instead of creating a duplicate. Source: [TRN]
- Singular data type names with no extra words: `MyOrg-Data-Asset`, not `Assets` or `AssetDetails`. Source: [TRN]
- Keys: pyGUID **plus** a business unique key, **plus** foreign keys for relationships (an order keeps the CustomerID
  as a foreign key). Source: [TRN]
- **All reads and writes go through data pages; use savable data pages for writes.** Source: [TRN]
- Declarative first: Declare Expressions for calculations, **Declare Constraints** for small constraints, validate
  rules only for complex validation. Source: [TRN]
- Build Constellation only; do not blend Traditional UI. Source: [TRN]
- **Blueprint refinement: case types only.** Do not spend refinement time perfecting data objects, personas or security
  in Blueprint; do them in the build. Source: [TRN]
- **Customize the Blueprint import**: skip what you do not need (case types or data types) and follow a multiple
  built-on approach. Source: [TRN]
- A **child case** is its own work class and table. Choose it for separate persistence, reporting or security;
  security is simpler on case types than on data types. Source: [TRN]
- **Delegated rules** in Constellation are mostly configuration sets and data objects maintained through landing pages,
  in a separate ruleset that stays unlocked. Source: [TRN]
- If a Blueprint import fails part-way, a re-import can fail with "case type is not unique". Ask for an instance reset
  rather than fight it, and rehearse imports on a throwaway instance first. Source: [TRN]
- Freeze the **case design** before the build. The data-model documentation can be finished after the build, when the
  data types are known. Source: [TRN]

---

## 2. Data model and views [PEGA]

### 2.1 Order of work: data model first
- "If you model the data well, your UI will largely build itself." Configure the data model before the views, and build
  views from the lowest embedded level upwards. Source: [PEGA] (Academy, Constellation data modeling)
- "Constellation encourages building a comprehensive Data Model from the start." The data model must reflect how a field
  is used from the start; changing it after the views exist means updating the views. Source: [PEGA]
- Decision chain: **business outcome → data model option → UI control**. Source: [WEB] (Pega Forums "Constellation 101")
- Anti-pattern: abandoning the Blueprint after import and rebuilding from scratch. Source: [PEGA] (Blueprint Delivered)

### 2.2 Choosing field types
| Need | Field type | Stored | Notes |
|---|---|---|---|
| Data the user enters that belongs **only to this case** | **Embedded data** (single / list) | In the case | A list shows as a table (simple data) or field group (complex). Avoid lists that grow without limit. |
| **Select** from master or standard records (Pega or external system of record) | **Data reference** (single / list / many-to-many) | **Key only**, looked up at runtime | Needs a **keyed concrete class**; a keyless class silently becomes a Query. Only reference fields get search-and-select. |
| Read-only context | **Query** | Not stored | Through a parameterized data page |
| Link to another case | **Case reference** | Case key | |
| Pick an operator | **User reference** | Operator ID | |
| Fixed options | **Picklist** | Value | Cascading lists use a data page parameter |

Source: [PEGA] (Academy '25 data modeling topics)
- An embedded page that contains a data reference is supported, and better than flattening. Source: [WEB]
- Do not embed referential data in the case BLOB. Copy only **computed** values (for example a price), with an as-of
  date. Source: [PEGA]
- Scalars: **Currency** for money, **Text** for numeric IDs; Email and URL types give pattern validation for free.
  **Check the type Pega guessed from the field name.** Source: [PEGA]

### 2.3 Data objects
- Use **concrete, keyed classes**; abstract data classes lose search-and-select. With no key, pyGUID is the key; add a
  **business key** for lookups and relationships. **Never reference instances by pzInsKey.** Source: [PEGA], matches [TRN]
- Decide **local vs external system of record early**. Local records get a pyGUID stored on the case; external data
  comes through data pages at runtime. Source: [PEGA]
- Each object gets generated data pages: `D_Item` (lookup), `D_ItemList` and a savable page. Save plans have
  when-gated options. Trigger them with the **Save Data Page automation step**, flow action post-processing or
  Save-DataPage. Source: [PEGA], matches [TRN]
- **Primary fields** (Data Model → Primary Fields) drive the Create, Edit and Details views and Insight drill-downs. Set
  them deliberately. Source: [PEGA]
- **Records Manager** (landing page in '25) does data-only CRUD without a case and **replaces classic data delegation**.
  Change its default sort from GUID. Use it for delegated maintenance of reference and configuration data. Source: [WEB],
  matches [TRN]
- Naming: cases are **action + noun**. No "Details" suffix and no class name repeated in property names. Source: [PEGA]
- Blueprint import: for each data object choose **Build / Inherit / Reuse / Do not build**. "Reuse" of a Common Data
  Model entity generates the class, data pages, data transforms, views and table. Source: [PEGA]

### 2.4 Views
- Types: **Full page** (one per case or data object), **Partial** (Details, Preview, Confirmation, custom), **List**
  (table, timeline, gallery), **Form** (one per user step). Source: [PEGA]
- **Embed views rather than fields**; views are reusable across case types. Source: [PEGA], matches [TRN] (views in the
  data class)
- **Field groups are unique to their view and not reusable.** When the same group appears twice, use an embedded view
  of the data class. Source: [PEGA]
- **Name each step before clicking Configure View**, or the view gets an auto-generated name. Source: [WEB]
- A form view made from the UX tab cannot be linked to a step directly; embed it in the step's top-level form.
  Source: [PEGA]
- Case page: Full Page View → **Summary**, **Tabs**, **Options** (promoted actions). Confirmation is a partial view.
  Keep the summary to a few data points. Source: [PEGA]
- Conditions (required, disabled, visibility, edit mode) are set **per field in the view**, with the condition builder
  or **when rules**. Keep the logic in when rules, not hard-coded in the view. Source: [PEGA]
- Validation:
  - Edit validates on properties run client-side on blur. The '25 **"Use Validate"** option runs them server-side;
    they do not run in search-and-select. Source: [PEGA] (Support KB)
  - **Validate rules run at submit.** Validate at submit, not in refresh logic. Source: [PEGA], [WEB]
  - Declare Constraints for small constraints still applies; no official Constellation page on constraints was found.
    Source: [TRN]
- Forms: **at most 2 columns, under 10 fields per form, no more than 7 steps in a multi-step form**, with helper text.
  Source: [PEGA]

---

## 3. UX [PEGA]
- **Configuration over customization**: model logic, data and flow, and let Constellation render the UI. **Use DX
  components only when OOTB truly cannot do it**; '26 adds a guardrail warning for them. Source: [PEGA]
- **Center-out**: the case is the microjourney (stages and steps to the outcome); no logic in channels. Source: [PEGA]
- **Portals per persona**: one portal with persona and privilege visibility, or separate portals. OOTB landing pages:
  Dashboard, Home, Explore Data, My Work, Self-service. Widgets: Pulse, **To do** (worklist, a team member's worklist
  or a **work queue**), announcements. Source: [PEGA]
- **Insights** embedded in landing pages, dashboards and cases are the reporting experience. Complex fields must be
  **Optimize for reporting** before Insights can use them. Source: [PEGA], [WEB]
- Think in outcomes, not components ("not 'I want an accordion'"); let the design system lay out the UI. **Create view
  = critical fields only. Summary = primary fields. Details tabs = read-only review.** Edit through actions. Use the
  two-column default form and keep **Submit** as the primary button. Source: [PEGA] (Best practices for Constellation UI)

---

## 4. Build sequence and case type design [PEGA]

### 4.1 Data model before views
- "Constellation is an App Studio-first environment. If a feature is not exposed in App Studio, the feature is likely
  unsupported." Source: [PEGA]

### 4.2 Pega's authoring order (Blueprint Delivered)
**Foundation → Security & Data Integration → Case & Usability Configuration → Automation & Integration.** Source: [PEGA]
1. **Foundation**: import → validate against the Blueprint preview → **data model review** (find gaps between data
   objects and case-level fields; point views at the correct embedded properties) → case type walkthrough → merge.
   **Do not do feature development in the import branch.** If the result is far off, delete the branch, rulesets and
   data, fix the Blueprint and re-import.
2. **Security & Data Integration**: personas → access groups → roles; roles on work queues; privileges on flow actions;
   **remove `PegaRULES:SysAdm4` from users**. Connect systems of record, add OAuth 2.0 profiles and error handling, and
   keep endpoints in Application Settings. Start with read integrations.
3. **Case & Usability**: routing, Get Next Work, SLAs, view refinement, portals, branding.
4. **Automation & Integration**: validation, decisions, **declaratives**, **savable data page writes**, services,
   background jobs, **Insights**, localization.
- CI/CD pipelines and Baseline/Dev/Test applications belong to a delivery programme; a small project can use one dev
  and one test environment. Source: [TRN]

### 4.3 Case type design
- **Case ID prefix**: set it in the case type Settings › General straight after import, before the first test case,
  including the hyphen. It is stored on the application rule. Source: [PROVEN]
- **Stages:** **4–7 primary stages named with nouns** ("Review", not "Confirm request"). Use **alternate stages** for
  exceptions and negative outcomes, re-entering the primary path where possible. Have **at least one resolution
  stage**, each with its own status (Resolved-Rejected and so on). Source: [PEGA]
- **Step types:** Collect information, Approve/Reject, Process (reusable steps), User action, Automation (Send email,
  **Create case**, Save data page, ...), multi-step form. Source: [PEGA]
- **Create view:** collect only the critical fields and do not overload the Create stage; then go to the full page. An
  empty Create stage is acceptable. Source: [PEGA], [TRN]
- **Child case** = independent work, reusable elsewhere; the parent resolves only after all children resolve.
  **Spin-off** = a case reference on its own timeline (Dev Studio only; Case Reference on one side, Query on the other).
  **Process** = reusable steps inside the same case. **Data** = "things"; work classes = "the work done with them".
  Source: [PEGA]. The persistence / reporting / security test decides child vs process. Source: [TRN]
- **Wait for child cases:** if no children exist yet, the wait is skipped unless you select "evaluate wait conditions
  even if no child cases were created". Source: [PEGA]
- **Optional actions** (case-wide or stage): in Constellation, launching one **saves and commits** any unsaved changes.
  Source: [PEGA]
- **Routing:** current user, specific user, work queue, custom, or business logic (skills, availability, workload).
  **Get Next Work** in Constellation is enabled in the **case type settings** (adds a banner link) or by a landing page
  button. It takes the worklist first, then work queues, by **urgency** and skills. Source: [PEGA]. Expect a Get Next
  Work customization (urgency, sort, work queue order) in most applications. Source: [TRN]
- **SLAs:** App Studio sets goal and deadline per stage, process and step, with urgency increments, but **not on the
  Create stage**. **Passed deadline and escalations go in the Dev Studio SLA rule.** Source: [PEGA]
- Import creates work queues for routed personas. **Create an access role and assign it to each work queue.**
  Source: [PEGA]

---

## 5. Class and ruleset structure [PEGA]
- Naming: `MyOrg-Div-MyApp-Work-Request`. Work- is a **class group** (one table for the case and its children). Place
  classes by their **real scope**. Source: [PEGA]
- Pitfalls: a monolithic organisation layer (`MyOrg-Data-Common` as a dumping ground), **premature frameworks** (wait
  for the rule of three), process-first design, treating classes as folders. Source: [PEGA], matches [TRN]
- **Import**: everything except access roles goes into a **branch**, and the base rulesets are locked. The import
  wizard's class-layer step lets you check class layers and case/data classes before anything is created: **the
  cheapest moment to fix naming and inheritance.** Plan the application name, built-on choice and future-proof names
  (Product, not Laptop) up front. Source: [PEGA]
- **Built-on rulesets must be locked, or App Studio saves fail**, because branch development preferences are on by
  default. Source: [PEGA]
- Delegated rules go in a **separate unlocked ruleset**. In Constellation, **prefer Configuration Sets and Records
  Manager over classic delegation.** Source: [PEGA], matches [TRN]
- Import creates only the application and organisation rulesets. Adding a Data or Int ruleset and `MyOrg-MyApp-Int-*`
  classes for real integrations is common. A ruleset per case type is not needed. Source: [WEB], [TRN]

---

## 6. What is expensive to change [PEGA]
- "Getting these decisions right at import is much less expensive than correcting them after the application is in
  production." Source: [PEGA]
- **Renaming a case type changes only its label; the class name stays.** The Rename Class wizard is meant for
  applications with fewer than 1,000 work items, cannot switch abstract ↔ concrete, and needs re-delegation afterwards.
  Source: [PEGA]
- **Changing a data source from local to external is cheap by design**, because data pages decouple it (Integration
  Designer). Another reason all access goes through data pages. Source: [PEGA], matches [TRN]
- Update built-on applications **first**, or data objects get duplicated. Source: [PEGA]
- **Properties created in Dev Studio are not optimized for reporting**; optimize them explicitly. Source: [PEGA]

---

## 7. App Studio vs Dev Studio [PEGA]
| App Studio (must or prefer) | Dev Studio |
|---|---|
| **Views (authoring must happen in App Studio)**, data model, personas, case lifecycle, channels and portals, localization, branding, simple SLAs, save plans to start | Activities, data transforms (incl. JSON), flow action pre/post-processing, spin-off cases, advanced SLA (passed deadline), routing customization, Get Next Work customization, access roles and ABAC, queue processors and job schedulers *(inferred)*, connectors beyond simple REST, data simulation, work pool in access groups |

- Dev Studio records need **"Mark as relevant"** before App Studio can use them. Source: [PEGA]
- One developer per view at a time; "Save and run" can overwrite other work. Source: [PEGA]
- An App Studio step save regenerates the flow and can blank custom routing set in Dev Studio; re-read the routing after
  such a save. Source: [PROVEN]

---

## 8. Integrations, security and declaratives [PEGA]
- Connect a data object to its system of record in App Studio (Data → Data Pages → Connect to system of record). Pega
  as system of record gives three data pages plus a save plan; external sources use REST / OpenAPI or OData. Import may
  create **simulated** data pages: update endpoints and authentication before use. Source: [PEGA]
- Error handling: check `pyErrorPage`, `.pyStatus` and `.pyStatusMessage` on data pages. Source: [PEGA]
- **REST-sourced data pages need privileges**, because RBAC/ABAC are not fully applied there. This is a legitimate use
  of privileges and does not conflict with "privileges last". Source: [PEGA], [TRN]
- Pega-to-Pega: remote case types exist (both applications Constellation), but prefer the **DX API with OAuth 2.0**;
  remote case types may not fit. Source: [PEGA] vs [TRN], ruling [TRN]
- ABAC is supported in Constellation because it runs server-side; DX API PII masking is available since 24.2. Data-
  ABAC policies are not enforced in search. Source: [PEGA]
- Declaratives: "Use declarative rules where possible … persist updates using savable data pages." Declare expressions
  do not hurt Constellation performance. Source: [PEGA]

---

## 9. What Constellation does not support (rework traps) [PEGA]
★ = expensive to change once views and data exist: decide it during design.

| Trap | What to do instead | Source |
|---|---|---|
| **No sections or harnesses.** Views replace sections; the presentation layer is prescribed React. | Do not plan any UI that needs a section | [PEGA] |
| **Stateless; no temporary pages.** The clipboard is released after each DX call. | Use data pages for anything shared across steps | [PEGA] |
| **No action sets or refresh-on-change.** These become *form refresh settings* on the flow action: one data transform per event, **scalar fields only** (`.Address.ZipCode` is not supported), current form only. | Declare expressions for calculations. Do not design UIs that depend on field-by-field refresh. | [WEB] |
| **No buttons in views** | Use local or promoted actions, optional actions, or steps | [WEB] |
| **Read-only values are not submitted** (up to '25) | ★ Derive values server-side (declare expression or flow action post-processing) | [PEGA] |
| **Declare expressions do not populate in Insights**; pxPages joins are not supported in list views | ★ Report on stored or optimized properties; plan which ones to *Optimize for reporting* | [WEB] |
| **Search-and-select and Insight linking need "Allow querying any column"** | Set it on the data pages and report definitions behind them | [WEB] |
| **Nested data in data objects needs the DSS `EnableNestedDataSupportForCustomerDatatypes` set before the object is created** (not retroactive; Postgres only) | ★ Decide before creating any data object | [WEB] |
| **Abstract data class** → no search-and-select | ★ Use concrete classes | [WEB] |
| **Keyless class behind a data reference** → it becomes a Query | ★ Define keys before creating reference fields | [WEB] |
| **Embedded ↔ reference change** changes the storage (BLOB vs key) | ★ Decide each field's type in the data model before building views | inference |
| **Layer placement of a data class** (ENT vs app) | ★ Decide with the scope rule; moving it later means re-parenting | inference, [TRN] |
| **Field groups are not reusable** | Build an embedded view in the data class | [PEGA] |
| **Step not named before Configure View** → auto-named view | Name the steps first, from the agreed case design | [WEB] |
| **Blending Traditional UI** is possible but narrows the feature set | Do not do it | [PEGA], [TRN] |

From the Pega '25 pages *Common issues in Constellation*, *Recommended workarounds* and *Best practices for
Constellation UI* (docs.pega.com):

| Trap | What to do instead | Source |
|---|---|---|
| **Constellation can only query data pages that have API status, sit in the top-level application ruleset, or come from a built-on case or data type included in the application** | ★ Give enterprise-layer data pages **API status**, or include their data type in the application | [PEGA] |
| **Disabling an editable field with a when rule causes a server error on submit** | Use a **custom condition** (condition builder) for *disable* | [PEGA] |
| A blank portal after an update | Application Definition → **Generate routing table** | [PEGA] |
| **Views cannot populate PDFs** (PDF / Document smart shape) | ★ If a PDF or document is needed, a non-templated Section or HTML rule is the supported route | [PEGA] |
| Editing the user profile is not available in the DX API | Do not design for it | [PEGA] |
| A new flow action cannot reference a view directly | Align views and flow actions by **naming** | [PEGA] |
| Do not overload the Create view; avoid read-only data in forms | Create = critical fields; summary = primary fields; Details tabs = read-only | [PEGA] |

---

## 10. Source conflicts and the ruling
Rule: architect guidance ([TRN]) wins over public Pega guidance when they conflict; state the conflict when you apply it.

| Topic | Public Pega | Architect guidance | Ruling |
|---|---|---|---|
| Data class layer | "Define central data classes in the enterprise layer; app-only data classes are rare" [PEGA] | Scope decides; keep ENT thin; app-only data stays in the app [TRN] | [TRN] |
| Pega-to-Pega integration | Remote case types [PEGA] | DX API with OAuth 2.0; remote case types may not fit [TRN] | [TRN] |
| Constraints | No Constellation guidance found | Declare Constraints for small constraints [TRN] | [TRN] |
| Blueprint refinement scope | Edit data and personas before import [PEGA] | Case types only; data and personas in the build [TRN] | [TRN] for refinement effort. Still choose Build / Reuse / Do not build per data object at import (cheap). |
| CI/CD, workspaces | In the Foundation stage [PEGA] | Not needed for a small project; one dev and one test environment [TRN] | Size to the project |

---

## 11. Design-first sequence

**Data model first or case types first?** Do the **case types and lifecycle first**: they are the contract with the
business and they tell you what data each step needs (drive case design by the case's data needs). Then do the
**complete data model on paper before building anything**, because changing the data model after views exist forces
view rework [PEGA]. **Views come last**, built bottom-up from the data classes [TRN], [PEGA].

### 11.1 Design on paper (before the import)
| # | Decide | Output | Key rules |
|---|---|---|---|
| 1 | Requirements, personas, applications and layers | Numbered requirements; architecture decisions | Small-unit tests; a thin enterprise layer [TRN] |
| 2 | **Case types and lifecycle**: 4–7 noun stages, alternate and resolution stages, **named steps** and step types, child / spin-off / process choices | Refined Blueprint (**case types only**), then **freeze the case design** | §4.3; the build must match the frozen design [TRN] |
| 3 | **Data objects**: scope → layer, **concrete + keyed** (business key + foreign keys), **local vs external system of record**, OOTB parent, singular names | Data model table (draft) | §1, §2.3 ★ |
| 4 | **Case field map**: for each step's field, its class, field type (embedded / reference / query / case ref / user ref / picklist / scalar), single or list. **No scalars on the work class** (use the case-fields class) | Field map: step × field × class × type | §2.2 ★ An embedded ↔ reference change later is expensive |
| 5 | **Primary fields, reporting fields** (Optimize for reporting), Insights needed | Per case type and data object | §9 ★ Declare expressions do not show in Insights |
| 6 | **ERD** of the data and case types actually used, with cardinality | Diagram for the design document | |
| 7 | **View plan**: which data-class views get embedded in which step; Create view (critical fields only); summary; Details tabs; landing pages per persona | View list | §2.4, §9 |
| 8 | **Logic plan**: declare expressions, declare constraints / validate rules, decision tables, when rules (condition builder for *disable*), Application Settings for cutoffs and endpoints | Rule list | §1 |
| 9 | **Routing**: work queues and their access roles, **Get Next Work customization** (urgency, sort, work queue order), SLAs (App Studio goal/deadline; Dev Studio for passed deadline), waits | Routing table | §4.3 |
| 10 | **Integrations** (DX API, OAuth 2.0, error handling) and **security matrix** (application roles → OOTB dependency, ABAC policies) | Design document sections | §8 |

### 11.2 Build order (after the case design is frozen)
1. **Rehearse the Blueprint import on a throwaway instance.** [TRN]
2. **Before creating any data object**, decide the nested-data DSS ★. Create the **enterprise application** (by hand, or
   from a dummy Blueprint with its case type skipped). [TRN], [WEB]
3. **Import with Customize**:
   - per data object, choose Build / Inherit / **Reuse** / Do not build;
   - at the class-layer step, check layers, names and inheritance;
   - lock the built-on rulesets;
   - validate, then merge. **No feature work in the import branch.** [PEGA]
4. **Structure**: Data and Int classes and rulesets as needed, the **delegated ruleset (unlocked)**, and the case ID
   prefixes. Give enterprise-layer data pages **API status** ★.
5. **Data model**: classes in the right layer, keys, OOTB parents and the case-fields class; field types per the field
   map; primary fields and Optimize for reporting; savable data pages and save plans. **Spike-test one save plan end
   to end before replicating it** (see `method.md`).
6. **Views**, bottom-up: data-class views first, then the step forms that embed them, then the full page (summary,
   tabs, options). Name the steps first.
7. **Case behaviour**: routing, work queue roles, **Get Next Work**, SLAs, waits, child cases, optional actions,
   notifications (attached to the case).
8. **Logic**: declaratives, constraints and validation, decision tables, Application Settings.
9. **Integrations**: connectors, OAuth 2.0 profile, error handling, replacing simulated sources.
10. **Security**: personas → access groups → **application roles dependent on OOTB roles** → ABAC. Remove SysAdm4 from
    users.
11. **Portals and landing pages**, **Insights**, **Records Manager / configuration sets** for delegated data, queue
    processors and job schedulers.
12. **Finish**: **lock every ruleset except the delegated one** [TRN]; export the product and import it into the test
    environment; test as an end user; check the guardrail compliance score (Pega recommends ≥ 90, ≥ 97 before
    production [WEB]); check the logs.

---

## 12. Decide-before-build checklist (★ expensive to change later)
- [ ] Application names, built-on stack, class names (future-proof: Product, not Laptop)
- [ ] Layer for every data class (scope rule)
- [ ] Concrete, keyed data classes; business keys and foreign keys
- [ ] Local vs external system of record per data object
- [ ] Field type for every field (embedded / reference / query), single vs list
- [ ] Nested-data DSS (before creating data objects)
- [ ] Case lifecycle and step names (frozen case design)
- [ ] Case ID prefixes (before the first test case)
- [ ] Primary fields and reporting fields
- [ ] Which enterprise-layer data pages Constellation needs (API status)
- [ ] Any PDF / document output (needs a Section or HTML rule)
