#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_rs_versions.sh RS... — READ-ONLY (2026-11-07): for each ruleset, open its Rule-RuleSet-Name form in Dev Studio,
# expand every version row and print: RS VERSION rules=N LOCKED|UNLOCKED requires=<prereqs>. Lock state = which button the
# expanded row offers ("Unlock and Save" ⇒ locked, "Lock and Save" ⇒ unlocked). Never clicks Save/Lock/Unlock.
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/as-lib.sh" >/dev/null 2>&1
for RS in "$@"; do
  pega_tab >/dev/null || exit 1; devframe
  "$B" js "pega.desktop.openRuleByClassAndName('$RS','Rule-RuleSet-Name');1" >/dev/null; sleep 9; devframe
  F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].filter(f=>f.name.startsWith('PegaGadget')&&(f.title||'').trim()=='$RS');return f.length?f[f.length-1].name:'none'})()")
  [ "$F" = none ] && { echo "$RS: NOT FOUND"; continue; }
  "$B" frame --name "$F" >/dev/null
  n=$("$B" js '(()=>document.querySelectorAll("tr[oaargs*=Rule-RuleSet-Version]").length)()')
  for i in $(seq 0 $((n-1))); do
    "$B" js "(()=>{const r=document.querySelectorAll('tr[oaargs*=Rule-RuleSet-Version]')[$i];if(r.getAttribute('rowexpanded')=='true')return 'open';r.querySelector('[data-ctl=expCollIcon]').click();return 'clicked'})()" >/dev/null; sleep 3
    "$B" js "(()=>{const r=document.querySelectorAll('tr[oaargs*=Rule-RuleSet-Version]')[$i];const c=r.innerText.trim().split(/\\s+/);let d=r.nextElementSibling,t='';for(let k=0;k<2&&d&&!d.matches('tr[oaargs*=Rule-RuleSet-Version]');k++){t+=' '+d.innerText;d=d.nextElementSibling}const st=/Unlock and Save/.test(t)?'LOCKED':/Lock and Save/.test(t)?'UNLOCKED':'?';const req=[...new Set(t.match(/[A-Za-z][A-Za-z0-9]*:\\d\\d-\\d\\d-\\d\\d/g)||[])].join(',');return '$RS '+c[0]+' rules='+c[c.length-1]+' '+st+' requires='+req})()"
  done
done
