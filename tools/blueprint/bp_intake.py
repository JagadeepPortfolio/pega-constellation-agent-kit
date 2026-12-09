#!/usr/bin/env python3
"""Fill the Blueprint intake (Purpose + Description) from $PEGA_WORKDIR/blueprints/functional-description-<APP>.md.

Drives the user's headed gstack browser (server started from $PEGA_STUDIO_DIR). Run it on the
Purpose/Description step of pega.com/blueprint/create, after Industry and sub-industry are chosen.
    python3 -I tools/blueprint/bp_intake.py MyApp2          # fill, nudge, report
    python3 -I tools/blueprint/bp_intake.py MyApp2 --check  # only report what the page holds
It never clicks Generate.
"""
import os
import json
import re
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
B = str(Path.home() / '.claude/skills/gstack/browse/dist/browse')
CWD = os.environ['PEGA_STUDIO_DIR']
PURPOSE = '#purpose-combobox'  # was [data-testid="application-step-3:form:input"]; that test-id is now Language/Location
DESC = '#description'


def browse(*args):
    r = subprocess.run([B, *args], cwd=CWD, capture_output=True, text=True, timeout=60)
    return (r.stdout + r.stderr).strip().splitlines()[-1] if (r.stdout + r.stderr).strip() else ''


def js(expr):
    return browse('js', expr)


def inputs(app):
    md = (Path(os.environ.get('PEGA_WORKDIR') or '.') / f'blueprints/functional-description-{app}.md').read_text(encoding='utf-8')
    purpose = re.search(r'^\| Purpose[^|]*\| (.+?) \(\d+ characters\) \|$', md, re.M).group(1)
    desc = re.search(r'^## Description.*?\n```text\n(.*?)\n```', md, re.S | re.M).group(1)
    if len(purpose) > 64:
        sys.exit(f'Purpose is {len(purpose)} characters; Blueprint allows 64')
    return purpose, desc


def set_value(sel, text):
    # React controlled field: use the native setter so React sees the change, then fire input/change.
    return js(f"""(() => {{ const e=document.querySelector({json.dumps(sel)}); if(!e) return 'missing';
      const proto = e.tagName==='TEXTAREA' ? HTMLTextAreaElement.prototype : HTMLInputElement.prototype;
      Object.getOwnPropertyDescriptor(proto,'value').set.call(e, {json.dumps(text)});
      e.dispatchEvent(new Event('input',{{bubbles:true}})); e.dispatchEvent(new Event('change',{{bubbles:true}}));
      return 'ok'; }})()""")


def nudge(sel):
    # Re-run validation with real keys (PLAYBOOK Trap 3).
    js(f"document.querySelector({json.dumps(sel)}).focus()")
    browse('press', 'End')
    browse('type', ' ')
    browse('press', 'Backspace')


def state():
    return js(f"""(() => {{ const p=document.querySelector({json.dumps(PURPOSE)}), d=document.querySelector({json.dumps(DESC)});
      const g=[...document.querySelectorAll('button')].find(b=>b.textContent.trim()==='Generate');
      const msg=[...document.querySelectorAll('[class*=error],[class*=Error],[role=alert]')].map(x=>x.textContent.trim()).filter(Boolean);
      return JSON.stringify({{purpose:p&&p.value, descLen:d&&d.value.length, descTail:d&&d.value.slice(-60),
        generate: g ? (g.disabled?'disabled':'enabled') : 'missing', messages:msg.slice(0,5)}}); }})()""")


def main():
    app = sys.argv[1] if len(sys.argv) > 1 else 'MyApp2'
    purpose, desc = inputs(app)
    if '--check' not in sys.argv:
        for sel, text in ((PURPOSE, purpose), (DESC, desc)):
            r = set_value(sel, text)
            if r != 'ok':
                sys.exit(f'{sel}: {r}')
            nudge(sel)
        time.sleep(1)
    s = json.loads(state())
    ok = s['purpose'] == purpose and s['descLen'] == len(desc)
    print(f'expected: purpose {len(purpose)} chars, description {len(desc)} chars')
    print(json.dumps(s, indent=1))
    print('MATCH' if ok else 'MISMATCH: page does not hold the sheet text')


if __name__ == '__main__':
    main()
