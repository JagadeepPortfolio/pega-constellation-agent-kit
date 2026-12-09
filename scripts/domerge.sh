set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# domerge.sh "<target for l1>" "<target for l2>"   (value text: "Create new version" or a version)
. "$(dirname "$0")/pega-lib.sh";  F=$(cat "$S"/mframe)
"$B" frame main >/dev/null; "$B" frame --name "$F" >/dev/null
n=1; for v in "$@"; do "$B" select "[name=\"\$PpyWorkPage\$ppyMergeBranchList\$l1\$ppyMergeRuleSetList\$l$n\$ppyTargetRuleSetVersion\"]" "$v" >/dev/null; sleep 3; n=$((n+1)); done
"$B" js '[...document.querySelectorAll("input")].filter(i=>i.offsetParent&&/TargetRuleSetVersionLabel|KeepSource/.test(i.name)).map(i=>i.name.split("$p").pop()+"="+(i.type=="checkbox"?i.checked:i.value)).join(", ")' | tail -1
r=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Merge"' | grep -oE "@e[0-9]+" | tail -1); "$B" click "$r" >/dev/null
for i in $(seq 1 40); do sleep 6; "$B" frame main >/dev/null; "$B" frame --name "$F" >/dev/null 2>&1; t=$("$B" eval "$S"/bt.js 2>/dev/null); echo "$t" | grep -qiE "successfully merged|failed|incorrect|error" && break; done
echo "$t" | grep -vE '^\s*$' | grep -iE "merged|Completed|unlocked|incorrect|error|failed" | head -10
