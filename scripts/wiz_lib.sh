set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# wiz_lib.sh – drive the Dev Studio Import wizard in the active tab (2026-11-14). Source after as-lib.sh.
# wiz_frame: name of the visible gadget frame holding "Import wizard"; wiz_text: screen text; wiz_btn LABEL: real-click a visible button.
wiz_frame(){ devframe; "$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)&&f.offsetParent).map(f=>{let t="";try{t=f.contentDocument.body.innerText}catch(e){};return /Import|Wizard/i.test(t)?f.name:""}).filter(Boolean)[0]||""' | tail -1; }
wiz_text(){ local F=$(wiz_frame); devframe; "$B" frame --name "$F" >/dev/null; "$B" js 'document.body.innerText.replace(/[ \t]+/g," ").replace(/\n\s*\n+/g,"\n").slice(0,'"${1:-2500}"')' | tail -n +1; }
wiz_btn(){ local F=$(wiz_frame); devframe; "$B" frame --name "$F" >/dev/null
  local r=$("$B" js "(()=>{document.querySelectorAll('[data-pick]').forEach(x=>x.removeAttribute('data-pick'));const b=[...document.querySelectorAll('button,input[type=button]')].filter(x=>x.getClientRects().length&&(x.innerText||x.value||'').trim()==='$1');if(!b.length)return 'nobtn';b[b.length-1].setAttribute('data-pick','wb');return 'ok'})()" | tail -1)
  [ "$r" = ok ] && "$B" click '[data-pick=wb]' >/dev/null 2>&1; echo "btn $1: $r"; }
