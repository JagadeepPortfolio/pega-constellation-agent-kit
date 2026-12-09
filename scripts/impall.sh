set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# impall.sh "Data object label" CSVFILE — App Studio import, Add only, auto-mapped fields
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null
dlg(){ "$B" js "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent).pop();if(!m)return 'nomodal';const b=[...m.querySelectorAll('button')].find(x=>(x.innerText||'').trim()=='$1');if(!b)return 'nobtn';b.click();return 'ok'})()" | tail -1; }
txt(){ "$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();return m?m.innerText.replace(/\s+/g," "):"nomodal"})()' | tail -1; }
"$B" js '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Data");e.click();return 1})()' >/dev/null; sleep 8
"$B" click 'input[placeholder^="Search Data Objects"]' >/dev/null 2>&1; "$B" type "$1" >/dev/null 2>&1; "$B" press Enter >/dev/null 2>&1; sleep 6
"$B" js "(()=>{const e=[...document.querySelectorAll('a,button')].find(x=>(x.innerText||'').trim()=='$1'&&x.offsetParent);if(!e)return 'nf';e.click();return 'ok'})()" | tail -1 | grep -q ok || { echo "ERR noobject $1"; exit 1; }; sleep 10
"$B" js '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(x=>(x.innerText||"").trim()=="Records");t&&t.click();return !!t})()' >/dev/null; sleep 6
"$B" js '(()=>{const e=[...document.querySelectorAll("a,button")].find(x=>(x.innerText||"").trim()=="Import"&&x.offsetParent);e.click();return 1})()' >/dev/null; sleep 12
"$B" upload 'input[type=file][name="$PpyWorkPage$ppyFilePath"]' "$2" >/dev/null; sleep 4
"$B" select 'select[name="$PpyWorkPage$ppyImportPurpose"]' AddOnly >/dev/null; sleep 3
dlg Next >/dev/null; sleep 10
map=$(txt | grep -oE "Mapped: [0-9]+ Skipped: [0-9]+"); tg=$("$B" js '[...document.querySelectorAll("input")].filter(i=>/ppyFieldMappings\$l\d+\$ppyTargetField$/.test(i.name)).map(i=>i.value).join(",")' | tail -1)
echo "$map" | grep -q "Skipped: 0" || { echo "ERR mapping $1 :: $map :: $tg"; exit 1; }
dlg Next >/dev/null; sleep 10; dlg "Start validation" >/dev/null
for i in $(seq 1 20); do sleep 6; t=$(txt); echo "$t" | grep -qE "Valid rows: [1-9]|Errors: [A-Za-z]|Invalid rows: [1-9]" && break; done
v=$(echo "$t" | grep -oE "Valid rows: [0-9]+ Invalid rows: [0-9]+")
echo "$v" | grep -q "Invalid rows: 0" || { echo "ERR validation $1 :: $(echo "$t" | cut -c1-400)"; exit 1; }
dlg "Continue import" >/dev/null
for i in $(seq 1 20); do sleep 6; t=$(txt); echo "$t" | grep -qE "Rows failed: [0-9]+" && echo "$t" | grep -q "Finish" && break; done
r=$(echo "$t" | grep -oE "Rows processed: [0-9]+ Rows successfully processed: [0-9]+ Running time: [0-9:]+ Rows failed: [0-9]+")
dlg Finish >/dev/null; sleep 3
echo "DONE $1 :: $map :: [$tg] :: $v :: $r"
