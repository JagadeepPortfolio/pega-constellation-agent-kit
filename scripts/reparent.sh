set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# reparent.sh CLASSKEYNAME NEWPARENT  — open class rule in Dev Studio, set directed parent, save
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null; _devsub
"$B" js "pega.desktop.openRule('RULE-OBJ-CLASS $1');1" >/dev/null; sleep 10
F=""; L=$("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -r)
for f in $L; do "$B" frame main >/dev/null; _devsub; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "(()=>{const i=document.querySelector('[name\$=\"ppyClassName\"]')||document.querySelector('[name\$=\"ppyDerivesFrom\"]');return document.body.innerText.toUpperCase().includes('$1')&&document.querySelector('[name\$=\"ppyDerivesFrom\"]')?1:0})()" | tail -1 | grep -q 1 && { F=$f; break; }; done
echo "frame=$F"; [ -z "$F" ] && exit 1
N='[name$="ppyDerivesFrom"]'
echo "before=$("$B" js "document.querySelector('$N').value" | tail -1)"
"$B" click "$N" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$2" >/dev/null; sleep 2; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 2
echo "set=$("$B" js "document.querySelector('$N').value" | tail -1)"
r=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Save"' | grep -oE "@e[0-9]+" | head -1); echo "save=$r"; "$B" click "$r" >/dev/null; sleep 8
"$B" frame main >/dev/null; _devsub; "$B" frame --name "$F" >/dev/null
"$B" eval "$S"/bt.js | grep -iE "error|invalid|cannot|not valid|warning|saved" | head -5
echo "after=$("$B" js "document.querySelector('$N')?document.querySelector('$N').value:'(no field)'" | tail -1)"
