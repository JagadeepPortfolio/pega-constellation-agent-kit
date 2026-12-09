#!/usr/bin/env python3
"""Curate a generated Pega Blueprint to match §4c, by driving the user's headed gstack browser.

The Blueprint must be open in edit mode (dashboard → "Edit <name>" → "3 Workflow Details"), showing the case
type to curate. Step names, types and Notes come from CASES in tools/gen_blueprint_entry.py.

  python3 -I tools/blueprint/bp_curate.py lifecycle
  python3 -I tools/blueprint/bp_curate.py case "<Case type>"            # switch the case selector
  python3 -I tools/blueprint/bp_curate.py edit-step "<Step>" [--name N] [--type T] [--notes-from-sheet]
  python3 -I tools/blueprint/bp_curate.py delete-step "<Step>"
  python3 -I tools/blueprint/bp_curate.py delete-stage "<Stage>"
  python3 -I tools/blueprint/bp_curate.py add-process "<Stage>" "<Process>"
  python3 -I tools/blueprint/bp_curate.py rename-process "<Old>" "<New>"   # Edit dialog title assumed "Edit Process"
  python3 -I tools/blueprint/bp_curate.py delete-process "<Process>"
  python3 -I tools/blueprint/bp_curate.py stage-dialog "<Stage>"        # print the stage Edit dialog fields
"""
import os
import ast
import json
import pathlib
import subprocess
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parents[2]  # kit root (tools/blueprint/*.js)
PROJ = pathlib.Path(os.environ.get('PEGA_WORKDIR') or '.')  # project folder: blueprints/ lives here
B = str(pathlib.Path.home() / '.claude/skills/gstack/browse/dist/browse')
BROWSER_CWD = os.environ['PEGA_STUDIO_DIR']  # the headed browse server's project dir


def js(code):
    out = subprocess.run([B, 'js', code], cwd=BROWSER_CWD, capture_output=True, text=True, timeout=60)
    lines = (out.stdout or out.stderr).strip().splitlines()
    return lines[-1] if lines else ''


def browse(*args):
    subprocess.run([B, *args], cwd=BROWSER_CWD, capture_output=True, text=True, timeout=60)


def load_steps():
    # TODO(P3): read stages/steps from the App Spec instead of a CASES table file.
    src = os.environ.get('PEGA_BLUEPRINT_CASES')
    if not src:
        sys.exit('STOP: --notes-from-sheet needs PEGA_BLUEPRINT_CASES = a python file defining CASES (lifecycle table)')
    gen = pathlib.Path(src)
    tree = ast.parse(gen.read_text(encoding='utf-8'))
    body = []
    for node in tree.body:
        body.append(node)
        if isinstance(node, ast.Assign) and any(getattr(t, 'id', '') == 'CASES' for t in node.targets):
            break
    ns = {'__file__': str(gen)}
    exec(compile(ast.Module(body=body, type_ignores=[]), str(gen), 'exec'), ns)
    steps = {}
    for c in ns['CASES']:
        for _, sts in c['stages']:
            for st in sts:
                steps[st['name']] = st
        for _, sts, _ in c['alt']:
            for st in sts:
                steps[st['name']] = st
    return steps


def click_label(label):
    r = js(f"(() => {{ const b=document.querySelector('button[aria-label={json.dumps(label)}]'); "
           f"if(!b) return 'missing'; b.scrollIntoView({{block:'center'}}); b.click(); return 'ok'; }})()")
    if r != 'ok':
        sys.exit(f'ERROR: no button {label!r}')
    time.sleep(1)


def pick(item):
    r = js(f"(() => {{ const m=[...document.querySelectorAll('[role=menuitem]')].find(x=>x.textContent.trim()==={json.dumps(item)}); "
           f"if(!m) return 'missing'; m.click(); return 'ok'; }})()")
    if r != 'ok':
        browse('press', 'Escape')
        sys.exit(f'ERROR: no menu item {item!r}')
    time.sleep(1.5)


DLG = '[role=dialog][data-curate]'  # the dialog this run opened (tagged in open_dialog)


