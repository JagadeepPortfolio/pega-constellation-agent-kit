set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# mkwq.sh APP UNIT [resume] — create work queue <APP>:<WQ_NAME> (WQ_NAME env, default IntegrationErrors) in PEGA_ORG / PEGA_DIVISION / UNIT,
# work group default@PEGA_ORG. Security/admin record: run only after the human approves.
. "$(dirname "$0")/pega-lib.sh"; PEGA_ORG="${PEGA_ORG:?set PEGA_ORG}"; PEGA_DIVISION="${PEGA_DIVISION:?set PEGA_DIVISION}"; 
APP="$1"; UNIT="$2"; WQ="$APP:${WQ_NAME:-IntegrationErrors}"
dev(){ "$B" frame main >/dev/null; _devsub; }
findf(){ for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -rV); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "document.body.innerText.replace(/\s+/g,' ').indexOf('$1')>=0?1:0" | tail -1 | grep -q 1 && { echo "$f"; return; }; done; }
if [ "$3" != "resume" ]; then
dev; for i in 1 2 3 4; do c=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | head -1); [ -z "$c" ] && break; "$B" click "$c" >/dev/null 2>&1; sleep 1.5; done
dev; c=$("$B" snapshot -i 2>&1 | grep -E 'link\] "Create"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$c" >/dev/null; sleep 2
s=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Organization"' | grep -oE "@e[0-9]+"); "$B" hover "$s" >/dev/null; sleep 2
"$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].filter(x=>(x.innerText||"").trim()=="Work Queue"&&x.offsetParent);e[0].click();return 1})()' >/dev/null; sleep 8
F=$(findf "Create Work Queue"); [ -z "$F" ] && { echo "ERR nocreate $WQ"; exit 1; }
dev; "$B" frame --name "$F" >/dev/null
"$B" click '[name$="pyLabel"]' >/dev/null; "$B" type "Integration errors ($APP)" >/dev/null
"$B" click '[name$="pyWorkBasket"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$WQ" >/dev/null; "$B" press Tab >/dev/null; sleep 1
"$B" js '(()=>{const e=[...document.querySelectorAll("button")].find(x=>/Create and open/.test(x.innerText||""));e.click();return 1})()' >/dev/null; sleep 9
fi
F=""; for i in 1 2 3 4; do F=$(findf "ID: $WQ "); [ -n "$F" ] && break; sleep 3; done; [ -z "$F" ] && { echo "ERR noform $WQ"; exit 1; }
go(){ dev; "$B" frame --name "$F" >/dev/null; }
setv(){ go; "$B" click "[name=\"$1\"]" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$2" >/dev/null; sleep 1.5; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1; }
P='$PpyNewResults$ppy'
setv "${P}Organization" "$PEGA_ORG"; setv "${P}OrgDivision" "$PEGA_DIVISION"; setv "${P}OrgUnit" "$UNIT"; setv "${P}WorkGroup" "default@$PEGA_ORG"
go; if [ "$APP" != "CSMS" ]; then e=$("$B" snapshot -i 2>&1 | grep -E 'link\] "\[Edit\]"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$e" >/dev/null; sleep 2; setv '$PRH_1$ppyRuleSetName' "$APP"; fi
go; s=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Save"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$s" >/dev/null; sleep 5
go; err=$("$B" js '[...document.querySelectorAll("[class*=error]")].map(e=>(e.innerText||"").trim()).filter(Boolean).slice(0,3).join(" / ")' | tail -1)
v=$("$B" js '["Organization","OrgDivision","OrgUnit","WorkGroup"].map(n=>(document.querySelector("[name=\"$PpyNewResults$ppy"+n+"\"]")||{}).value).join("/")' | tail -1)
rs=$("$B" js 'document.body.innerText.replace(/\s+/g," ")' | grep -oE "RS: [A-Za-z0-9_-]+" | head -1)
echo "DONE $WQ :: $v $rs ${err:+ERRORS: $err}"
