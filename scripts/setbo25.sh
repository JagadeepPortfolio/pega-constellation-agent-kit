set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# setbo25.sh "<app link label prefix>" BUILTON_APP VERSION — current Dev Studio app: open Definition, set built-on (e.g. MyOrgEnterprise 01.01.01), save
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null; _devsub
a=$("$B" snapshot -i 2>&1 | grep -E "\[link\] \"$1" | grep -oE "@e[0-9]+" | head -1); "$B" click "$a" >/dev/null; sleep 2
d=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Definition"' | grep -oE "@e[0-9]+"); "$B" click "$d" >/dev/null; sleep 10
"$B" frame main >/dev/null; _devsub
L=$("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -r)
for f in $L; do "$B" frame main >/dev/null; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js 'document.querySelector("[name$=\"ppyAppName\"]")?1:0' | tail -1 | grep -q 1 && { F=$f; break; }; done
echo "appframe=$F"; echo "$F" > "$S"/appframe
"$B" frame main >/dev/null; "$B" frame --name "$F" >/dev/null
N=$("$B" js 'document.querySelector("[name$=\"ppyAppName\"]").name' | tail -1); V=${N%ppyAppName}ppyAppVersion
echo "before: $("$B" js "document.querySelector('[name=\"$N\"]').value+' '+document.querySelector('[name=\"$V\"]').value" | tail -1)"
"$B" click "[name=\"$N\"]" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "${2:?built-on application}" >/dev/null; sleep 2; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1.5
"$B" click "[name=\"$V\"]" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "${3:?built-on version}" >/dev/null; sleep 2; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1.5
echo "set: $("$B" js "document.querySelector('[name=\"$N\"]').value+' '+document.querySelector('[name=\"$V\"]').value" | tail -1)"
r=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Save"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null; sleep 8
"$B" eval "$S"/bt.js | grep -iE "error|invalid|cannot|not valid" | head -3
