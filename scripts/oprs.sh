set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# oprs.sh OPID RULESET — retag an operator record to its app ruleset (packaging fix)
. "$(dirname "$0")/pega-lib.sh"; 
OP="$1"; RS="$2"; K="DATA-ADMIN-OPERATOR-ID $(echo "$OP" | tr a-z A-Z)"
dev(){ "$B" frame main >/dev/null; _devsub; }
if [ "$3" != "open" ]; then
dev; for i in 1 2 3 4; do c=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | head -1); [ -z "$c" ] && break; "$B" click "$c" >/dev/null 2>&1; sleep 1.5; done
dev; "$B" js "pega.desktop.openRule('$K');1" >/dev/null; sleep 6
fi
F=""; for i in 1 2 3 4; do for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr'); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "document.body.innerText.replace(/\s+/g,' ').indexOf('ID: $OP ')>=0?1:0" | tail -1 | grep -q 1 && { F=$f; break; }; done; [ -n "$F" ] && break; sleep 3; done
[ -z "$F" ] && { echo "ERR noform $OP"; exit 1; }
go(){ dev; "$B" frame --name "$F" >/dev/null; }
go; if ! "$B" js 'document.querySelector("[name=\"$PRH_1$ppyRuleSetName\"]")&&document.querySelector("[name=\"$PRH_1$ppyRuleSetName\"]").offsetParent?1:0' | tail -1 | grep -q 1; then
  e=$("$B" snapshot -i 2>&1 | grep -E 'link\] "\[Edit\]"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$e" >/dev/null; sleep 2; fi
go; "$B" click '[name="$PRH_1$ppyRuleSetName"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$RS" >/dev/null; sleep 1.5; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1
go; s=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Save"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$s" >/dev/null; sleep 5
go; err=$("$B" js '[...document.querySelectorAll("[class*=error]")].map(e=>(e.innerText||"").trim()).filter(Boolean).slice(0,3).join(" / ")' | tail -1)
rs=$("$B" js 'document.body.innerText.replace(/\s+/g," ")' | grep -oE "RS: [A-Za-z0-9_-]+" | head -1)
echo "DONE $OP :: $rs ${err:+ERRORS: $err}"
