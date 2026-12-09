set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# impmap.sh MATCHFIELD CSVFILE — map import rows (2 of 4): each source field to the same-named target field; set match property
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null
pick(){ # $1 input selector, $2 value — choose the exact match from the autocomplete with real mouse events
  for t in 1 2 3; do
  "$B" click "$1" >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$2" >/dev/null; sleep 3
  "$B" js "(()=>{const s=[...document.querySelectorAll('span.match-highlight')].find(x=>x.offsetParent&&(x.innerText||'').trim()=='$2'&&(x.parentElement.innerText||'').trim()=='$2');if(!s)return 0;const row=s.closest('tr');const r=row.getBoundingClientRect();const o={bubbles:true,cancelable:true,clientX:r.left+10,clientY:r.top+r.height/2,view:window};['pointerdown','mousedown','pointerup','mouseup','click'].forEach(t=>row.dispatchEvent(new (t.startsWith('pointer')?PointerEvent:MouseEvent)(t,o)));return 1})()" >/dev/null; sleep 2
  v=$("$B" js "(document.querySelector('$1')||{}).value" | tail -1); [ "$v" = "$2" ] && { echo ok; return; }; done; echo "nf(v=$v)"; }
[ "$3" = "matchonly" ] || {
n=$("$B" js 'document.querySelectorAll("input[name^=\"$PpyWorkPage$ppyFieldMappings$l\"][name$=\"$ppyTargetField\"]").length' | tail -1)
for i in $(seq 1 "$n"); do
  src=$(head -1 "$2" | tr -d "\r" | cut -d, -f"$i")
  [ "$src" = "ACTIVE" ] && src="Active"
  r=$(pick "[name=\"\$PpyWorkPage\$ppyFieldMappings\$l$i\$ppyTargetField\"]" "$src")
  v=$("$B" js "document.querySelector('[name=\"\$PpyWorkPage\$ppyFieldMappings\$l$i\$ppyTargetField\"]').value" | tail -1)
  echo "$i $src -> $v ($r)"
done
}
[ -n "$1" ] && { r=$(pick '[name="$PpyWorkPage$ppyUniqueSourceFields$l1$ppySourceField"]' "$1"); echo "match -> $("$B" js 'document.querySelector("[name=\"$PpyWorkPage$ppyUniqueSourceFields$l1$ppySourceField\"]").value' | tail -1) ($r)"; }
"$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();return (m.innerText.match(/Mapped: \d+\s+Skipped: \d+/)||[""])[0]})()' | tail -1
