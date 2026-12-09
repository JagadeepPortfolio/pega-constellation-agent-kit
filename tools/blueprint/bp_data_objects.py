#!/usr/bin/env python3
"""Print the data objects listed on Data & Integrations (APPLICATION DATA) as JSON; list-data-objects.js no longer
finds them. Run on /blueprint/<ID>/data-integrations.
    python3 -I tools/blueprint/bp_data_objects.py [out.json]
"""
import json
import pathlib
import sys

sys.path.insert(0, __import__('os').path.dirname(__file__))
import bp_curate as c  # noqa: E402

t = json.loads(c.js("JSON.stringify(document.body.innerText)"))
seg = t.split('Data Objects represent shared application data')[1].split('INTEGRATIONS')[0]
objs = [x.strip() for x in seg.split('\n')[1:] if x.strip() and not x.strip().startswith('Press Control')]
integ = t.split('INTEGRATIONS')[1].split('\n')[1].strip()
out = json.dumps({'data_objects': objs, 'integrations_count': integ}, ensure_ascii=False)
if len(sys.argv) > 1:
    pathlib.Path(sys.argv[1]).write_text(out, encoding='utf-8')
print(out)
