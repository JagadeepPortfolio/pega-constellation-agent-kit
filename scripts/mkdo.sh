set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# mkdo.sh "Label" — App Studio: create a local (Pega) data object in the current app, data model Manually
. "$(dirname "$0")/pega-lib.sh"; 
L="$1"
"$B" frame main >/dev/null
"$B" js '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Data");e.click();return 1})()' >/dev/null; sleep 8
n=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "New"' | grep -oE "@e[0-9]+" | head -1); "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>(x.innerText||"").trim()=="New"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 5
"$B" click '[name="$PpyWorkPage$ppyDataTypeDetails$ppyLabel"]' >/dev/null || { echo "ERR nodialog $L"; exit 1; }
"$B" type "$L" >/dev/null; "$B" press Tab >/dev/null; sleep 1
dlg(){ "$B" js "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent).pop();if(!m)return 'nomodal';const b=[...m.querySelectorAll('button')].find(x=>(x.innerText||'').trim()=='$1');if(!b)return 'nobtn';b.click();return 'ok'})()" | tail -1; }
r=$(dlg Next); sleep 6; [ "$r" != ok ] && { echo "ERR next $r $L"; exit 1; }
sys=$("$B" js 'document.querySelector("[name=\"$PpyWorkPage$ppySystemName\"]").value' | tail -1)
r=$(dlg Submit); sleep 20
for i in 1 2 3 4 5 6; do "$B" js 'document.body.innerText' | grep -q "Loading\.\.\." || break; sleep 5; done
t=$("$B" js 'document.body.innerText.replace(/\s+/g," ")' | grep -oE "Data object: [A-Za-z ]+ " | head -1)
echo "DONE $L :: sys=$sys :: $t"
