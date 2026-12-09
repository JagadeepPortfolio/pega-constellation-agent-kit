set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# wizrun.sh FRAME CLASS — user-approved Delete a Class run in an already-open wizard frame (no reference search); returns wizard to start via Back
. "$(dirname "$0")/pega-lib.sh"; F="$1"; C="$2"
go(){ "$B" frame main >/dev/null; _devsub; "$B" frame --name "$F" >/dev/null; }
btn(){ "$B" js "(()=>{const b=[...document.querySelectorAll('button')].find(x=>new RegExp('$1').test(x.innerText||''));if(!b)return 0;b.click();return 1})()" | tail -1; }
go; "$B" click '[name="$PpyWorkPage$ppyClassToDelete"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$C" >/dev/null; "$B" press Tab >/dev/null; sleep 1
btn Next >/dev/null; sleep 12; go
t=$("$B" js 'document.body.innerText' | tr '\n' ' ')
echo "$t" | grep -q "Not a Valid Class" && { echo "ERR invalid $C"; exit 1; }
echo "$t" | grep -q "will delete the classes listed" || { echo "ERR nolist $C"; exit 1; }
LIST=$("$B" js '(()=>{const t=document.body.innerText;const i=t.indexOf("CLASS");return t.slice(i,i+300).replace(/\s+/g," ")})()' | tail -1)
btn Next >/dev/null; sleep 20; go
"$B" js 'document.body.innerText' | grep -q "Deleted Class" && echo "DONE $C :: $LIST" || echo "ERR notdeleted $C"
btn Back >/dev/null; sleep 6; go; btn Back >/dev/null; sleep 6
