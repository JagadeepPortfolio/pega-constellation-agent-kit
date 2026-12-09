set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# setag.sh AGNAME ORGROLE MANAGER(yes|no) — set default portal WebPortal and the organization base role on a Blueprint persona access group
. "$(dirname "$0")/pega-lib.sh"; 
AG="$1"; ROLE="$2"; MGR="$3"; KEY="DATA-ADMIN-OPERATOR-ACCESSGROUP $(echo "$AG" | tr a-z A-Z)"
"$B" frame main >/dev/null; _devsub
"$B" js "pega.desktop.openRule('$KEY');1" >/dev/null; sleep 5
F=""; for i in $(seq 1 10); do
  for f in $("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -rV); do "$B" frame main >/dev/null; _devsub; "$B" frame --name "$f" >/dev/null 2>&1 || continue
    "$B" js "(()=>{const t=document.body?document.body.innerText:'';return /Access Group:/.test(t)&&new RegExp('ID:\\\\s*'+'$AG'.replace(/[.*+?^\${}()|[\\]\\\\]/g,'\\\\$&')+'\\\\s','i').test(t)?1:0})()" | tail -1 | grep -q 1 && { F=$f; break; }; done
  [ -n "$F" ] && break; sleep 3; done
[ -z "$F" ] && { echo "ERR noform $AG"; exit 1; }
go(){ "$B" frame main >/dev/null; _devsub; "$B" frame --name "$F" >/dev/null; }
setv(){ go; "$B" click "[name=\"$1\"]" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$2" >/dev/null; sleep 1.5; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1; }
P='$PRH_1$ppyUserPortals$l1$ppyPortalLayout'
setv "$P" "WebPortal"
roles=$(go; "$B" js '[...document.querySelectorAll("input")].filter(i=>/ppyUserRoles\$l\d+$/.test(i.name)).map(i=>i.name+"="+i.value).join("\n")' | tail -n +1)
wm=$(echo "$roles" | grep -i "=PegaRULES:WorkMgr4$" | cut -d= -f1 | head -1)
if [ "$MGR" = "yes" ] || [ -z "$wm" ]; then
  # keep existing roles; put the organization role on the User4 row (or append if none)
  u4=$(echo "$roles" | grep -i "=PegaRULES:User4$" | cut -d= -f1 | head -1)
  [ -n "$u4" ] && setv "$u4" "$ROLE" || echo "WARN no User4 row on $AG; roles: $(echo "$roles" | tr '\n' ' ')"
else
  setv "$wm" "$ROLE"
fi
# re-associate to the app ruleset (Blueprint left the deleted branch ruleset <APP>_Branch_BP-n)
RS="${AG%%:*}"
go; e=$("$B" snapshot -i 2>&1 | grep -E 'link\] "\[Edit\]"' | grep -oE "@e[0-9]+" | head -1); [ -n "$e" ] && { "$B" click "$e" >/dev/null; sleep 2; setv '$PRH_1$ppyRuleSetName' "$RS"; }
go; after=$("$B" js '[...document.querySelectorAll("input")].filter(i=>/ppyUserRoles\$l\d+$|ppyPortalLayout$/.test(i.name)).map(i=>i.value).join(", ")' | tail -1)
s=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Save"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$s" >/dev/null; sleep 5
err=$(go; "$B" js '[...document.querySelectorAll("[class*=error]")].map(e=>(e.innerText||"").trim()).filter(Boolean).slice(0,3).join(" / ")' | tail -1)
echo "DONE $AG :: [$after] ${err:+ERRORS: $err}"
# close the access group tab so Dev Studio's tab limit is not reached
"$B" frame main >/dev/null; _devsub
c=$("$B" snapshot -i 2>&1 | grep -A2 '\[tab\] .*\[selected\]' | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | head -1); [ -n "$c" ] && "$B" click "$c" >/dev/null 2>&1; sleep 1
