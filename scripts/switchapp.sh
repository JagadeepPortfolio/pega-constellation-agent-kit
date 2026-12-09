set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# switchapp.sh "<menu label>"  e.g. "Citizen Services Management System (CSMS)" — switch Dev Studio app and return to Dev Studio
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null; _devsub
a=$("$B" snapshot -i 2>&1 | grep -A1 '\[link\] "Dev Studio"' | tail -1 | grep -oE "@e[0-9]+")
"$B" click "$a" >/dev/null; sleep 2
r=$("$B" snapshot -i 2>&1 | grep 'menuitem\] "Switch Application"' | grep -oE "@e[0-9]+"); "$B" hover "$r" >/dev/null; sleep 2
p=$("$B" snapshot -i 2>&1 | grep "menuitemradio\] \"$1\"" | grep -oE "@e[0-9]+"); echo "pick=$p"; "$B" click "$p" >/dev/null; sleep 15
"$B" frame main >/dev/null; t=$("$B" js 'document.title' | tail -1)
if [ "$t" != "Pega Dev Studio" ]; then "$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>/^dev studio/i.test((x.innerText||"").trim()));e.click();return 1})()' >/dev/null; for i in $(seq 1 10); do sleep 4; "$B" frame main >/dev/null; _devsub && "$B" snapshot -i 2>&1 | grep -q '\[tab\] "App"' && break; done; fi
"$B" frame main >/dev/null; "$B" js 'document.title+" | "+location.pathname' | tail -1
