set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# mkop.sh OPID "LABEL" ACCESSGROUP UNIT WORKQUEUE(-) — P3.04 create one test operator (user-approved standard password)
. "$(dirname "$0")/pega-lib.sh"; PEGA_ORG="${PEGA_ORG:?set PEGA_ORG}"; PEGA_DIVISION="${PEGA_DIVISION:?set PEGA_DIVISION}"; 
OP="$1"; LBL="$2"; AG="$3"; UNIT="$4"; WQ="$5"; PW="${PEGA_TEST_PASSWORD:?set PEGA_TEST_PASSWORD (user-approved test password)}"
dev(){ "$B" frame main >/dev/null; _devsub; }
if [ "$6" != "resume" ]; then
dev; c=$("$B" snapshot -i 2>&1 | grep -E 'link\] "Create"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$c" >/dev/null; sleep 2
s=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Organization"' | grep -oE "@e[0-9]+"); "$B" hover "$s" >/dev/null; sleep 2
"$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].filter(x=>(x.innerText||"").trim()=="Operator ID"&&x.offsetParent);if(!e.length)return 0;e[0].click();return 1})()' >/dev/null; sleep 8
F=""; for i in 1 2 3 4; do for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -rV); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js 'document.body.innerText' | grep -q "Create Operator" && { F=$f; break; }; done; [ -n "$F" ] && break; sleep 3; done
[ -z "$F" ] && { echo "ERR nocreate $OP"; exit 1; }
go(){ dev; "$B" frame --name "$F" >/dev/null; }
setv(){ go; "$B" click "[name=\"$1\"]" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$2" >/dev/null; sleep 1.5; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1; }
go; "$B" click '[name$="pyLabel"]' >/dev/null; "$B" type "$LBL" >/dev/null
"$B" click '[name$="pyUserIdentifier"]' >/dev/null; "$B" type "$OP" >/dev/null; "$B" press Tab >/dev/null; sleep 1
"$B" js '(()=>{const e=[...document.querySelectorAll("button")].find(x=>/Create and open/.test(x.innerText||""));e.click();return 1})()' >/dev/null; sleep 9
fi
# the operator form opens in a (possibly new) gadget frame
F=""; for i in 1 2 3 4 5; do for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -rV); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "(()=>{const t=document.body?document.body.innerText:'';return /Operator ID/.test(t)&&t.replace(/\\s+/g,' ').indexOf('ID: $OP ')>=0?1:0})()" | tail -1 | grep -q 1 && { F=$f; break; }; done; [ -n "$F" ] && break; sleep 3; done
[ -z "$F" ] && { echo "ERR noform $OP"; exit 1; }
go(){ dev; "$B" frame --name "$F" >/dev/null; }
setv(){ go; "$B" click "[name=\"$1\"]" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$2" >/dev/null; sleep 1.5; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1; }
P='$PpyNewResults$ppy'
tab(){ go; "$B" js "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(x=>(x.innerText||'').trim()=='$1');t&&t.click();return 1})()" >/dev/null; sleep 2; }
tab Profile
setv "${P}accessgroups_opid\$l1\$ppyLabel" "$AG"
go; "$B" js '(()=>{const r=document.querySelector("input[type=radio][name=\"$PpyNewResults$ppyaccessgroups_opid$l$ppyRadioButtonAG\"]");if(!r)return 0;r.click();return 1})()' >/dev/null
tab Work
# organisation
go; u=$("$B" js '(()=>{const b=[...document.querySelectorAll("button,a")].find(x=>(x.innerText||"").trim()=="Update"&&x.offsetParent);if(!b)return 0;b.click();return 1})()' | tail -1); sleep 3
setv "${P}Organization" "$PEGA_ORG"; setv "${P}OrgDivision" "$PEGA_DIVISION"; setv "${P}OrgUnit" "$UNIT"
go; "$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();if(!m)return 0;const b=[...m.querySelectorAll("button")].find(x=>(x.innerText||"").trim()=="Submit");b&&b.click();return 1})()' >/dev/null; sleep 3
setv "${P}WorkGroupList\$l1\$ppyWorkGroupName" "default@$PEGA_ORG"
[ "$WQ" != "-" ] && setv "${P}WorkBasketList\$l1\$ppyWorkBasketName" "$WQ"
tab Security
go; "$B" js '["AllowRuleCheckOut","ChangePasswordOnNextLogin","OperatorIsDeactivated"].map(n=>{const c=document.querySelector("input[type=checkbox][name=\"$PpyNewResults$ppy"+n+"\"]");if(c&&c.checked)c.click();return 1})' >/dev/null
"$B" click '[name="pzAccessSettings_pyNewResults_1"]' >/dev/null; sleep 3
for n in PwdNew PwdConfirmText; do "$B" click "[name=\"${P}$n\"]" >/dev/null; "$B" type "$PW" >/dev/null; done; "$B" press Tab >/dev/null
"$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();if(!m)return 0;const b=[...m.querySelectorAll("button")].find(x=>(x.innerText||"").trim()=="Submit");b.click();return 1})()' >/dev/null; sleep 3
go; s=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Save"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$s" >/dev/null; sleep 5
go; err=$("$B" js '[...document.querySelectorAll("[class*=error]")].map(e=>(e.innerText||"").trim()).filter(Boolean).slice(0,3).join(" / ")' | tail -1)
tab Work; org=$("$B" js 'document.body.innerText.replace(/\s+/g," ")' | grep -oE "Organizational unit [A-Za-z0-9_ /-]+ Update" | head -1)
vals=$("$B" js '[...document.querySelectorAll("input")].filter(i=>/accessgroups_opid\$l1\$ppyLabel$|ppyRadioButtonAG$|WorkGroupName$|WorkBasketName$/.test(i.name)&&(i.type!="radio"||i.checked)).map(i=>i.value||(i.checked?"default":"")).join(",")' | tail -1)
echo "DONE $OP :: org=$org [$vals] ${err:+ERRORS: $err}"
[ -n "$err" ] && exit 2
dev; c=$("$B" snapshot -i 2>&1 | grep -A2 '\[tab\] .*\[selected\]' | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | head -1); [ -n "$c" ] && "$B" click "$c" >/dev/null 2>&1; sleep 1
