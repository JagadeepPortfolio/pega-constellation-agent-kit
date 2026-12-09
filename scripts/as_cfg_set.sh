#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_cfg_set.sh "NAME" VALUE (number or text/URL settings since 2026-11-14) — App Studio › Settings › Configurations › row NAME › Edit this setting › value → real-click Submit; re-reads the list.
# Configuration values are runtime data: the edit works on a LOCKED ruleset (proven 2026-11-12) – no check-out. PEGA_TAB=<own tab>, app switched.
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
NAME="$1" VAL="$2"; q(){ python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1"; }
to_appstudio >/dev/null; asframe
mjs "(()=>{const a=[...document.querySelectorAll('a,button')].find(x=>x.offsetParent&&x.innerText.trim()=='Settings');a&&a.click();return 1})()" >/dev/null; sleep 4
mjs "(()=>{const a=[...document.querySelectorAll('a')].find(x=>x.offsetParent&&x.innerText.trim()=='Configurations');a&&a.click();return 1})()" >/dev/null; sleep 8; asframe
row(){ mjs "(()=>{const r=[...document.querySelectorAll('tr')].find(x=>x.getBoundingClientRect().height>0&&!x.querySelector('tr')&&x.innerText.includes($(q "$NAME")));return r?r.innerText.replace(/\s+/g,' ').replace(/.*afterwards\. /,'').slice(0,50):'norow'})()"; }
echo "before: $(row)"
mjs "(()=>{const r=[...document.querySelectorAll('tr')].find(x=>x.getBoundingClientRect().height>0&&!x.querySelector('tr')&&x.innerText.includes($(q "$NAME")));const b=[...r.querySelectorAll('button,a,[role=button]')].find(b=>(b.innerText.trim()||b.getAttribute('aria-label')||b.title)=='Edit this setting');document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));b.setAttribute('data-pick','ed');return 1})()" >/dev/null
"$B" click '[data-pick=ed]' >/dev/null 2>&1; sleep 6; asframe
mjs "(()=>{const i=[...document.querySelectorAll('[role=dialog] input[type=number],[role=dialog] input[type=text],[role=dialog] input[type=url],[role=dialog] input:not([type])')].filter(x=>x.getBoundingClientRect().height>0).pop();document.querySelectorAll('[data-pick]').forEach(z=>z.removeAttribute('data-pick'));i.setAttribute('data-pick','v');return 1})()" >/dev/null
"$B" fill '[data-pick=v]' "$VAL" >/dev/null 2>&1; sleep 1
mjs "(()=>{const b=[...document.querySelectorAll('[role=dialog] button')].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=='Submit');document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));b.setAttribute('data-pick','sub');return 1})()" >/dev/null
"$B" click '[data-pick=sub]' >/dev/null 2>&1; sleep 8; asframe; echo "after: $(row)"
