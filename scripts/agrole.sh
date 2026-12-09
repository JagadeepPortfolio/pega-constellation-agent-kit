set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# agrole.sh AGNAME NEWROLE OLDROLE — replace the organization base role row on a persona access group with the persona role
. "$(dirname "$0")/pega-lib.sh"; 
AG="$1"; NEW="$2"; OLD="$3"; KEY="DATA-ADMIN-OPERATOR-ACCESSGROUP $(echo "$AG" | tr a-z A-Z)"
dev(){ "$B" frame main >/dev/null; _devsub; }
dev; for i in 1 2 3 4; do c=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | head -1); [ -z "$c" ] && break; "$B" click "$c" >/dev/null 2>&1; sleep 1.5; done
dev; "$B" js "pega.desktop.openRule('$KEY');1" >/dev/null; sleep 6
F=""; for i in 1 2 3 4; do for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr'); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "document.body.innerText.replace(/\s+/g,' ').indexOf('ID: $AG ')>=0?1:0" | tail -1 | grep -q 1 && { F=$f; break; }; done; [ -n "$F" ] && break; sleep 3; done
[ -z "$F" ] && { echo "ERR noform $AG"; exit 1; }
go(){ dev; "$B" frame --name "$F" >/dev/null; }
go; n=$("$B" js "[...document.querySelectorAll('input')].filter(i=>/ppyUserRoles\\\$l\\d+\$/.test(i.name)&&i.value=='$OLD').map(i=>i.name)[0]||''" | tail -1)
if [ -z "$n" ]; then have=$("$B" js '[...document.querySelectorAll("input")].filter(i=>/ppyUserRoles\$l\d+$/.test(i.name)).map(i=>i.value).join(",")' | tail -1); echo "$have" | grep -q "$NEW" && { echo "SKIP $AG already [$have]"; exit 0; }; echo "ERR norow $OLD on $AG [$have]"; exit 1; fi
go; "$B" click "[name=\"$n\"]" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$NEW" >/dev/null; sleep 2; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1.5
go; s=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Save"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$s" >/dev/null; sleep 5
go; err=$("$B" js '[...document.querySelectorAll("[class*=error]")].map(e=>(e.innerText||"").trim()).filter(Boolean).slice(0,3).join(" / ")' | tail -1)
roles=$("$B" js '[...document.querySelectorAll("input")].filter(i=>/ppyUserRoles\$l\d+$/.test(i.name)).map(i=>i.value).join(",")' | tail -1)
echo "DONE $AG :: [$roles] ${err:+ERRORS: $err}"
