"""Set a task's Status (and append Evidence) in the build task workbook without regenerating it.
Usage: python3 -I tools/build-tracker/set_status.py TASK-ID "Done – verified" "evidence" [--file BUILD-TASKS.xlsx]
Default file: $PEGA_WORKDIR/BUILD-TASKS.xlsx (made by generators/gen_tasks.py)."""
import os, sys
from pathlib import Path
from openpyxl import load_workbook
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "generators"))
from gen_tasks import STATUS

args = sys.argv[1:]
path = os.path.join(os.environ.get('PEGA_WORKDIR', '.'), 'BUILD-TASKS.xlsx')
if '--file' in args:
    i = args.index('--file'); path = args[i + 1]; del args[i:i + 2]
if len(args) < 2:
    sys.exit(__doc__)
tid, status = args[0], args[1]
evidence = args[2] if len(args) > 2 else ''
if status not in STATUS:
    sys.exit(f'status must be one of: {STATUS}')
wb = load_workbook(path)
ws = wb['Tasks']
hdr = [c.value for c in ws[1]]
cs, ce = hdr.index('Status') + 1, hdr.index('Evidence') + 1
for r in range(2, ws.max_row + 1):
    if ws.cell(r, 1).value == tid:
        old = ws.cell(r, cs).value
        ws.cell(r, cs).value = status
        if evidence:
            prev = ws.cell(r, ce).value or ''
            ws.cell(r, ce).value = (prev + '\n' if prev else '') + evidence
        wb.save(path)
        print(f'{tid}: {old} → {status}')
        break
else:
    sys.exit(f'{tid} not found')
