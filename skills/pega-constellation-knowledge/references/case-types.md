# Case types: settings, flows, child cases, notifications, PDFs

Scope: problems met while configuring case types in a Pega Infinity '25 Constellation application: where case type
settings are stored, the case's pyDefault, passing parameters from a flow into a data transform, connector data
transforms around a Save Data Page shape, parent cases that resume after child cases resolve, notification rules,
and generating a PDF from a Constellation case. Example names (MyOrg-MyApp-Work-Request, a child case type Review,
D_ReviewSavable, operators Approver / Manager / Clerk) are placeholders.

Entries:
1. The case ID prefix is not in the case type rule
2. Read-back of a same-named rule shows the wrong class
3. A case type has no pyDefault data transform
4. Run Data Transform utility in a flow maps the wrong field
5. Connector data transform runs but the change is never saved
6. Parent case reads stale data right after the last child case resolves
7. Notification shows the expression as text plus "is registered in the application."
8. The user who triggered a notification gets no bell
9. Create PDF in a Constellation case: no view input
10. Converting a template Section to a full-editor Section
11. Dates print as raw yyyymmdd in the PDF

Rules: see the end of this file.

---

### 1. The case ID prefix is not in the case type rule
- **Symptom:** after setting "Case ID prefix" (case type › Settings › General, marked "application specific"), a
  read-back of the case type rule (Rule-Obj-CaseType pyDefault) or of the pyDefault data transform shows no prefix.
- **Cause:** the prefix is stored on the **application rule**: Rule-Application › `Embed-Application-WorkMetaData`
  rows, `pyWorkPrefix` with `pyWorkTypeImplementationClassName`. The value includes the hyphen (`REQ-`).
- **Fix:** for any setting marked "application specific", read the application rule, not the case type.
- **Verify:** open the application rule and dump its XML with `scripts/ds_xml.sh` (for example open it with
  `pega.desktop.openRuleByClassAndName('MyApp!01.01.01','Rule-Application')`), then grep `pyWorkPrefix`. Create a new
  case and check its ID.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio, Dev Studio)

### 2. Read-back of a same-named rule shows the wrong class
- **Symptom:** reading pyDefault (or pyCaseTypeDefault) for a second case type returns the first case type's rule.
- **Cause:** many classes have rules with the same name. A helper that matches only the rule ID reuses whatever form
  with that name is already open.
- **Fix:** always pass the CLASS when opening or dumping same-named rules (`scripts/ds_xml.sh RULEID CLASS`); the
  helpers in `scripts/dsf-lib.sh` then require both class and ID to match.
- **Verify:** the dump's `pxObjClass` / applies-to class equals the class you asked for.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, browser automation)

### 3. A case type has no pyDefault data transform
- **Symptom:** opening pyDefault for the case class resolves to `Work-Cover-` (the platform rule), so defaults you
  expected are not set.
- **Cause:** a Constellation case type is not always created with its own pyDefault.
- **Fix:** create pyDefault in the case class with "Call superclass data transform" ticked, then add your rows.
- **Verify:** open pyDefault by class and name; it resolves to the case class. Create a case and check the defaults.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 4. Run Data Transform utility in a flow maps the wrong field
- **Symptom:** in the flow's Run Data Transform utility (each parameter is Constant or Field), the Field picker does
  not offer an embedded property such as `.CaseFields.ItemGUID`. A field with the same label on another page gets
  mapped instead (for example a page list without an index, which is empty at runtime). Writing the hidden value
  directly is replaced on Submit by the first field with that label. Typed quotes in a Constant become part of the
  value.
- **Cause:** the picker lists only fields known to App Studio; Dev-Studio-only embedded properties are missing.
- **Fix:** pass expression parameters through the **Apply data transform on the connector** (Dev Studio). Its
  parameter grid takes expressions such as `.CaseFields.ItemGUID` or `"Rejected"`.
- **Verify:** reopen the rule and read the stored value, not the visible label: `scripts/ds_flow_xml.sh FLOWID CLASS`
  or parse a View XML dump with `scripts/flow_xml_parse.py`.
- Source: [PROVEN] · Applies to: Infinity '25 (App Studio, Dev Studio)

### 5. Connector data transform runs but the change is never saved
- **Symptom:** a record's update time moves, but the field set by the connector's data transform keeps its old value.
- **Cause:** a connector's Apply data transform runs when that connector is followed. On the connector "Save Data
  Page shape → End" it runs after the save.
- **Fix:** put the data transform on the connector **into** the Save Data Page shape.
- **Verify:** in the flow XML read-back (`scripts/ds_flow_xml.sh`), check which `pyFrom → pyTo` connector holds the
  data transform (`pyModel`). Then read the single saved record (see `data-pages.md`, savable data pages).
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 6. Parent case reads stale data right after the last child case resolves
- **Symptom:** after "Wait for child cases to resolve", the parent copies outcomes from a report-based list
  (`D_ReviewsByRequest`), and the last child's outcome still shows its old value (for example Pending). Counts are
  low; a single-child approval goes down the rejection path. Tests pass when the rejecting child happens to be last.
