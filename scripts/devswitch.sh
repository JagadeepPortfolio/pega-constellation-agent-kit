set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# devswitch.sh "<exact app label>"  e.g. "MyOrg Enterprise", "My Application (MyApp)"
# Switch the Dev Studio application (2026-10-22 method): Application menu → hover "Switch Application" (tagged, real pointer) →
# click the app's span.menu-item-title (the app entries are NOT role=menuitem). The switch lands in App Studio, so go back to Dev Studio.
# Do NOT navigate to /prweb/app/<alias>/ instead: each alias path has its own session and shows a login page.
. "$KIT_ROOT"/scripts/pega-lib.sh
APP="$1"; [ -z "$APP" ] && { echo 'usage: devswitch.sh "<app label>"'; exit 2; }
hov='const t=e.querySelector("a,span")||e;["pointerover","pointerenter","mouseover","mouseenter","mousemove"].forEach(n=>t.dispatchEvent(new MouseEvent(n,{bubbles:true})))'
devframe; "$B" press Escape >/dev/null; "$B" press Escape >/dev/null; sleep 1
r=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Application menu"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null; sleep 2
"$B" js '(()=>{document.querySelectorAll("#swApp").forEach(x=>x.removeAttribute("id"));const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>(x.innerText||"").trim().split("\n")[0]==="Switch Application"&&x.offsetParent);if(!e)return "none";e.id="swApp";return 1})()' >/dev/null
"$B" hover '#swApp' >/dev/null 2>&1; sleep 1; "$B" js "(()=>{const e=document.getElementById('swApp');if(!e)return 0;$hov;return 1})()" >/dev/null; sleep 3
res=$("$B" js "(()=>{const s=[...document.querySelectorAll('span.menu-item-title')].find(x=>x.offsetParent&&x.textContent.trim()==='$APP');if(!s)return 'noapp: '+[...document.querySelectorAll('span.menu-item-title')].filter(x=>x.offsetParent).map(x=>x.textContent.trim()).join(' | ');(s.closest('a')||s).click();return 'clk'})()" | tail -1)
[ "$res" != clk ] && { echo "FAIL $res"; exit 1; }
sleep 15; studio "DEV STUDIO" >/dev/null; sleep 2
devframe; echo "now: $("$B" js "(()=>{const a=[...document.querySelectorAll('a')].find(x=>x.offsetParent&&x.innerText.trim()==='$APP');return a?a.innerText.trim():'unknown'})()" | tail -1)"
