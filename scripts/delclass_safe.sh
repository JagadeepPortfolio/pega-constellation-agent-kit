set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# delclass_safe.sh CLASSNAME - project copy of the skill's delclass.sh (no fixed tab). Aborts unless the wizard's delete list
# contains only CLASSNAME (or History-CLASSNAME). Needs the user's approval for each class.
. "$KIT_ROOT"/scripts/pega-lib.sh
C="$1"
wiz(){ for f in $("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr'); do "$B" frame main >/dev/null; _devsub; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js 'document.body?document.body.innerText:""' | grep -q "Select a Class to Delete" && { echo "$f"; return; }; done; }
next(){ "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>/Next/.test(x.innerText||""));if(!b)return 0;b.click();return 1})()' | tail -1; }
F=$(wiz)
if [ -n "$F" ]; then "$B" frame main >/dev/null; _devsub; "$B" frame --name "$F" >/dev/null
  "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>(x.innerText||"").trim()=="Cancel"&&x.offsetParent);b&&b.click();return 1})()' >/dev/null; sleep 4; fi
# open wizard from System: Refactor landing page
"$B" frame main >/dev/null; _devsub
c=$("$B" snapshot -i 2>&1 | grep '"Configure"' | grep -oE "@e[0-9]+"); "$B" click "$c" >/dev/null; sleep 2
s=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "System"' | grep -oE "@e[0-9]+"); "$B" hover "$s" >/dev/null; sleep 2
r=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Refactor"' | grep -oE "@e[0-9]+"); "$B" hover "$r" >/dev/null; sleep 2
"$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].filter(x=>(x.innerText||"").trim()=="Classes"&&x.offsetParent);e[0].click();return 1})()' >/dev/null; sleep 8
for f in $("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr'); do "$B" frame main >/dev/null; _devsub; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js '(()=>{const e=[...document.querySelectorAll("a")].find(x=>(x.innerText||"").trim()=="Delete a Class"&&x.offsetParent);if(!e)return 0;e.click();return 1})()' | tail -1 | grep -q 1 && break; done
F=""; for i in $(seq 1 8); do sleep 4; F=$(wiz); [ -n "$F" ] && break; done; [ -z "$F" ] && { echo "ERR nowizard $C"; exit 1; }
"$B" frame main >/dev/null; _devsub; "$B" frame --name "$F" >/dev/null
"$B" click '[name="$PpyWorkPage$ppyClassToDelete"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$C" >/dev/null; "$B" press Tab >/dev/null; sleep 1
next >/dev/null; sleep 12
t=$("$B" js 'document.body.innerText' | tr '\n' ' ')
echo "$t" | grep -q "Not a Valid Class" && { echo "ERR invalid $C"; exit 1; }
echo "$t" | grep -q "WARNING: Pressing 'Next' will delete" || { echo "ERR nolist $C :: $(echo "$t" | cut -c1-200)"; exit 1; }
LIST=$("$B" js '(()=>{const t=document.body.innerText;const i=t.indexOf("CLASS");return t.slice(i,i+400).replace(/\s+/g," ")})()' | tail -1)
echo "WIZARD LIST: $LIST"
ALLC=$(printf '%s' "$LIST" | grep -oE '(History-)?[A-Z][A-Za-z0-9]*(-[A-Za-z0-9]+)+' | sort -u)
[ -n "$ALLC" ] || { echo "ABORT: could not read the delete list"; exit 1; }
for c in $ALLC; do case "$c" in "$C"|"History-$C") ;; *) echo "ABORT: wizard would also delete $c"; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>(x.innerText||"").trim()=="Cancel"&&x.offsetParent);b&&b.click();return 1})()' >/dev/null; exit 1;; esac; done
next >/dev/null; sleep 20
t=$("$B" js 'document.body.innerText' | tr '\n' ' ')
echo "$t" | grep -q "Deleted Class" && echo "DONE $C :: $LIST" || echo "ERR notdeleted $C :: $(echo "$t" | cut -c1-200)"
