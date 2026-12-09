set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# mkrole.sh ROLE DEPENDENT "DESCRIPTION" "USAGE"  — create access role in current branch (Dev Studio Create > Security), set dependency, check in
. "$(dirname "$0")/pega-lib.sh"; 
err(){ "$B" js '[...document.querySelectorAll("[class*=error]")].map(e=>(e.innerText||"").trim()).filter(Boolean).slice(0,3).join(" / ")||"ok"' | tail -1; }
btn(){ "$B" snapshot -i 2>&1 | grep -E "button\] \"$1\"" | grep -oE "@e[0-9]+" | head -1; }
"$B" frame main >/dev/null; _devsub
c=$("$B" snapshot -i 2>&1 | grep -E 'link\] "Create"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$c" >/dev/null; sleep 2
s=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Security"' | grep -oE "@e[0-9]+"); "$B" hover "$s" >/dev/null; sleep 2
"$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].filter(x=>(x.innerText||"").trim()=="Access Role Name"&&x.offsetParent);e[0].click();return 1})()' >/dev/null; sleep 8
F=""; for f in $("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr'); do "$B" frame main >/dev/null; _devsub; "$B" frame --name "$f" >/dev/null 2>&1 || continue; "$B" js 'document.body.innerText' | grep -q "Create Access Role Name" && { F=$f; break; }; done; echo "frame=$F"; [ -z "$F" ] && exit 1
"$B" click '[name$="pyLabel"]' >/dev/null; "$B" type "$1" >/dev/null; "$B" press Tab >/dev/null; sleep 2
e=$("$B" snapshot -i 2>&1 | grep -E 'link\] "Edit"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$e" >/dev/null; sleep 2
"$B" click '[name$="pyTempRefToFocusKey"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$1" >/dev/null; sleep 1
"$B" click $(btn Submit) >/dev/null; sleep 3
echo "identifier: $("$B" js 'document.body.innerText' | grep -A1 Identifier | tail -1)"
"$B" js '(()=>{const e=[...document.querySelectorAll("button")].find(x=>/Create and open/.test(x.innerText||""));e.click();return 1})()' >/dev/null; sleep 10
echo "id: $("$B" js 'document.body.innerText' | grep -A1 '^ID:' | tail -1) rs: $("$B" js 'document.body.innerText' | grep -A1 '^RS:' | tail -1)"
t=$("$B" snapshot -i 2>&1 | grep -E 'tab\] "History"' | grep -oE "@e[0-9]+"); "$B" click "$t" >/dev/null; sleep 3
"$B" click '[name$="pyDescription"]' >/dev/null; "$B" type "$3" >/dev/null
"$B" click '[name$="pyUsage"]' >/dev/null; "$B" type "$4" >/dev/null; "$B" press Tab >/dev/null
"$B" click $(btn Save) >/dev/null; sleep 6; echo "save1: $(err)"
"$B" click $(btn "Check out") >/dev/null 2>&1; sleep 5
t=$("$B" snapshot -i 2>&1 | grep -E 'tab\] "Role"' | grep -oE "@e[0-9]+"); "$B" click "$t" >/dev/null; sleep 3
"$B" click $(btn "Manage dependent roles") >/dev/null; sleep 4
a=$("$B" snapshot -i 2>&1 | grep -E 'link\] "Add dependent role"' | grep -oE "@e[0-9]+"); "$B" click "$a" >/dev/null; sleep 2
N=$("$B" js '[...document.querySelectorAll("input")].filter(i=>i.offsetParent&&/ppyAccessRole$/.test(i.name)).map(i=>i.name).pop()' | tail -1)
"$B" click "[name=\"$N\"]" >/dev/null; "$B" type "$2" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 2
"$B" click $(btn Submit) >/dev/null; sleep 4
"$B" click $(btn Save) >/dev/null; sleep 5; echo "save2: $(err)"
"$B" click $(btn "Manage dependent roles") >/dev/null; sleep 4
echo "deps: $("$B" js '[...document.querySelectorAll("input")].filter(i=>i.offsetParent&&/AccessRole$/.test(i.name)).map(i=>i.value).join(",")' | tail -1)"
"$B" click $(btn Cancel) >/dev/null; sleep 2
"$B" click $(btn "Check in") >/dev/null; sleep 4
cm=$("$B" snapshot -i 2>&1 | grep -E 'textbox\] "Comments' | grep -oE "@e[0-9]+"); "$B" click "$cm" >/dev/null; "$B" type "$1 depends on $2" >/dev/null
ci=$("$B" snapshot -i 2>&1 | grep -E 'button\] "Check in"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ci" >/dev/null; sleep 5
echo "final: $("$B" snapshot -i 2>&1 | grep -oE 'button\] "(Check out|Check in)"' | head -1) $(err)"
