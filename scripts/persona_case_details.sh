#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# persona_case_details.sh OPERATOR CASEID — persona daemon: log in, open CASEID via header search, print the Details panel text
# + screenshot to the scratchpad (PCD_SHOT). (2026-11-11, Details views)
cd "${PEGA_WORKDIR:?source config/pega.env}"; export BROWSE_STATE_FILE=$PEGA_PERSONA_BROWSE_STATE; unset BROWSE_NO_AUTOSTART; B=$GSTACK_BROWSE
OP="$1" ID="$2"; bash "$PEGA_KIT_TOOLS"/persona_check.sh "$OP" >/dev/null 2>&1
"$B" js '(()=>{const i=document.querySelector("input[type=search],input[placeholder*=Search i]");if(!i)return "nosearch";i.focus();return "ok"})()' >/dev/null; "$B" type "$ID" >/dev/null; "$B" press Enter >/dev/null; sleep 10
"$B" js "(()=>{const a=[...document.querySelectorAll('a,button')].find(x=>x.offsetParent&&x.innerText.trim()=='$ID');if(a)a.click();return 1})()" >/dev/null; sleep 12
echo "$OP $ID: $("$B" js '(()=>{const t=(document.querySelector("main")||document.body).innerText.replace(/\s+/g," ");const h=t.slice(0,60);const i=t.lastIndexOf("Details ");return h+" … "+(i<0?"NO DETAILS: "+t.slice(0,300):t.slice(i,i+260))})()' | tail -1)"
[ -n "${PCD_SHOT:-}" ] && "$B" screenshot "$PCD_SHOT" >/dev/null 2>&1; true
