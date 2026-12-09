#!/usr/bin/env python3
"""Read-only review of the case type shown on Workflow Details (edit mode): which case fields are used, and by what.

Reads the Case Data Model rows, each business rule's Decision Table (opened, then cancelled), the Reports panel,
and the rule attached to each §4c Decision step. Clicks only tabs, row menus, Decision Table and Cancel/Escape.
    python3 -I tools/blueprint/bp_review_case.py <BPSG-id>
Writes $PEGA_WORKDIR/blueprints/case-model-review/<BPSG-id>-<Case>.json and prints the used / unused split.
"""
import json
import re
import sys
import time

sys.path.insert(0, __import__('os').path.dirname(__file__))
import bp_curate as c  # noqa: E402
from bp_delete_items import show_tab  # noqa: E402

ROWS = ("JSON.stringify([...document.querySelectorAll('tr')].filter(r=>r.offsetParent!==null && r.querySelector('td'))"
        ".map(r=>[...r.querySelectorAll('td')].map(x=>x.innerText.replace(/\\s+/g,' ').trim())))")


def case_name():
    return c.js("(document.querySelector('[data-testid*=\"case-type-selector\"] [class*=singleValue]')||{}).textContent||''")


def fields():
    show_tab('Case Data Model')
    out = []
    for cells in json.loads(c.js(ROWS)):
        name = next((x for x in cells if x), '')
        if not name:
            continue
        idx = cells.index(name)
        out.append({'name': name, 'type': cells[idx + 2] if len(cells) > idx + 2 else '',
                    'deletable': c.js(f"String(!!document.querySelector('button[aria-label={json.dumps('Actions - ' + name)}]'))") == 'true'})
    return out


def rules():
    show_tab('Business Rules')
    out = []
    for cells in json.loads(c.js(ROWS)):
        name = next((x for x in cells if x), '')
        if not name:
            continue
        c.click_label(f'Actions - {name}')
        c.pick('Decision Table')
        time.sleep(1.5)
        table = json.loads(c.js(
            "(() => { const d=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent!==null).pop(); if(!d) return '[]'; "
            "return JSON.stringify([...d.querySelectorAll('[role=row]')].map(r=>[...r.querySelectorAll('[role=gridcell],[role=columnheader]')].map(x=>{ "
            "const i=[...x.querySelectorAll('input')].map(e=>e.value).filter(Boolean); return (i.length?i.join('/'):x.innerText).replace(/\\s+/g,' ').trim(); }))); })()"))
        c.close_all_dialogs()
        out.append({'name': name, 'header': table[0] if table else [], 'rows': table[1:]})
    return out


def reports():
    show_tab('Reports')
    text = json.loads(c.js("(() => { const p=[...document.querySelectorAll('[role=tabpanel]')].filter(x=>!x.hidden && x.offsetParent!==null); "
                           "return JSON.stringify(p.map(x=>x.innerText).join('\\n')); })()"))  # c.js keeps only the last output line
    tok = [t.strip() for t in re.split(r'\n+', text) if t.strip()]
    marks = [i for i, t in enumerate(tok) if t == 'Show more.']
    out = []
    for n, i in enumerate(marks):
        end = marks[n + 1] - 2 if n + 1 < len(marks) else len(tok)
        out.append({'name': tok[i - 2], 'fields': tok[i + 1:end]})
    return out


def decision_steps():
    show_tab('Case Lifecycle')
    sheet = c.load_steps()
    names = json.loads(c.js("JSON.stringify([...document.querySelectorAll('[data-testid$=\":step:\"]')].map(s=>s.getAttribute('data-selectable-display')))"))
    out = {}
    for n in names:
        if sheet.get(n, {}).get('type') != 'Decision':
            continue
        c.open_dialog(f'Actions - {n} step', n)
        out[n] = c.js(f"(document.querySelector({json.dumps(c.DLG + ' #lifecycle-step-fields-modal-decision')})||{{}}).value||'(none)'")
        c.close_all_dialogs()
    return out


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    case = case_name()
    data = {'blueprint': sys.argv[1], 'case': case, 'fields': fields(), 'rules': rules(), 'reports': reports(),
            'decision_steps': decision_steps()}
    show_tab('Case Data Model')
    attached = set(data['decision_steps'].values())
    for f in data['fields']:
        low = f['name'].lower()
        f['rules'] = [r['name'] + ('' if r['name'] in attached else ' (unattached)') for r in data['rules']
                      if any(h.lower() == low or h.lower().startswith(low + ' is ') for h in r['header'])]  # 'X is equal to'
        f['reports'] = [r['name'] for r in data['reports'] if any(low in x.lower() for x in r['fields'])]
    out = c.PROJ / 'blueprints/case-model-review' / f"{sys.argv[1]}-{case.replace(' ', '_')}.json"
    out.parent.mkdir(exist_ok=True)
    out.write_text(json.dumps(data, indent=1, ensure_ascii=False), encoding='utf-8')
    print(f'{case}: {out}')
    print(f"decision steps → rules: {data['decision_steps']}")
    for r in data['rules']:
        print(f"rule {r['name']}: conditions {r['header']} ({len(r['rows'])} rows)")
    for r in data['reports']:
        print(f"report {r['name']}: {r['fields']}")
    gen = [f for f in data['fields'] if f['deletable']]
    print(f"fields: {len(gen)} deletable + {len(data['fields']) - len(gen)} system")
    for f in gen:
        print(f"  {'USED ' if f['rules'] or f['reports'] else 'free '} {f['name']} [{f['type']}]"
              + (f" rules={f['rules']}" if f['rules'] else '') + (f" reports={f['reports']}" if f['reports'] else ''))


if __name__ == '__main__':
    main()
