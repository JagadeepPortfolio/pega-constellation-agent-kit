set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# impstart.sh "Data object label" CSVFILE — open App Studio data object > Records > Import, upload CSV, go to mapping step
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null
"$B" js '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Data");e.click();return 1})()' >/dev/null; sleep 8
"$B" js "(()=>{const e=[...document.querySelectorAll('a,button')].find(x=>(x.innerText||'').trim()=='$1'&&x.offsetParent);if(!e)return 'nf';e.click();return 'ok'})()" | tail -1; sleep 10
"$B" js '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(x=>(x.innerText||"").trim()=="Records");t&&t.click();return !!t})()' >/dev/null; sleep 6
"$B" js '(()=>{const e=[...document.querySelectorAll("a,button")].find(x=>(x.innerText||"").trim()=="Import"&&x.offsetParent);e.click();return 1})()' >/dev/null; sleep 12
"$B" upload 'input[type=file][name="$PpyWorkPage$ppyFilePath"]' "$2"; sleep 4
"$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();const b=[...m.querySelectorAll("button")].find(x=>(x.innerText||"").trim()=="Next");b.click();return 1})()' >/dev/null; sleep 8
"$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();return m?(m.innerText.match(/Map fields.{0,10}|Mapped: \d+\s+Skipped: \d+/g)||[]).join(" "):"nomodal"})()' | tail -1
