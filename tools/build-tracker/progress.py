"""Build progress from the tracker workbook: % by task count and % by estimated effort, per area.
Weights: Done – verified 1.0 · Done – not runtime-tested 0.9 · In progress 0.5 · others 0; 'Not needed' excluded.
Usage: python3 -I tools/build-tracker/progress.py [--file BUILD-TASKS.xlsx]   (default $PEGA_WORKDIR/BUILD-TASKS.xlsx)"""
import os, sys
from collections import defaultdict, Counter
from openpyxl import load_workbook
HERE = os.path.dirname(os.path.abspath(__file__))
path = os.path.join(os.environ.get('PEGA_WORKDIR', '.'), 'BUILD-TASKS.xlsx')
if '--file' in sys.argv: path = sys.argv[sys.argv.index('--file') + 1]
W = {'Done – verified': 1.0, 'Done – not runtime-tested': 0.9, 'In progress': 0.5}
ws = load_workbook(path, data_only=True)['Tasks']
h = [c.value for c in ws[1]]; iS, iA, iE = h.index('Status'), h.index('Area'), h.index('Est. h')
rows = [r for r in ws.iter_rows(min_row=2, values_only=True) if r[0]]
tot = Counter(r[iS] for r in rows)
area = defaultdict(lambda: [0, 0, 0.0, 0.0])
for r in rows:
    if r[iS] == 'Not needed': continue
    e = float(r[iE] or 0); a = area[r[iA]]
    a[0] += 1; a[1] += str(r[iS]).startswith('Done'); a[2] += e; a[3] += e * W.get(r[iS], 0)
n = sum(v[0] for v in area.values()); d = sum(v[1] for v in area.values())
E = sum(v[2] for v in area.values()); D = sum(v[3] for v in area.values())
print('Status:', dict(tot))
print(f'OVERALL  done {d}/{n} tasks = {100*d/n:.0f}%  ·  effort earned {D:.1f}/{E:.1f} h = {100*D/E:.0f}%')
for k, v in sorted(area.items(), key=lambda kv: -kv[1][3] / (kv[1][2] or 1)):
    print(f'  {k:4} {v[1]:3}/{v[0]:<3} tasks  {100*v[3]/v[2] if v[2] else 0:4.0f}% effort')
