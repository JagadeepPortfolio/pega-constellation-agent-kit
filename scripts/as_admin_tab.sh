#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_admin_tab.sh "Tab name" "View name" "Data page option text" "Field label|Field label|..."   (PEGA_TAB set; App Studio must be
# showing "Edit landing page: <tabbed page>" of a portal). Adds a tab, creates a Table view on the data page with those columns and
# Editing "Allow edit, delete, create and custom actions" ticked, then Back twice. VIEW="-" + FIELDS = existing view name to place instead.
# Proven steps 2026-11-06 (Admin Portal › Reference Data › Suppliers). Nothing is saved until the portal is saved from Main navigation.
cd "${PEGA_WORKDIR:?source config/pega.env}"; . "$PEGA_KIT_TOOLS"/as-lib.sh >/dev/null 2>&1
TAB="$1"; VIEW="$2"; DP="$3"; FIELDS="$4"; [ -z "$FIELDS" ] && { sed -n 2,5p "$0"; exit 2; }
pega_tab >/dev/null; asframe   # 2026-11-11: App Studio content lives in pxExpress
SW='const walk=(r,fn)=>{fn(r);r.querySelectorAll("*").forEach(x=>x.shadowRoot&&walk(x.shadowRoot,fn))};'
FOC='let a=document.activeElement;while(a&&a.shadowRoot&&a.shadowRoot.activeElement)a=a.shadowRoot.activeElement;'
clk(){ "$B" click "[data-pick=\"$1\"]" >/dev/null 2>&1; "$B" js "(()=>{$SW walk(document,r=>r.querySelectorAll('[data-pick=$1]').forEach(e=>e.removeAttribute('data-pick')));return 1})()" >/dev/null; }
mark(){ "$B" js "(()=>{$SW let p=null;walk(document,r=>r.querySelectorAll('$1').forEach(e=>{const b=e.getBoundingClientRect();if(b.height>0&&($2))p=$3}));if(!p)return 'nf';p.setAttribute('data-pick','$4');return 'ok'})()" | tail -1; }
dlginput(){ "$B" js "(()=>{$SW let f=null;walk(document,r=>r.querySelectorAll('input').forEach(e=>{if(f||e.type=='checkbox'||e.getBoundingClientRect().height==0)return;let p=e;for(let i=0;i<8&&p;i++){p=p.parentElement;if(p&&/Create a new View|New Tab/.test(p.innerText||'')&&(p.innerText||'').length<400){f=e;break}}}));if(!f)return 'nf';f.focus();$FOC return a===f?'focused':'no'})()" | tail -1; }
# 1 new tab
r=$(mark 'a,button' "(e.innerText||'').replace('+','').trim()=='Add'&&b.x>800&&(!p||b.y<p.getBoundingClientRect().y)" e tabadd); [ "$r" = ok ] || { echo "ERR tab Add"; exit 1; }; clk tabadd; sleep 4
r=$(dlginput); [ "$r" = focused ] || { echo "ERR tab name $r"; exit 1; }; "$B" type "$TAB" >/dev/null; sleep 1
mark button "e.innerText.trim()=='Submit'" e sub >/dev/null; clk sub; sleep 5
# 2 open the tab
r=$(mark 'a,button' "(e.innerText||'').trim()=='$TAB'&&b.x>600" e tabn); [ "$r" = ok ] || { echo "ERR open tab"; exit 1; }; clk tabn; sleep 4
# 3 Region A › Add › Views
mark 'a,button' "(e.innerText||'').replace('+','').trim()=='Add'&&b.x>800" e raadd >/dev/null; clk raadd; sleep 4
mark 'li,a,button,[role=menuitem],div' "b.height<60&&(e.innerText||'').trim()=='Views'" "(p||e.closest('[role=menuitem],li,button,a')||e)" views >/dev/null; clk views; sleep 4
if [ "$VIEW" = "-" ]; then
  "$B" click "li[role=option]:has-text(\"$FIELDS\")" >/dev/null 2>&1 || { echo "ERR existing view $FIELDS"; exit 1; }; sleep 2
  mark button "(e.innerText||'').split(String.fromCharCode(10)).join(' ').replace(/ +/g,' ').trim()=='Add 1'" e addv >/dev/null; clk addv; sleep 5