def dialog_open():
    return js(f"String(!!document.querySelector({json.dumps(DLG)}))") == 'true'


def close_all_dialogs():
    """Escape closes the top dialog; Cancel buttons don't close stacked dialogs."""
    for _ in range(12):
        if js("String(document.querySelectorAll('[role=dialog]').length)") == '0':
            return
        browse('press', 'Escape')
        time.sleep(0.8)
    sys.exit('ERROR: dialogs still open')


def open_dialog(label, title):
    close_all_dialogs()
    click_label(label)
    pick('Edit')
    r = js(f"(() => {{ const ds=[...document.querySelectorAll('[role=dialog]')]; if(ds.length!==1) return 'dialogs:'+ds.length; "
           f"const d=ds[0]; if(d.innerText.trim().split('\\n')[0]!=={json.dumps(title)}) return 'title:'+d.innerText.trim().split('\\n')[0]; "
           f"d.setAttribute('data-curate','1'); return 'ok'; }})()")
    if r != 'ok':
        close_all_dialogs()
        sys.exit(f'ERROR: edit dialog for {title!r} not opened cleanly ({r})')


def set_value(selector, value):
    """Set a React-controlled input or textarea and fire input/change."""
    return js(f"(() => {{ const el=document.querySelector({json.dumps(DLG + ' ' + selector)}); if(!el) return 'missing'; "
              f"const proto = el.tagName==='TEXTAREA' ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype; "
              f"Object.getOwnPropertyDescriptor(proto,'value').set.call(el,{json.dumps(value)}); "
              f"el.dispatchEvent(new Event('input',{{bubbles:true}})); el.dispatchEvent(new Event('change',{{bubbles:true}})); "
              f"return el.value.length + ''; }})()")


def set_combo(input_id, text):
    """Blueprint combobox (aria-activedescendant listbox): focus, open with ArrowDown, move to the option whose
    text starts with `text`, Enter. Synthetic clicks on options don't register."""
    sel = json.dumps(DLG + ' #' + input_id.replace(' ', '\\ '))
    js(f"(() => {{ document.querySelector({sel}).focus(); return 'ok'; }})()")
    browse('press', 'ArrowDown')
    time.sleep(1)
    target = js(f"(() => {{ const o=[...document.querySelectorAll('#'+CSS.escape({json.dumps(input_id + '-list')})+' [role=option]')]"
                f".find(x=>x.textContent.trim().startsWith({json.dumps(text)})); return o ? o.id : 'missing'; }})()")
    if target == 'missing':
        browse('press', 'Escape')
        return f'option {text!r} not found'
    for key in ['ArrowDown'] * 12 + ['ArrowUp'] * 24:
        if js("document.activeElement.getAttribute('aria-activedescendant')") == target:
            break
        browse('press', key)
        time.sleep(0.3)
    browse('press', 'Enter')
    time.sleep(1)
    return js(f"document.querySelector({sel}).value")


def save_dialog():
    r = js(f"(() => {{ const b=[...document.querySelectorAll({json.dumps(DLG + ' button')})].filter(x=>x.textContent.trim()==='Save' && x.offsetParent!==null); "
           "if(!b.length) return 'missing'; b[b.length-1].click(); return 'ok'; })()")
    for _ in range(10):
        time.sleep(1)
        if not dialog_open():
            return 'saved'
    errs = js(f"[...document.querySelectorAll({json.dumps(DLG + ' [role=alert], ' + DLG + ' [aria-invalid=true]')})].map(e=>(e.id||'')+':'+(e.textContent||e.value||'').trim()).join(' | ')")
    close_all_dialogs()
    sys.exit(f'NOT SAVED ({r}), dialog cancelled: {errs}')


def edit_step(step, name=None, typ=None, notes=None, combos=()):
    open_dialog(f'Actions - {step} step', step)
    if typ:  # first: the type decides which fields (Route To, Dependency, branches) exist
        got = set_combo('lifecycle-step-fields-modal-type', typ)
        print(f'  type → {got}')
        time.sleep(1)
    for input_id, text in combos:
        print(f'  {input_id} → {set_combo(input_id, text)}')
    if name:
        print(f'  name → {set_value("#lifecycle-step-fields-modal-name", name)} chars')
    if notes is not None:
        print(f'  notes → {set_value("#lifecycle-step-fields-modal-notes", notes)} chars')
    print(f'  {save_dialog()}')


