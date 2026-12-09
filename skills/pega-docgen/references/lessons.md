# Docgen: known traps

Scope: traps met while producing a Word solution document with python-docx, first from a generator and later as a
document the human edited by hand. The editing method itself (dump first, back up, clone existing paragraphs, refuse
to apply an edit twice) is in `SKILL.md` › Method; this file adds when to switch to it.

Entries:
1. Regenerating the document would wipe the human's edits

## Entries

### 1. Regenerating the document would wipe the human's edits
- **Symptom:** the document was first built by a generator from content modules. The human then rewrote parts of it in Word. A new generator run would overwrite their wording, layout and fixes.
- **Cause:** the generator treats its content modules as the source of truth. Once the human edits the Word file, the Word file is the master and the content modules are stale.
- **Fix:** from the moment the human edits the file, stop regenerating and edit their master in place with python-docx:
  1. Back up the master (a timestamped copy next to it) before every edit run.
  2. Dump it with `tools/soldoc/docx_dump.py MASTER.docx > before.txt` to see the paragraph styles and table rows.
  3. Add content by cloning a neighbouring label or text paragraph (or table row) and changing its text, so the human's styles, numbering and spacing carry over. Do not create new styles.
  4. Make the edit script refuse to run twice (check that the new text is not already there).
  5. Record in the project's handoff which file is the master, so no later session runs the generator over it.
- **Verify:** dump again and `diff before.txt after.txt`: only the planned lines change. For layout, convert to PDF (`soffice --headless --convert-to pdf MASTER.docx`) and look at the changed pages.
- Source: [PROVEN] · Applies to: python-docx, any Word deliverable
