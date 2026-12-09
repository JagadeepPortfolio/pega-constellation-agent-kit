#!/usr/bin/env python3
"""Move between Blueprint edit steps with the stepper (e.g. "3 Workflow Details", "4 Data & Integrations") and wait.
    python3 -I tools/blueprint/bp_goto.py "4 Data & Integrations"
"""
import json
import sys
import time

sys.path.insert(0, __import__('os').path.dirname(__file__))
import bp_curate as c  # noqa: E402

SLUG = {'1 Application Context': 'application-context', '2 Workflows': 'workflows', '3 Workflow Details': 'workflow-details',
        '4 Data & Integrations': 'data-integrations', '5 Personas': 'personas', '6 Summary': 'summary'}


def goto(label):
    r = c.js(f"(() => {{ const b=[...document.querySelectorAll('button')].filter(e=>e.offsetParent!==null && "
             f"e.textContent.replace(/\\s+/g,' ').trim()==={json.dumps(label)}); if(b.length!==1) return 'found '+b.length; b[0].click(); return 'ok'; }})()")
    if r != 'ok':
        sys.exit(f'ERROR: stepper {label!r}: {r}')
    for _ in range(12):
        time.sleep(1.5)
        if c.js('location.pathname').endswith(SLUG[label]):
            time.sleep(1.5)
            return c.js('location.pathname')
    sys.exit(f"ERROR: still on {c.js('location.pathname')}")


if __name__ == '__main__':
    if len(sys.argv) != 2 or sys.argv[1] not in SLUG:
        sys.exit(__doc__)
    print(goto(sys.argv[1]))
