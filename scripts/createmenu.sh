set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# createmenu.sh "CATEGORY" "ITEM" — open Dev Studio Create → CATEGORY → ITEM (e.g. "Security" "Access of Role to Object", "SysAdmin" "Settings").
# With ITEM = "?" it only lists the submenu items. Uses the fresh-menu + tagged real-pointer hover that works on '25 (see aro.sh notes).
if [ -f "$(dirname "$0")/pega-lib.sh" ]; then . "$(dirname "$0")/pega-lib.sh"; else . "$KIT_ROOT"/scripts/pega-lib.sh; fi
CAT="$1"; ITEM="$2"
hov='const t=e.querySelector("a,span")||e;["pointerover","pointerenter","mouseover","mouseenter","mousemove"].forEach(n=>t.dispatchEvent(new MouseEvent(n,{bubbles:true})))'
ok=""; for i in 1 2 3; do
  devframe; "$B" press Escape >/dev/null; "$B" press Escape >/dev/null; sleep 1
  r=$("$B" snapshot -i 2>&1 | grep -E '\[link\] "Create"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null; sleep 2
  "$B" js "(()=>{document.querySelectorAll('#cmCat').forEach(x=>x.removeAttribute('id'));const e=[...document.querySelectorAll('[role=menuitem]')].find(x=>(x.innerText||'').trim().split('\n')[0]==='$CAT'&&x.offsetParent);if(!e)return 'nocat';e.id='cmCat';return 'tag'})()" >/dev/null
  "$B" hover '#cmCat' >/dev/null 2>&1; sleep 1
  "$B" js "(()=>{const e=document.getElementById('cmCat');if(!e)return 'nocat';$hov;return 'hov'})()" >/dev/null; sleep 2
  n=$("$B" js "(()=>{const c=document.getElementById('cmCat');const m=c&&c.parentElement&&c.parentElement.querySelector('[role=menu],ul');return m?[...m.querySelectorAll('[role=menuitem]')].filter(x=>x.offsetParent).length:0})()" | tail -1)
  [ "${n:-0}" -gt 0 ] && { ok=1; break; }; done
[ -z "$ok" ] && { echo "FAIL: Create → $CAT submenu did not open"; exit 1; }
if [ "$ITEM" = "?" ]; then
  "$B" js "(()=>{const c=document.getElementById('cmCat');const m=c.parentElement.querySelector('[role=menu],ul');return [...m.querySelectorAll('[role=menuitem]')].filter(x=>x.offsetParent).map(x=>x.innerText.trim()).join(' | ')})()" | tail -1; exit 0; fi
"$B" js "(()=>{const c=document.getElementById('cmCat');const m=c.parentElement.querySelector('[role=menu],ul');const e=[...m.querySelectorAll('[role=menuitem]')].find(x=>(x.innerText||'').trim()==='$ITEM'&&x.offsetParent);if(!e)return 'noitem';(e.querySelector('a')||e).click();return 'clk'})()" | tail -1 | grep -q clk || { echo "FAIL: item '$ITEM' not found under $CAT"; exit 1; }
sleep 8; echo "opened: Create → $CAT → $ITEM"
