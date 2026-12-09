#!/usr/bin/env python3
"""Delete case fields or business rules on Workflow Details (edit mode), one at a time, with read-back.

Row menu "Actions - <name>" → Delete → confirm dialog ("Are you sure you want to delete this?") → Delete.
The confirm dialog lists the stages and steps the item is removed from; that list is printed for the log.
    python3 -I tools/blueprint/bp_delete_items.py field "<Field>" ["<Field>" ...]   # Case Data Model tab
    python3 -I tools/blueprint/bp_delete_items.py rule "<Rule>" ["<Rule>" ...]      # Business Rules tab
Stops at the first failure, and before any delete whose dialog lists Impacted Reports (pass --allow-report-impact
only after the developer agrees). Only run after the developer approves the list.
--dry-run opens each confirm dialog, prints what it says, and cancels (nothing is deleted).
"""
import json
import sys
import time

sys.path.insert(0, __import__('os').path.dirname(__file__))
import bp_curate as c  # noqa: E402

TAB = {'field': 'Case Data Model', 'rule': 'Business Rules'}


def show_tab(name):
    c.js(f"(() => {{ const t=[...document.querySelectorAll('[role=tab]')].find(t=>t.textContent.trim()==={json.dumps(name)}); "
         f"if(t && t.getAttribute('aria-selected')!=='true') t.click(); return 'ok'; }})()")
    time.sleep(2)


def present(name):
    return c.js(f"String(!!document.querySelector('button[aria-label={json.dumps('Actions - ' + name)}]'))") == 'true'


def delete(name):
    if not present(name):
        return 'already gone'
    c.click_label(f'Actions - {name}')
    c.pick('Delete')
    confirm = None
    for _ in range(6):
        confirm = c.js("(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent!==null && /Are you sure you want to delete|This action cannot be undone/.test(x.innerText)); "
                       "if(!d) return ''; return d.innerText.replace(/[ \\t]+/g,' ').replace(/\\n+/g,' | '); })()")
        if confirm:
            break
        time.sleep(0.5)
    if not confirm:
        c.close_all_dialogs()
        sys.exit(f'ERROR: no confirm dialog for {name!r}')
    refs = confirm.split('Stage Step |')[1].split('| Cancel')[0].strip(' |') if 'Stage Step |' in confirm else '(none listed)'
    if '--dry-run' in sys.argv:
        c.close_all_dialogs()
        return f'DRY RUN, cancelled. Confirm said: {confirm[:900]}'
    if 'Impacted Reports' in confirm and '--allow-report-impact' not in sys.argv:
        # The dialog says the reports will be deleted; in practice they stay and break (fields shown as ids, "Invalid data").
        c.close_all_dialogs()
        sys.exit(f'STOPPED: deleting {name!r} impacts reports ({refs}). Ask the developer, then rerun with --allow-report-impact.')
    c.js("(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent!==null && /Are you sure you want to delete|This action cannot be undone/.test(x.innerText)); "
         "const b=[...d.querySelectorAll('button')].filter(b=>b.offsetParent!==null && b.textContent.trim()==='Delete'); b[b.length-1].click(); return 'ok'; })()")
    for _ in range(12):
        time.sleep(1)
        if not present(name):
            return f'deleted (removed from: {refs})'
    sys.exit(f'ERROR: {name!r} still present after Delete')


def main():
    a = sys.argv[1:]
    if len(a) < 2 or a[0] not in TAB:
        sys.exit(__doc__)
    show_tab(TAB[a[0]])
    for name in [x for x in a[1:] if not x.startswith('--')]:
        print(f'{a[0]} {name}: {delete(name)}', flush=True)
    rows = c.js("JSON.stringify([...document.querySelectorAll('tr')].filter(r=>r.offsetParent!==null && r.querySelector('td'))"
                ".map(r=>[...r.querySelectorAll('td')].map(x=>x.innerText.trim()).filter(Boolean)[0]))")
    print(f'{TAB[a[0]]} now: {rows}')


if __name__ == '__main__':
    main()
