set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# mkrole2.sh ROLE DEPENDENT "DESCRIPTION" — create access role in the current app's ruleset (no branch), one dependent role
. "$(dirname "$0")/pega-lib.sh"; 
R="$1"; DEP="$2"; DESC="$3"
dev(){ "$B" frame main >/dev/null; _devsub; }
err(){ "$B" js '[...document.querySelectorAll("[class*=error]")].map(e=>(e.innerText||"").trim()).filter(Boolean).slice(0,3).join(" / ")||"ok"' | tail -1; }
btn(){ "$B" snapshot -i 2>&1 | grep -E "(button|link)\] \"$1\"" | grep -oE "@e[0-9]+" | head -1; }
# (2026-11-05) removed: this used to CLOSE EVERY open Dev Studio tab first, which discards the user's unsaved forms. Close only your own tab.
dev; c=$("$B" snapshot -i 2>&1 | grep -E 'link\] "Create"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$c" >/dev/null; sleep 2
s=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Security"' | grep -oE "@e[0-9]+"); "$B" hover "$s" >/dev/null; sleep 2
"$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].filter(x=>(x.innerText||"").trim()=="Access Role Name"&&x.offsetParent);e[0].click();return 1})()' >/dev/null; sleep 8
F=""; for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr'); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue; "$B" js 'document.body.innerText' | grep -q "Create Access Role Name" && { F=$f; break; }; done; [ -z "$F" ] && { echo "ERR nocreate $R"; exit 1; }
go(){ dev; "$B" frame --name "$F" >/dev/null; }
go; "$B" js '(()=>{const s=document.querySelector("select[name$=pySelectedBranchIdentifier]");if(s){s.value="---";s.dispatchEvent(new Event("change",{bubbles:true}))}return 1})()' >/dev/null; sleep 3
go; "$B" click '[name$="pyLabel"]' >/dev/null; "$B" type "$R" >/dev/null; "$B" press Tab >/dev/null; sleep 2
go; e=$("$B" snapshot -i 2>&1 | grep -E 'link\] "Edit"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$e" >/dev/null; sleep 2
"$B" click '[name$="pyTempRefToFocusKey"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$R" >/dev/null; sleep 1
"$B" click $(btn Submit) >/dev/null; sleep 3
go; br=$("$B" js '(document.querySelector("select[name$=pySelectedBranchIdentifier]")||{}).value' | tail -1); rs=$("$B" js 'document.querySelector("select[name$=ppyRuleSet]").value' | tail -1)
idf=$("$B" js 'document.body.innerText' | grep -A1 Identifier | tail -1)
[ "$idf" != "$R" ] && { echo "ERR identifier '$idf' for $R (branch=$br)"; exit 1; }
"$B" js '(()=>{const e=[...document.querySelectorAll("button")].find(x=>/Create and open/.test(x.innerText||""));e.click();return 1})()' >/dev/null; sleep 10
F=""; for i in 1 2 3; do for f in $(dev; "$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -rV); do dev; "$B" frame --name "$f" >/dev/null 2>&1 || continue; "$B" js "document.body.innerText.replace(/\s+/g,' ').indexOf('ID: $R ')>=0?1:0" | tail -1 | grep -q 1 && { F=$f; break; }; done; [ -n "$F" ] && break; sleep 3; done
[ -z "$F" ] && { echo "ERR noform $R"; exit 1; }
hdr=$(go; "$B" js 'document.body.innerText.replace(/\s+/g," ").slice(0,160)' | tail -1)
go; t=$("$B" snapshot -i 2>&1 | grep -E 'tab\] "History"' | grep -oE "@e[0-9]+"); "$B" click "$t" >/dev/null; sleep 3
go; "$B" click '[name$="pyDescription"]' >/dev/null; "$B" type "$DESC" >/dev/null
"$B" click '[name$="pyUsage"]' >/dev/null; "$B" type "Persona role per the security matrix; class-level AROs added separately." >/dev/null; "$B" press Tab >/dev/null
go; "$B" click $(btn Save) >/dev/null; sleep 6; e1=$(go; err)
go; co=$(btn "Check out"); [ -n "$co" ] && { "$B" click "$co" >/dev/null; sleep 5; }
go; t=$("$B" snapshot -i 2>&1 | grep -E 'tab\] "Role"' | grep -oE "@e[0-9]+"); "$B" click "$t" >/dev/null; sleep 3
go; "$B" click $(btn "Manage dependent roles") >/dev/null; sleep 4
go; "$B" click $(btn "Add dependent role") >/dev/null; sleep 2
go; N=$("$B" js '[...document.querySelectorAll("input")].filter(i=>i.offsetParent&&/ppyAccessRole$/.test(i.name)).map(i=>i.name).pop()' | tail -1)
"$B" click "[name=\"$N\"]" >/dev/null; "$B" type "$DEP" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 2
go; "$B" click $(btn Submit) >/dev/null; sleep 4
go; "$B" click $(btn Save) >/dev/null; sleep 5; e2=$(go; err)
go; "$B" click $(btn "Manage dependent roles") >/dev/null; sleep 4
go; deps=$("$B" js '[...document.querySelectorAll("input")].filter(i=>i.offsetParent&&/AccessRole$/.test(i.name)).map(i=>i.value).join(",")' | tail -1)
"$B" click $(btn Cancel) >/dev/null; sleep 2
go; ci=$(btn "Check in"); if [ -n "$ci" ]; then "$B" click "$ci" >/dev/null; sleep 4
  cm=$("$B" snapshot -i 2>&1 | grep -E 'textbox\] "Comments' | grep -oE "@e[0-9]+"); "$B" click "$cm" >/dev/null; "$B" type "$R depends on $DEP" >/dev/null
  ci=$("$B" snapshot -i 2>&1 | grep -E 'button\] "Check in"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ci" >/dev/null; sleep 5; fi
echo "DONE $R :: $(echo "$hdr" | grep -oE 'RS: [^ ]+ *[0-9-]*') deps=[$deps] save1=$e1 save2=$e2"