def delete(kind, name):
    label = f'Actions - {name} {kind}'
    click_label(label)
    pick('Delete')
    js("(() => { const d=document.querySelector('[role=dialog], [role=alertdialog]'); "
       "const b=[...d.querySelectorAll('button')].find(x=>x.textContent.trim()==='Delete' && x.offsetParent!==null); b.click(); return 'ok'; })()")
    for _ in range(10):
        time.sleep(1)
        if js(f"String(!!document.querySelector('button[aria-label={json.dumps(label)}]'))") == 'false':
            print(f'deleted {kind}: {name}')
            return
    sys.exit(f'ERROR: {kind} {name!r} still present')


def main():
    a = sys.argv[1:]
    if not a:
        sys.exit(__doc__)
    cmd = a[0]
    if cmd == 'lifecycle':
        out = subprocess.run([B, 'js', (ROOT / 'tools/blueprint/bp-lc2.js').read_text(encoding='utf-8')],
                             cwd=BROWSER_CWD, capture_output=True, text=True, timeout=60)
        print(out.stdout.strip())
    elif cmd == 'case':  # react-select: keyboard only (synthetic option clicks don't register)
        cur_js = "(document.querySelector('[data-testid*=\"case-type-selector\"] [class*=singleValue]')||{}).textContent||''"
        # Keys go to whatever has focus: once a stray Enter left Workflow Details for Summary. Press only while
        # the selector is focused on Workflow Details, and stop if the page moved.
        guard = ("(() => { if(!/workflow-details$/.test(location.pathname)) return 'page:'+location.pathname; "
                 "const s=document.querySelector('#caseKey'); if(!s) return 'no selector'; s.focus(); "
                 "return document.activeElement===s ? 'ok' : 'focus:'+(document.activeElement||{}).tagName; })()")
        for k in range(0, 6):
            if js(cur_js) == a[1]:
                break
            g = js(guard)
            if g != 'ok':
                sys.exit(f'ERROR: case switch stopped before pressing keys ({g})')
            browse('press', 'ArrowDown')
            time.sleep(0.6)
            for _ in range(k):
                browse('press', 'ArrowDown')
                time.sleep(0.3)
            browse('press', 'Enter')
            time.sleep(3)
        print('case now: ' + js(cur_js))
    elif cmd == 'edit-step':
        step, name, typ, notes, combos = a[1], None, None, None, []
        steps = load_steps()
        rest = a[2:]
        while rest:
            k = rest.pop(0)
            if k == '--name':
                name = rest.pop(0)
            elif k == '--type':
                typ = rest.pop(0)
            elif k == '--combo':
                cid, txt = rest.pop(0).split('=', 1)
                combos.append((cid, txt))
            elif k == '--notes-from-sheet':
                key = name or step
                if key not in steps:
                    sys.exit(f'ERROR: {key!r} is not a §4c step')
                notes = steps[key]['notes']
        print(f'edit step: {step}')
        edit_step(step, name, typ, notes, combos)
    elif cmd == 'combo-options':  # combo-options "<Step>" <input id>
        open_dialog(f'Actions - {a[1]} step', a[1])
        sel = json.dumps(DLG + ' #' + a[2].replace(' ', '\\ '))
        js(f"(() => {{ document.querySelector({sel}).focus(); return 'ok'; }})()")
        browse('press', 'ArrowDown')
        time.sleep(1)
        print(js(f"[...document.querySelectorAll('#'+CSS.escape({json.dumps(a[2] + '-list')})+' [role=option]')].map(o=>o.textContent.trim()).join(' | ')"))
        close_all_dialogs()
    elif cmd == 'rename-stage':  # rename-stage "<Old>" "<New>"
        open_dialog(f'Actions - {a[1]} stage', a[3] if len(a) > 3 else 'Edit Alternate Stage')
        print(f'  name → {set_value("#lifecycle-stage-name", a[2])} chars')
        print(f'  {save_dialog()}')
    elif cmd == 'verify':  # verify "<Case>": read back every step of the shown case and compare with §4c
        steps = load_steps()
        names = json.loads(js("JSON.stringify([...document.querySelectorAll('[data-testid$=\":step:\"]')].map(s=>s.getAttribute('data-selectable-display')))"))
        bad = 0
        for n in names:
            open_dialog(f'Actions - {n} step', n)
            got = json.loads(js("(() => { const d=document.querySelector('[role=dialog][data-curate]'); const v=id=>{ const e=d.querySelector('#'+id); return e ? e.value : ''; }; "
                                "return JSON.stringify({type:v('lifecycle-step-fields-modal-type'), route:v('lifecycle-step-fields-modal-routeTo'), notes:v('lifecycle-step-fields-modal-notes')}); })()"))
            close_all_dialogs()
            exp = steps.get(n)
            issues = []
            if not exp:
                issues.append('not a §4c step')
            else:
                if got['notes'] != exp['notes']:
                    issues.append('notes differ')
                if got['type'].lower() != exp['type'].lower():
                    issues.append(f"type {got['type']} (sheet {exp['type']})")
            bad += bool(issues)
            print(f"  {'✗' if issues else '✓'} {n} · {got['type']} · {got['route'] or '-'}" + (' · ' + '; '.join(issues) if issues else ''))
        print(f'{len(names)} steps, {bad} with differences')
    elif cmd == 'add-process':  # add-process "<Stage>" "<Process>": stage menu → Add Process (dialog has Name only)
        label = f'Actions - {a[2]} process'
        if js(f"String(!!document.querySelector('button[aria-label={json.dumps(label)}]'))") == 'true':
            sys.exit(f'process {a[2]!r} already exists')
        close_all_dialogs()
        click_label(f'Actions - {a[1]} stage')
        pick('Add Process')
        r = js("(() => { const ds=[...document.querySelectorAll('[role=dialog]')]; if(ds.length!==1) return 'dialogs:'+ds.length; "
               "if(ds[0].innerText.trim().split('\\n')[0]!=='Add Process') return 'title:'+ds[0].innerText.trim().split('\\n')[0]; "
               "ds[0].setAttribute('data-curate','1'); return 'ok'; })()")
        if r != 'ok':
            close_all_dialogs()
            sys.exit(f'ERROR: Add Process dialog not opened cleanly ({r})')
        print(f'  name → {set_value("#lifecycle-process-name", a[2])} chars')
        print(f'  {save_dialog()}')
        ok = js(f"String(!!document.querySelector('button[aria-label={json.dumps(label)}]'))") == 'true'
        print(f'added process: {a[2]}' if ok else f'ERROR: process {a[2]!r} not found after save')
    elif cmd == 'rename-process':  # rename-process "<Old>" "<New>"
        open_dialog(f'Actions - {a[1]} process', 'Edit Process')
        print(f'  name → {set_value("#lifecycle-process-name", a[2])} chars')
        print(f'  {save_dialog()}')
    elif cmd == 'delete-process':
        delete('process', a[1])
    elif cmd == 'delete-step':
        delete('step', a[1])
    elif cmd == 'delete-stage':
        delete('stage', a[1])
    elif cmd == 'stage-dialog':
        click_label(f'Actions - {a[1]} stage')
        pick('Edit')
        print(js("(() => { const d=document.querySelector('[role=dialog]'); if(!d) return 'no dialog'; "
                 "const f=[...d.querySelectorAll('input,select,textarea,button')].map(e=>e.tagName+'#'+(e.id||'')+'['+(e.getAttribute('aria-label')||e.textContent.trim().slice(0,30))+']'+(e.tagName!=='BUTTON'?'='+String(e.value).slice(0,40):'')); "
                 "return d.innerText.replace(/\\s+/g,' ').slice(0,400)+' ||| '+f.join(' ; '); })()"))
    else:
        sys.exit(__doc__)


if __name__ == '__main__':
    main()
