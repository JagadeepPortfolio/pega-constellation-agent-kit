set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dt_lib.sh — helpers to EDIT rows of an open Dev Studio Data Transform (Definition grid). Source it, then set DTF.
# Dev/trial instance only, through the developer's GStack Browser (no authoring plugin, no AI authoring).
# Proven 2026-11-04 on PrepareReturnToRequester (12 rows incl. 3-level nesting), read back with ds_dt_rows.sh.
#   . $PEGA_KIT_TOOLS/ds_dt_lib.sh; DTF=$(dt_frame PrepareReturnToRequester)
#   dt_add  PATH        focus row PATH's Target field, click "Add a row": inserts a sibling right after PATH
#                       (PATH '$l1' → new top-level row 2, existing rows shift down; PATH '$l2$ppyProperties$l1' → child 2.2)
#   dt_when PATH        set Action = When (Pega auto-creates one child Set row PATH.1)
#   dt_set  PATH Name|Value 'JS-STRING'   set a field by its exact name (value + input/change/blur events)
#   dt_acts             print the row tree (1=Set 2=When 2.1=Set …);  dt_dump: every field
#   dt_save             click Save and print the record message line
# Lessons: click+type into this grid is unreliable (typing lands in the focused field when a click misses) → always dt_set.
#          Choosing When adds a child row automatically. Delete a row only via the container holding exactly one Target field.
#          Nested path segment is '$ppyProperties$lN' (C below).
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1
C='$ppyProperties'
# EX(name, tail): exact row match (endsWith alone let path $l1.$l2 hit row 1.1.2 — fixed 2026-11-04)
EXJS='const EX=(nm,t)=>nm.endsWith(t)&&!/\$l\d+\$p$/.test(nm.slice(0,nm.length-t.length));'
dt_frame(){ local f; for f in $(devframe; "$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do
  devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "document.body.innerText.replace(/\\s+/g,' ').includes('ID: $1 ')" | tail -1 | grep -q true && { echo "$f"; return 0; }; done; return 1; }
dt_go(){ devframe; "$B" frame --name "$DTF" >/dev/null; }
dt_add(){ dt_go; "$B" js "(()=>{${EXJS}const e=[...document.querySelectorAll('input')].find(x=>EX(x.name||'','pyProperties$1\$ppyPropertiesName'));if(!e)return 'nofocus';e.focus();e.click();return 'f'})()" >/dev/null; sleep 1
  "$B" js '(()=>{const a=[...document.querySelectorAll("a,button,i,span,img")].filter(x=>x.offsetParent&&(x.title||x.getAttribute("aria-label")||"").trim()==="Add a row");a[a.length-1].click();return 1})()' >/dev/null; sleep 4; }
dt_when(){ dt_go; "$B" js "(()=>{${EXJS}const s=[...document.querySelectorAll('select')].find(x=>EX(x.name,'pyProperties$1\$ppyActionName'));if(!s)return 'nosel';const o=[...s.options].find(o=>o.text.trim()==='When');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" | tail -1; sleep 4; }
# dt_action PATH "<Action text>" : set the Action select of row PATH to any option (Remove, For Each Page In, Otherwise, …). (2026-11-05)
dt_action(){ dt_go; "$B" js "(()=>{${EXJS}const s=[...document.querySelectorAll('select')].find(x=>EX(x.name,'pyProperties$1\$ppyActionName'));if(!s)return 'nosel';const o=[...s.options].find(o=>o.text.trim()==='$2');if(!o)return 'noopt';s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" | tail -1; sleep 4; }
dt_set(){ dt_go; "$B" js "(()=>{${EXJS}const n='pyProperties$1\$ppyProperties$2';const e=[...document.querySelectorAll('input,textarea')].find(x=>EX(x.name||'',n));if(!e)return 'MISSING $1 $2';e.focus();e.value=$3;['input','change','blur'].forEach(t=>e.dispatchEvent(new Event(t,{bubbles:true})));return 'ok'})()" | tail -1; sleep 1; }
dt_acts(){ dt_go; "$B" js '[...document.querySelectorAll("select")].filter(x=>/ActionName$/.test(x.name||"")).map(x=>x.name.replace(/^.*?pyProperties/,"").replace(/\$ppyProperties/g,"").replace(/\$ppyActionName/,"").replace(/\$l/g,".").slice(1)+"="+x.options[x.selectedIndex].text).join(" ")' | tail -1; }
dt_dump(){ dt_go; "$B" js '[...document.querySelectorAll("input,select")].filter(x=>/pyProperties\$l/.test(x.name||"")&&x.type!="hidden"&&!/RichText/.test(x.name)).map(x=>x.name.replace(/^.*?pyProperties/,"P").replace(/\$ppyProperties/g,".")+"="+(x.tagName=="SELECT"?x.options[x.selectedIndex].text:x.value)).join("\n")' | tail -80; }
dt_save(){ dt_go; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.offsetParent);if(!b)return "nosave";b.click();return "saved"})()' | tail -1; sleep 10; dt_go
  "$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const i=t.indexOf("This record has");return i<0?"no record messages":t.slice(i,i+120)})()' | tail -1; }