- **Cause:** the parent resumes in the same thread and transaction as the last child. The child's Save Data Page
  write is not committed yet, so database or report reads do not see it.
- **Fix:** take the row key from the list (`.pyGUID` column) and read the value from the thread-scoped savable page
  with the same parameters the child used, for example `D_ReviewSavable[pyGUID:Param.ReviewGUID,NewRecord:false]`.
  It holds the child's in-memory change. Fallback if the threads differ: a short timer wait, so the parent resumes
  in a new transaction.
- **Verify:** run the scenario with one child and with two children, and make the **approving** child resolve last.
- Source: [PROVEN] · Applies to: Infinity '25 (Constellation runtime)

### 7. Notification shows the expression as text plus "is registered in the application."
- **Symptom:** every bell shows the literal expression text followed by "is registered in the application."
- **Cause:** the notification Message is a Field Value of field `pyNotificationMessage`. The out-of-the-box
  `@baseclass` value is "{1} is registered in the application." Message parameters accept only a property reference
  (`.pyID`, `.CaseFields.ItemName`) or a literal, never an expression; `"a" + .X` is printed as text.
- **Fix:** Save As your own Field Value into the case class (field `pyNotificationMessage`) with text using
  `{1}`, `{2}` … and Field Value Parameters rows. In the notification set Message = that value and map each parameter
  to a property. Build combined text in a property first if you need an expression.
- **Verify:** trigger the notification as one operator and read the bell as the recipient.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio, Constellation runtime)

### 8. The user who triggered a notification gets no bell
- **Symptom:** a Clerk's action triggers a notification that also targets the Clerk, but only the Manager sees it.
- **Cause:** the operator whose action triggers the notification is not notified.
- **Fix:** none needed; design for it. Test with a second operator as recipient.
- **Verify:** log in as the other recipient and open the bell.
- Source: [PROVEN] · Applies to: Infinity '25 (Constellation runtime)

### 9. Create PDF in a Constellation case: no view input
- **Symptom:** the Create PDF smart shape / automation offers no way to pick a Constellation view.
- **Cause:** it runs out-of-the-box `Work-.pxCreatePDF` with SectionName, PDFName (required), AttachmentCategory,
  PDFPageOrientation (default landscape), or an eForm / PDF template. Constellation views cannot feed it.
- **Fix:** create a Section for the PDF content (see entry 10) and pass its name.
- **Verify:** run the step on a test case; the attachment appears with the expected content.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 10. Converting a template Section to a full-editor Section
- **Symptom:** a new Section in a Constellation application opens template-based ("1 Column", "not compatible with
  Constellation UI"); the first form may hang on "Loading…".
- **Cause:** Constellation applications create Sections in template mode by default.
- **Fix:** (1) Save, close, and reopen with `openRuleByClassAndName('CLASS!NAME','Rule-HTML-Section')`.
  (2) Settings tab › tick "Revert to traditional section-based authoring". (3) Click the banner link "convert to full
  section editor" and confirm; this cannot be undone. (4) Save. Then build the content in the designer with
  auto-generated HTML (read-only dynamic layout). Fallback only: on the HTML tab untick auto-generated HTML and set
  the source; by script, set it on the `.CodeMirror` element (`CodeMirror.setValue(html)`), copy it into the
  `pySourceStream` textarea and fire a change event (`cm.save()` does not exist there). Save.
- **Verify:** the rule XML shows `pyIsUsingDesignTemplate` false (`scripts/ds_xml.sh`); generate a PDF on a test case.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

### 11. Dates print as raw yyyymmdd in the PDF
- **Symptom:** date fields in the generated PDF show `yyyymmdd`-style values such as `20250131`.
- **Cause:** the cell uses a text control for a date property.
- **Fix:** in the section designer change the cell control to "Date time". By script: the canvas is the iframe
  `sectionDisplayIFRAME` in the rule gadget; real-click the cell `.content-item`, then the visible
  `span.iconSearchSmall[title="View properties"]` (it sits outside the cell); in Cell Properties use Change › "Date
  time" › Submit › Save.
- **Verify:** generate the PDF again and check the date format.
- Source: [PROVEN] · Applies to: Infinity '25 (Dev Studio)

---

## Rules
- Prefer the section designer with auto-generated HTML for PDF sections over hand-written HTML source; it is easier
  to maintain and follows the platform standard. Keep custom HTML as a fallback. Source: [PROVEN] (mechanics).
- Past bells are re-rendered with the current Field Value text; changing the message text (for example adding `{5}`)
  changes old bells too. Source: [PROVEN].
- A notification to an operator of a different application did not appear in that application's portal bell. It is
  not proven whether it was not created or not shown; check the notification records before relying on
  cross-application bells. Source: observed, cause unproven.
- Notification recipients can come from the current page, a data page (with parameters) or a page list; switching
  the context resets the property rows. Channels (Gadget, Email, Mobile push) are checkboxes on the Channels tab.
  Source: [PROVEN].
- For any parent logic right after a child-resolution wait, never trust database or report reads of data the last
  child saved. Source: [PROVEN].
