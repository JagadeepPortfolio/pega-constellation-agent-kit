set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# optprop.sh "<property pzInsKey>" — Optimize for reporting (expose column) on every eligible reference class of the organization (PEGA_ORG)
. "$(dirname "$0")/pega-lib.sh"; 
K="$1"; P=$(echo "$K" | awk '{print $3}')
dev(){ "$B" frame main >/dev/null; _devsub; }
dev; for i in 1 2 3 4 5; do c=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | head -1); [ -z "$c" ] && break; "$B" click "$c" >/dev/null 2>&1; sleep 1.5; done
dev; "$B" js "pega.desktop.openRule('$K');1" >/dev/null; sleep 7
F=$(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | head -1); dev; "$B" frame --name "$F" >/dev/null 2>&1 || { echo "ERR noform $K"; exit 1; }
a=$("$B" snapshot -i 2>&1 | grep -E 'button\] "Actions"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$a" >/dev/null; sleep 2
"$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>(x.innerText||"").trim()=="Optimize for reporting"&&x.offsetParent);if(!e)return 0;e.click();return 1})()' | tail -1 | grep -q 1 || { echo "ERR nomenu $K"; exit 1; }
W=""; for i in 1 2 3 4 5; do sleep 4; for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr'); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue; "$B" js "document.body.innerText.trim().startsWith('Property Optimization')?1:0" | tail -1 | grep -q 1 && { W=$f; break; }; done; [ -n "$W" ] && break; done
[ -z "$W" ] && { echo "ERR nowizard $K"; exit 1; }
go(){ dev; "$B" frame --name "$W" >/dev/null; }
go; msg=$("$B" js 'document.body.innerText.replace(/\s+/g," ")' | grep -oE "exposed as a [A-Z]+(\([0-9]+\))? column" | head -1)
cls=$("$B" js 'document.body.innerText.replace(/\s+/g," ")' | grep -oE "${PEGA_ORG:?set PEGA_ORG}-[A-Za-z-]+\([0-9]+\)" | tr '\n' ' ')
"$B" js '(()=>{const c=[...document.querySelectorAll("input[type=checkbox]")].filter(i=>i.offsetParent);c.forEach(i=>{if(!i.checked)i.click()});return c.length})()' >/dev/null
nx(){ go; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>/Next/.test(x.innerText||"")&&x.offsetParent);if(!b)return 0;b.click();return 1})()' | tail -1; }
[ "$(nx)" = 1 ] || { echo "ERR nonext1 $P :: $(go; "$B" js 'document.body.innerText.replace(/\s+/g," ").slice(0,300)' | tail -1)"; exit 1; }; sleep 8
[ "$(nx)" = 1 ] || { echo "ERR nonext2 $P"; exit 1; }
for i in $(seq 1 25); do sleep 6; go; t=$("$B" js 'document.body.innerText.replace(/\s+/g," ")' | tail -1); echo "$t" | grep -qiE "successful|fail|error" && break; done
res=$(echo "$t" | grep -oE "Optimization [a-z]+ for the following classes[^<]*" | head -1 | cut -c1-160)
go; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>/Finish/.test(x.innerText||"")&&x.offsetParent);b&&b.click();return 1})()' >/dev/null; sleep 2
echo "DONE $P :: $msg :: $cls :: $res"