# dt_del PATH : delete row PATH via its own "Delete this row" (container holding exactly that one Target field)
dt_del(){ dt_go; "$B" js "(()=>{${EXJS}const e=[...document.querySelectorAll('input')].find(x=>EX(x.name||'','pyProperties$1\$ppyPropertiesName'));if(!e)return 'MISSING $1';let d=e;while(d.parentElement&&d.parentElement.querySelectorAll('input[name\$=PropertiesName]').length==1)d=d.parentElement;const b=[...d.querySelectorAll('a,button,i,span,img')].find(x=>x.offsetParent&&(x.title||x.getAttribute('aria-label')||'').trim()==='Delete this row');if(!b)return 'nodel';b.click();return 'deleted'})()" | tail -1; sleep 4; }
# dt_apply PATH DTNAME 'VAL1' ['VAL2' …] : row PATH → Apply Data Transform DTNAME, open "View Data Transform Parameters"
# (icon right of the Target), fill parameter values in order (expressions: pass '"Released"' for a literal), Submit.
# Pass Current Parameter Page stays off. Proven 2026-11-08 (a data transform calling a second one, XML read back).
dt_apply(){ local P="$1" D="$2"; shift 2; dt_action "$P" "Apply Data Transform" >/dev/null; dt_set "$P" Name "\"$D\"" >/dev/null; sleep 3; dt_go
  "$B" js "(()=>{${EXJS}const e=[...document.querySelectorAll('input')].find(x=>EX(x.name||'','pyProperties$P\$ppyPropertiesName'));if(!e)return 'MISSING';e.blur();const r=e.getBoundingClientRect();const a=[...document.querySelectorAll('a')].find(x=>{const b=x.getBoundingClientRect();return b.width>0&&(x.title||'').startsWith('View Data Transform Parameters')&&Math.abs(b.y+b.height/2-(r.y+r.height/2))<15});if(!a)return 'noicon';document.querySelectorAll('[data-pick=dtp]').forEach(x=>x.removeAttribute('data-pick'));a.setAttribute('data-pick','dtp');return 'ok'})()" | tail -1 | grep -q ok || { echo "ERR dt_apply icon $P"; return 1; }
  "$B" click '[data-pick="dtp"]' >/dev/null 2>&1; sleep 4
  local i=1 v js=""; for v in "$@"; do js+="s($i,$(printf %s "$v" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))'));"; i=$((i+1)); done
  "$B" js "(()=>{const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent);if(!d)return 'nodialog';const out=[];const s=(n,v)=>{const e=[...d.querySelectorAll('input')].find(x=>x.name.endsWith('\$ppyParameters\$l'+n+'\$ppyParametersParamValue'));if(!e){out.push('noparam'+n);return}e.focus();e.value=v;['input','change','blur'].forEach(t=>e.dispatchEvent(new Event(t,{bubbles:true})));out.push(n+'='+e.value)};$js const b=[...d.querySelectorAll('button')].find(b=>b.innerText.trim()=='Submit');document.querySelectorAll('[data-pick=psub]').forEach(x=>x.removeAttribute('data-pick'));b.setAttribute('data-pick','psub');return out.join(' ')})()" | tail -1
  "$B" click '[data-pick="psub"]' >/dev/null 2>&1; sleep 4; }
