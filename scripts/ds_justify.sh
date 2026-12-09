#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_justify.sh RULEKEY RULETYPE "Warning name=justification|Warning name=justification" ["checkin comment"]
#   Open a rule by key (openRuleByClassAndName, e.g. 'CLASS!NAME' or 'D_PAGE'), Check out, Review/Edit, and for every guardrail warning
#   whose name matches a key fill the justification when it is EMPTY or "NA" → Submit → Save → Check in.
# DOC=1 ds_justify.sh RULEKEY RULETYPE "description" "usage" ["comment"]  → fill Description + Usage (History/Documentation) instead.
# Uses PEGA_TAB (own Dev Studio tab in the right application). Proven pattern 2026-11-12 (an activity with a guardrail warning). Check-out on all rulesets.
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_checkout_lib.sh
K="$1" T="$2" NAME="${1##*!}"; q(){ python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1"; }
to_devstudio >/dev/null 2>&1; devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${K}" | tr "[:lower:]" "[:upper:]")','$T');1" >/dev/null; sleep 9
F=$(devframe; mjs "[...document.querySelectorAll('iframe')].filter(f=>f.getBoundingClientRect().width>0&&/PegaGadget/.test(f.name)).map(f=>{try{return f.contentDocument.body.innerText.toUpperCase().includes('$(printf %s "${NAME}" | tr "[:lower:]" "[:upper:]")')?f.name:''}catch(e){return ''}}).filter(Boolean).pop()||'nf'")
[ "$F" = nf ] && { echo "ERR form not found"; exit 1; }; echo "frame $F"
go(){ devframe; "$B" frame --name "$F" >/dev/null; }
banner(){ go; mjs "(document.body.innerText.replace(/\\s+/g,' ').match(/This record has[^\\n]{0,100}/)||['no banner'])[0]" | sed 's/ Review\/Edit.*//'; }
echo "before: $(banner)"; co_checkout "$F"; sleep 2; go
if [ "$DOC" = 1 ]; then
  CM="${5:-2026-11-12: description and usage}"
  mjs "(()=>{const t=[...document.querySelectorAll('a,[role=tab]')].find(x=>x.getClientRects().length&&/^History$/.test(x.innerText.trim()));t&&t.click();return 1})()" >/dev/null; sleep 4; go
  echo "doc: $(mjs "(()=>{const set=(re,v)=>{const e=[...document.querySelectorAll('textarea,input')].find(x=>re.test(x.name||''));if(!e)return 'nf';e.focus();e.value=v;['input','change','blur'].forEach(z=>e.dispatchEvent(new Event(z,{bubbles:true})));return 'ok'};return 'desc '+set(/ppyDescription\$/,$(q "$3"))+' usage '+set(/ppyUsage\$/,$(q "$4"))})()")"
else
  CM="${4:-2026-11-12: guardrail justification}"
  mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Review/Edit");if(!b)return 0;document.querySelectorAll("[data-pick]").forEach(e=>e.removeAttribute("data-pick"));b.setAttribute("data-pick","re");return 1})()' >/dev/null
  "$B" click '[data-pick=re]' >/dev/null 2>&1; sleep 5; go
  echo "filled: $(mjs "(()=>{const map={};$(q "$3").split('|').forEach(p=>{const i=p.indexOf('=');map[p.slice(0,i).trim()]=p.slice(i+1).trim()});
    const ts=[...document.querySelectorAll('textarea')].filter(x=>x.getClientRects().length&&/WarningJustifiedMessage\$/.test(x.name));const out=[];
    ts.forEach(t=>{let c=t,txt='';for(let k=0;k<12&&c;k++,c=c.parentElement){txt=c.innerText||'';if(Object.keys(map).some(n=>txt.includes(n)))break}
      const n=Object.keys(map).find(n=>txt.includes(n)&&(c.querySelectorAll('textarea').length<=1));if(!n){out.push('skip');return}
      if(t.value.trim()&&t.value.trim().toUpperCase()!=='NA'){out.push(n+':kept');return}
      t.focus();t.value=map[n];['input','change','blur'].forEach(e=>t.dispatchEvent(new Event(e,{bubbles:true})));out.push(n+':set')});return out.join(', ')})()")"
  mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Submit");if(!b)return 0;document.querySelectorAll("[data-pick]").forEach(e=>e.removeAttribute("data-pick"));b.setAttribute("data-pick","sub");return 1})()' >/dev/null
  "$B" click '[data-pick=sub]' >/dev/null 2>&1; sleep 5; go
fi
mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Save");if(!b)return "nosave";b.click();return "saved"})()' >/dev/null; sleep 8
echo "after: $(banner)"; co_checkin "$F" "$CM"
