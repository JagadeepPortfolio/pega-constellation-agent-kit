set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_checkout_lib.sh — check-out / check-in for Dev Studio rule forms (developer enabled check-out on ALL rulesets, 2026-11-12).
# Source after dsf-lib/as-lib (needs $B, mjs, devframe). Every rule change: co_checkout FRAME → edit → Save → co_checkin FRAME "comment".
co_checkout(){ local F=$1 r; devframe; "$B" frame --name "$F" >/dev/null
  r=$(mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Check out");if(!b)return "no Check out button";b.click();return "checked out"})()')
  echo "checkout: $r"; [ "$r" = "checked out" ] && sleep 8; return 0; }
co_checkin(){ local F=$1 C; C=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$2"); devframe; "$B" frame --name "$F" >/dev/null
  [ "$(mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Check in");if(!b)return 0;b.click();return 1})()')" = 1 ] || { echo "checkin: no Check in button"; return 1; }
  sleep 5; devframe; "$B" frame --name "$F" >/dev/null
  # dialog = the container of the memo textarea ($PpyWorkPage$ppyRulePage$ppyMemo) that also holds a Check in button (proven 2026-11-12)
  echo "checkin: $(mjs "(()=>{const t=[...document.querySelectorAll('textarea,input')].find(x=>x.getClientRects().length&&/ppyMemo\$/.test(x.name||''));if(!t)return 'nomemo';t.focus();t.value=$C;['input','change','blur'].forEach(e=>t.dispatchEvent(new Event(e,{bubbles:true})));let d=t;while(d.parentElement&&![...d.querySelectorAll('button')].some(b=>b.getClientRects().length&&b.innerText.trim()=='Check in'))d=d.parentElement;const b=[...d.querySelectorAll('button')].find(b=>b.getClientRects().length&&b.innerText.trim()=='Check in');document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));b.setAttribute('data-pick','ci');return 'memo set'})()")"
  "$B" click '[data-pick=ci]' >/dev/null 2>&1; sleep 10
  devframe; "$B" frame --name "$F" >/dev/null; local bt; bt=$(mjs '[...document.querySelectorAll("button")].filter(x=>x.getClientRects().length).map(x=>x.innerText.trim()).filter(Boolean).slice(0,6).join(",")')
  echo "buttons after: $bt"; echo "$bt" | grep -q "Check out" && echo "CHECKED IN" || { echo "ERR still checked out"; return 1; }; }
