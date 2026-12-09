#!/usr/bin/env python3
"""After deleting case fields, compare the shown case with its saved baseline (read-only).

Baselines in $PEGA_WORKDIR/blueprints/case-model-review/: <BP>-<Case>.before-delete.json (bp_review_case.py) and
<BP>-<Case>.lifecycle-before-delete.json (bp-lc-procs.js).
    python3 -I tools/blueprint/bp_after_delete_check.py <BPSG-id>
Rules, reports and decision-step rules must be unchanged; fields may only have lost rows; the lifecycle must match.
"""
import json
import subprocess
import sys

sys.path.insert(0, __import__('os').path.dirname(__file__))
import bp_curate as c  # noqa: E402
from bp_delete_items import show_tab  # noqa: E402

bp = sys.argv[1] if len(sys.argv) == 2 else sys.exit(__doc__)
case = c.js("(document.querySelector('[data-testid*=\"case-type-selector\"] [class*=singleValue]')||{}).textContent||''")
d = c.PROJ / 'blueprints/case-model-review'
key = f"{bp}-{case.replace(' ', '_')}"
before = json.loads((d / f'{key}.before-delete.json').read_text(encoding='utf-8'))
r = subprocess.run([sys.executable, '-I', str(c.ROOT / 'tools/blueprint/bp_review_case.py'), bp], capture_output=True, text=True)
if r.returncode:
    sys.exit(f'ERROR: review failed: {r.stdout[-300:]} {r.stderr[-300:]}')
after = json.loads((d / f'{key}.json').read_text(encoding='utf-8'))
bad = 0
for k in ('rules', 'reports', 'decision_steps'):
    same = before[k] == after[k]
    bad += not same
    print(f'{k}: {"same" if same else "DIFFERENT"}')
bf = {f['name']: f for f in before['fields']}
af = {f['name']: f for f in after['fields']}
added = sorted(set(af) - set(bf))
changed = [n for n in af if n in bf and af[n] != bf[n]]
gone = [n for n in bf if n not in af]
bad += bool(added or changed)
print(f'fields: {len(af)} now, {len(gone)} deleted {gone}' + (f' ADDED {added}' if added else '') + (f' CHANGED {changed}' if changed else ''))
used_gone = [n for n in gone if bf[n]['rules'] or bf[n]['reports'] or not bf[n]['deletable']]
bad += bool(used_gone)
if used_gone:
    print(f'USED FIELDS DELETED: {used_gone}')
show_tab('Case Lifecycle')
lc_before = json.loads((d / f'{key}.lifecycle-before-delete.json').read_text(encoding='utf-8'))
lc_after = json.loads(c.js((c.ROOT / 'tools/blueprint/bp-lc-procs.js').read_text(encoding='utf-8')))
same = lc_before == lc_after
bad += not same
print(f'lifecycle: {"same" if same else "DIFFERENT"} ({sum(len(p["steps"]) for p in lc_after["procs"])} steps)')
print('CHECK PASSED' if not bad else f'CHECK FAILED ({bad})')
sys.exit(1 if bad else 0)
