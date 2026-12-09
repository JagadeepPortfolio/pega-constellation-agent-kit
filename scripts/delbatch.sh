set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# delbatch.sh KEYFILE LOGFILE "REASON" — user-approved batch deletion (option 1); reloads Dev Studio every 15 rules
. "$(dirname "$0")/pega-lib.sh"; 
: > "$2"; n=0
reload(){ "$B" tab "${PEGA_TAB:?set PEGA_TAB=<your own Dev Studio tab id>}" >/dev/null; "$B" frame main >/dev/null; _devsub
  for i in $(seq 1 40); do c=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | tail -1); [ -z "$c" ] && break
    "$B" click "$c" >/dev/null 2>&1; sleep 1.5; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].filter(x=>x.offsetParent&&/^(Discard|OK|Close)$/.test((x.innerText||"").trim()));if(b.length){b[0].click();return 1}return 0})()' >/dev/null 2>&1; done; }
reload
while IFS= read -r k; do
  [ -z "$k" ] && continue
  bash "$S"/delrule.sh "$k" "$3" 2>/dev/null | grep -E '^(DONE|ERR)' >> "$2"
  n=$((n+1)); [ $((n % 15)) -eq 0 ] && reload
done < "$1"
echo FINISHED >> "$2"