else
  mark 'a,button' "/Create View/.test(e.innerText||'')" e cv >/dev/null; clk cv; sleep 5
  r=$(dlginput); [ "$r" = focused ] || { echo "ERR view name $r"; exit 1; }; "$B" type "$VIEW" >/dev/null; sleep 1
  mark button "e.innerText.trim()=='Submit'" e sub >/dev/null; clk sub; sleep 8
  # data page (React select needs a real select)
  "$B" js "(()=>{$SW let s=null;walk(document,r=>r.querySelectorAll('select').forEach(e=>{if(e.getBoundingClientRect().height>0&&[...e.options].some(o=>o.text=='$DP'))s=s||e}));if(!s)return 'nf';s.setAttribute('data-pick','dpsel');return 'ok'})()" >/dev/null
  "$B" select '[data-pick="dpsel"]' "$DP" >/dev/null 2>&1 || { echo "ERR data page $DP"; exit 1; }; sleep 6
  # columns
  "$B" js "(()=>{$SW let hdr=null;walk(document,r=>r.querySelectorAll('*').forEach(e=>{if(e.getBoundingClientRect().height>0&&e.children.length==0&&(e.innerText||'').trim()=='Columns')hdr=hdr||e}));hdr.scrollIntoView({block:'start'});return 1})()" >/dev/null; sleep 1
  "$B" js "(()=>{$SW let hdr=null;walk(document,r=>r.querySelectorAll('*').forEach(e=>{if(e.getBoundingClientRect().height>0&&e.children.length==0&&(e.innerText||'').trim()=='Columns')hdr=hdr||e}));const hy=hdr.getBoundingClientRect().y;let p=null;walk(document,r=>r.querySelectorAll('a,button').forEach(e=>{const b=e.getBoundingClientRect();if(b.height>0&&(e.innerText||'').replace('+','').trim()=='Add'&&b.y>hy&&(!p||b.y<p.getBoundingClientRect().y))p=e}));p.setAttribute('data-pick','coladd');return 1})()" >/dev/null; clk coladd; sleep 4
  FF="(()=>{$SW let lb=null;walk(document,r=>r.querySelectorAll('[role=listbox]').forEach(e=>{if(e.getBoundingClientRect().height>0)lb=lb||e}));if(!lb)return 'nolist';let p=lb,f=null;for(let i=0;i<10&&p&&!f;i++){p=p.parentElement||(p.getRootNode&&p.getRootNode().host);f=p&&p.querySelector&&[...p.querySelectorAll('input')].find(x=>x.type!='checkbox'&&x.getBoundingClientRect().height>0)}if(!f)return 'nf';f.focus();$FOC return a===f?'focused':'no'})()"
  n=0; IFS='|' read -r -a _parts_lbl <<< "$FIELDS"; for lbl in "${_parts_lbl[@]}"; do
    r=$("$B" js "$FF" | tail -1); [ "$r" = focused ] || { echo "ERR filter $r"; exit 1; }
    "$B" press Meta+a >/dev/null; "$B" type "$lbl" >/dev/null; sleep 2
    r=$("$B" js "(()=>{$SW const T=/\\\\s+(Text \\\\(single line\\\\)|Text \\\\(paragraph\\\\)|Email|User Reference|Picklist|Integer|Boolean|Date & time|Date|Data reference.*|Decimal|Phone)\$/;let p=null;walk(document,r=>r.querySelectorAll('li[role=option]').forEach(e=>{const t=(e.innerText||'').replace(/\\\\s+/g,' ').trim().replace(T,'');if(e.getBoundingClientRect().height>0&&t.toLowerCase()=='$lbl'.toLowerCase())p=p||e}));if(!p)return 'nf';p.setAttribute('data-pick','fopt');return 'ok'})()" | tail -1)
    [ "$r" = ok ] && { clk fopt; n=$((n+1)); sleep 1; } || echo "WARN field not found: $lbl"; done
  mark button "(e.innerText||'').split(String.fromCharCode(10)).join(' ').replace(/ +/g,' ').trim()=='Add $n'" e coladdbtn >/dev/null; clk coladdbtn; sleep 5
  # editing
  "$B" click 'label:has-text("Allow edit, delete, create and custom actions")' >/dev/null 2>&1; sleep 3
  for i in 1 2; do mark 'a,button' "(e.innerText||'').trim()=='Back'" e back >/dev/null; "$B" js "(()=>{$SW walk(document,r=>r.querySelectorAll('[data-pick=back]').forEach(e=>e.scrollIntoView({block:'center'})));return 1})()" >/dev/null; clk back; sleep 4; done
fi
mark 'a,button' "(e.innerText||'').trim()=='Back'" e back >/dev/null && { "$B" js "(()=>{$SW walk(document,r=>r.querySelectorAll('[data-pick=back]').forEach(e=>e.scrollIntoView({block:'center'})));return 1})()" >/dev/null; clk back; sleep 4; }
mjs "window.__from='Tabs';window.__len=300;1" >/dev/null; echo "TABS :: $("$B" eval "$J"/as_deeptext.js 2>&1 | tail -1 | sed 's/Press Space[^|]*|//g' | cut -c1-250)"
