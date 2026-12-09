#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_picklist_dp.sh "LABEL" ID DATAPAGE "ParamField1|ParamField2|…" "IDENTIFIER FIELD LABEL" "DISPLAY FIELD LABEL"
# App Studio: add a Picklist field sourced from a DATA PAGE (with Field-mapped data view parameters) to the data object that is
# OPEN in the App Studio tab (open_do first). Proven 2026-11-10 (a step view › Partner picklist from
# D_PartnerList[ReferenceNumber, AreaCode]). Param fields are the labels of fields on the same data object,
# in the data page's parameter order. Pickers need a real click on the option (data-pick + $B click).
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
L="$1"; ID="$2"; DP="$3"; PF="$4"; IDF="$5"; DISP="$6"; [ -z "$DISP" ] && { echo "usage: as_picklist_dp.sh LABEL ID DATAPAGE 'F1|F2' IDENTIFIER DISPLAY"; exit 2; }
asframe; [ "$(modal 40)" = nomodal ] && { mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Add Field");if(!b)return "noAdd";b.click();return "ok"})()' >/dev/null; sleep 5; }
"$B" click '[role=dialog] [name$="pyLabel"]' >/dev/null || { echo "ERR label"; exit 1; }; "$B" press Meta+A >/dev/null; "$B" type "$L" >/dev/null; "$B" press Tab >/dev/null; sleep 2
pick_type "Picklist" >/dev/null || { echo "ERR type"; exit 1; }; sleep 3; asframe
"$B" select '[role=dialog] select[name$="pySourceType"]' "Data page" >/dev/null 2>&1; sleep 4; asframe
"$B" click '[role=dialog] [name$="pyDataSourceLabel"]' >/dev/null; "$B" type "${DP#D_}" >/dev/null; sleep 4; asframe
[ "$(mjs "(()=>{const l=[...document.querySelectorAll('li')].filter(x=>x.offsetParent&&x.innerText.trim().startsWith('$DP'));if(!l.length)return 0;l[0].setAttribute('data-pick','dpopt');return 1})()")" = 1 ] || { echo "ERR data page $DP not offered"; exit 1; }
"$B" click '[data-pick="dpopt"]' >/dev/null 2>&1; sleep 6; asframe
i=0; IFS='|' read -r -a _parts_f <<< "$PF"; for f in "${_parts_f[@]}"; do
  mjs "(()=>{const s=[...document.querySelectorAll('[role=dialog] select')].filter(x=>x.offsetParent&&/pyDataViewParameterType\$/.test(x.name))[$i];const o=[...s.options].find(o=>o.text.trim()=='Field');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 1})()" >/dev/null; sleep 4; asframe
  mjs "(()=>{document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const e=[...document.querySelectorAll('[role=dialog] input')].filter(x=>x.offsetParent&&/ppyDescription\$/.test(x.name))[$i];e.setAttribute('data-pick','pf');return 1})()" >/dev/null
  "$B" click '[data-pick="pf"]' >/dev/null; sleep 3; asframe
  r=$(mjs "(()=>{const l=[...document.querySelectorAll('li,[role=option]')].filter(x=>x.offsetParent&&x.innerText.trim()=='$f');if(!l.length)return 'noopt';l[l.length-1].setAttribute('data-pick','pfo');return 'ok'})()"); [ "$r" = ok ] || { echo "ERR param field $f"; exit 1; }
  "$B" click '[data-pick="pfo"]' >/dev/null 2>&1; sleep 3; asframe; i=$((i+1)); done
for kv in "ppyLabelRef|$IDF" "ppyValueLabel|$DISP"; do nm=${kv%%|*}; lb=${kv#*|}
  mjs "(()=>{document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const e=[...document.querySelectorAll('[role=dialog] input')].find(x=>x.offsetParent&&x.name.endsWith('$nm'));e.setAttribute('data-pick','pf');return 1})()" >/dev/null
  "$B" click '[data-pick="pf"]' >/dev/null; sleep 3; asframe
  r=$(mjs "(()=>{const l=[...document.querySelectorAll('li,[role=option]')].filter(x=>x.offsetParent&&x.innerText.trim()=='$lb');if(!l.length)return 'noopt';l[l.length-1].setAttribute('data-pick','pfo');return 'ok'})()"); [ "$r" = ok ] || { echo "ERR $nm $lb"; exit 1; }
  "$B" click '[data-pick="pfo"]' >/dev/null 2>&1; sleep 3; asframe; done
mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();const i=m.querySelector('[name\$=pyPropertyName]');if(i&&i.offsetParent)return 'vis';const a=[...m.querySelectorAll('a,button,h2,h3,span,div[role=button]')].find(x=>x.offsetParent&&x.innerText.trim()=='Advanced');a&&a.click();return 'exp'})()" >/dev/null; sleep 2
"$B" click '[role=dialog] [name$="pyPropertyName"]' >/dev/null && "$B" press Meta+A >/dev/null && "$B" type "$ID" >/dev/null && "$B" press Tab >/dev/null; sleep 2
RO=$(mjs "['pyPropertyName','pyName','pyDataSourceLabel','pyLabelRef','pyValueLabel'].map(n=>n+'='+(document.querySelector('[role=dialog] [name\$='+n+']')?.value)).join(' ; ')+' ; params='+[...document.querySelectorAll('[role=dialog] input')].filter(x=>x.offsetParent&&/ppyDescription\$/.test(x.name)).map(x=>x.value).join(',')")
echo "form: $RO"; case "$RO" in *"pyPropertyName=$ID ;"*) ;; *) echo "ERR id mismatch – not submitting"; exit 1;; esac
mbtn "Submit" >/dev/null; sleep 8; [ "$(modal 40)" = nomodal ] && echo "SUBMITTED $ID" || echo "CHECK dialog: $(modal 300)"
