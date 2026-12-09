set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# usage: merge25.sh APPNODE BRANCH   -> opens the merge wizard and prints targets (does not click Merge)
. "$(dirname "$0")/pega-lib.sh"; 
APP=$1; BR=$2
"$B" frame main >/dev/null
if [ "$("$B" js 'document.title' | tail -1)" != "Pega Dev Studio" ]; then
  "$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>/^dev studio/i.test((x.innerText||"").trim()));e.click();return 1})()' >/dev/null
  for i in $(seq 1 10); do sleep 4; "$B" frame main >/dev/null; _devsub && "$B" snapshot -i 2>&1 | grep -q '\[tab\] "App"' && break; done
fi
bash "$S"/clicktab.sh Developer tab App >/dev/null; sleep 3
bash "$S"/clicktab.sh Developer tab Branches >/dev/null; sleep 4
"$B" frame main >/dev/null; _devsub
if ! "$B" snapshot -i 2>&1 | grep -q "\[link\] \"$BR\""; then
  r=$("$B" snapshot -i 2>&1 | grep -B1 "\[link\] \"$APP\"" | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null 2>&1; sleep 3
fi
r=$("$B" snapshot -i 2>&1 | grep -E "\[link\] \"$BR\"" | grep -oE "@e[0-9]+" | head -1); echo "branch=$r"; "$B" click "$r" >/dev/null; sleep 8
"$B" frame main >/dev/null; _devsub
F=$("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | tail -1); echo "branchframe=$F"
for i in $(seq 1 8); do "$B" frame main >/dev/null; "$B" frame --name "$F" >/dev/null; a=$("$B" snapshot -i 2>&1 | grep -E '"Actions"' | grep -oE "@e[0-9]+" | head -1); [ -n "$a" ] && break; sleep 3; done
"$B" click "$a" >/dev/null; sleep 2
m=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Merge"' | grep -oE "@e[0-9]+"); "$B" click "$m" >/dev/null; sleep 8
p=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Proceed"' | grep -oE "@e[0-9]+"); "$B" click "$p" >/dev/null; sleep 12
"$B" frame main >/dev/null; _devsub
L=$("$B" eval "$S"/ifn.js | grep -oE "PegaGadget[0-9]+Ifr" | sort -r); for f in $L; do
  "$B" frame main >/dev/null; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  t=$("$B" eval "$S"/bt.js 2>/dev/null)
  if echo "$t" | grep -q "Merge Branches"; then echo "$f" > "$S"/mframe; echo "mergeframe=$f"; echo "$t" | grep -vE '^\s*$' | sed -n 1,60p | grep -E "Source ruleset|^[A-Z]+$|candidates|conflict|warning|checked out" ; "$B" eval "$S"/selall.js | grep -E '"name"|"v"|opts' -A3 | grep -vE '^\s*\]' ; break; fi
done
