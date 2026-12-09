"""Compare two tracker workbooks cell by cell (values, hyperlinks, column widths, data validations, conditional formats).
Usage: python3 -I tools/build-tracker/compare_xlsx.py A.xlsx B.xlsx   (used to prove a generator refactor changed nothing; was gen_tasks.py refactor)"""
import sys
from openpyxl import load_workbook
a, b = load_workbook(sys.argv[1]), load_workbook(sys.argv[2])
diffs = []
if a.sheetnames != b.sheetnames: diffs.append(f'sheets {a.sheetnames} != {b.sheetnames}')
for n in a.sheetnames:
    if n not in b.sheetnames: continue
    x, y = a[n], b[n]
    if (x.max_row, x.max_column) != (y.max_row, y.max_column): diffs.append(f'{n}: size {x.max_row}x{x.max_column} != {y.max_row}x{y.max_column}')
    for r in range(1, max(x.max_row, y.max_row) + 1):
        for c in range(1, max(x.max_column, y.max_column) + 1):
            p, q = x.cell(r, c), y.cell(r, c)
            if p.value != q.value: diffs.append(f'{n}!{p.coordinate}: {str(p.value)[:60]!r} != {str(q.value)[:60]!r}')
            if (p.hyperlink.target if p.hyperlink else None, p.hyperlink.location if p.hyperlink else None) != (q.hyperlink.target if q.hyperlink else None, q.hyperlink.location if q.hyperlink else None):
                diffs.append(f'{n}!{p.coordinate}: hyperlink differs')
    if {k: v.width for k, v in x.column_dimensions.items()} != {k: v.width for k, v in y.column_dimensions.items()}: diffs.append(f'{n}: column widths differ')
    if [(d.formula1, str(d.sqref)) for d in x.data_validations.dataValidation] != [(d.formula1, str(d.sqref)) for d in y.data_validations.dataValidation]: diffs.append(f'{n}: data validation differs')
    if sorted(str(k.sqref) for k in x.conditional_formatting) != sorted(str(k.sqref) for k in y.conditional_formatting): diffs.append(f'{n}: conditional formatting differs')
    if x.freeze_panes != y.freeze_panes: diffs.append(f'{n}: freeze panes differ')
print('IDENTICAL' if not diffs else f'{len(diffs)} differences:\n  ' + '\n  '.join(diffs[:40]))
