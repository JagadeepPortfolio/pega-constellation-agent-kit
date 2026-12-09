#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_picklist_check.sh EXPECTFILE — READ-ONLY (2026-11-07): for each line CLASS|PROP|N|A · B · C, open the property in Dev Studio
# by key (openRuleByClassAndName, no header search – that fails while App Studio is in front) and compare its local-list choices.
# Close All before each open (Dev Studio stops opening forms after many tabs). Prints OK / BAD per property. Example: bash $PEGA_KIT_TOOLS/ds_picklist_check.sh $PEGA_KIT_TOOLS/plan/G-picklists.expect
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/as-lib.sh" >/dev/null 2>&1; cp "$D/ds_form_inputs.js" "$J"/
pega_tab >/dev/null; to_devstudio >/dev/null 2>&1; sleep 4
bad=0
closeall(){ devframe; "$B" js '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(a)a.click();return 1})()' >/dev/null; sleep 2
  "$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(m)m.click();return 1})()' >/dev/null; sleep 3; }
while IFS='|' read cls prop n vals; do
  pega_tab >/dev/null; closeall; devframe
  "$B" js "pega.desktop.openRuleByClassAndName('$(printf %s "${cls}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${prop}" | tr "[:lower:]" "[:upper:]")','Rule-Obj-Property');1" >/dev/null; sleep 8; devframe
  F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].filter(f=>(f.title||'').trim().toLowerCase()=='$(printf %s "${prop}" | tr "[:upper:]" "[:lower:]")');return f.length?f[f.length-1].name:'none'})()")
  [ "$F" = none ] && { echo "BAD $cls.$prop: form not found"; bad=$((bad+1)); continue; }
  "$B" frame --name "$F" >/dev/null
  got=$("$B" eval "$J"/ds_form_inputs.js 2>&1 | grep 'ppyPromptTableList\$l[0-9]*\$ppyLocalizedValue' | sed 's/.* = //' | paste -sd'|' - | sed 's/|/ · /g')
  if [ "$got" = "$vals" ]; then echo "OK  $cls.$prop ($n): $got"; else echo "BAD $cls.$prop: expected [$vals] got [$got]"; bad=$((bad+1)); fi
done < "$1"
echo "PICKLISTS: $bad problems"
