#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_cfg_remove.sh "<configuration name>" "<configuration set>" [confirm] — App Studio › Settings › Configurations (page must be open): click the row's
# "Remove this setting", print the impact dialog; with "confirm" click Delete ONLY if every usage is DefaultSettingsView, else Cancel. (2026-11-11)
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1; asframe
N=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1"); SET="${2:?usage: as_cfg_remove.sh NAME SET [confirm]}"; SETJ=$(python3 -c 'import json,sys;print(json.dumps("Configuration set: "+sys.argv[1]))' "$SET")
r=$(mjs "(()=>{document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const rows=[...document.querySelectorAll('tr')].filter(e=>e.getBoundingClientRect().height>0&&!e.querySelector('tr')&&(e.innerText||'').trim().startsWith($N));if(rows.length!=1)return 'rows '+rows.length;const a=[...rows[0].querySelectorAll('a,button')].find(b=>(b.getAttribute('aria-label')||b.title||'').includes('Remove'));if(!a)return 'nobtn';a.setAttribute('data-pick','rmcfg');return 'ok'})()"); [ "$r" = ok ] || { echo "ERR $r"; exit 1; }
"$B" click '[data-pick="rmcfg"]' >/dev/null 2>&1; sleep 4; asframe
D=$(mjs '(()=>{const d=[...document.querySelectorAll("[role=dialog],.modal,#modalWrapper,[role=alertdialog]")].filter(x=>x.getBoundingClientRect().height>0).pop();return d?d.innerText.replace(/\s+/g," ").slice(0,500):"nodialog"})()'); echo "DIALOG: $D"
btn=Cancel; if [ "${3:-}" = confirm ]; then u=$(echo "$D" | sed -E 's/.*Rule type (.*) This action.*/\1/'); rest=$(echo "$u" | sed -E "s/$SET DefaultSettingsView View//g" | tr -d ' '); [ -z "$rest" ] && btn=Delete || echo "USAGE beyond DefaultSettingsView: $u"; fi
mjs "(()=>{const d=[...document.querySelectorAll('[role=dialog],.modal,#modalWrapper,[role=alertdialog]')].filter(x=>x.getBoundingClientRect().height>0).pop();const b=[...d.querySelectorAll('button')].find(x=>x.innerText.trim()=='$btn');b.setAttribute('data-pick','rmbtn');return 1})()" >/dev/null
"$B" click '[data-pick="rmbtn"]' >/dev/null 2>&1; sleep 8; asframe; echo "clicked $btn"
mjs "(()=>{const t=document.body.innerText.replace(/\\s+/g,' ');const i=t.indexOf($SETJ);return i<0?'set gone / '+(t.match(/[^.]{0,80}(error|Error|locked)[^.]{0,120}/)||['no error text'])[0]:t.slice(i,i+60)})()"
