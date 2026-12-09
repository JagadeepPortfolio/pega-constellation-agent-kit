set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# aro.sh ROLE CLASS RULESET "LABEL" OPEN MODIFY DELETE SEARCH EXEC "DESCRIPTION" "USAGE"
# Create one Access of Role to Object (Rule-Access-Role-Obj) in Dev Studio: Create → Security → Access of Role to Object.
# AROs are unversioned: the form offers only rulesets (no branch, no version), so this writes straight into RULESET. Get user approval.
# Levels: 0-5, or blank ("") = no impact when the role uses dependencies (falls through to dependent roles); 0 = explicit deny.
#   OPEN=Open instances, MODIFY=Modify instances, DELETE=Delete instances, SEARCH=Run reports, EXEC=Execute activities.
# The "rules" columns (open/modify/delete rules) are left blank.
# Description and usage are mandatory, or Save fails with "A full description must be provided".
# Verify afterwards on the role's ARO grid (ds_role_grid.sh): the script can print saved without a record.
# Example: bash aro.sh MyApp:Supervisor MyOrg-MyApp-Data-Service MyApp "Supervisor edits Service" 5 5 0 5 5 "desc" "usage"
if [ -f "$(dirname "$0")/pega-lib.sh" ]; then . "$(dirname "$0")/pega-lib.sh"; else . "$KIT_ROOT"/scripts/pega-lib.sh; fi
ROLE="$1"; CLS="$2"; RS="$3"; LBL="$4"; LO="$5"; LM="$6"; LD="$7"; LS="$8"; LE="$9"; DESC="${10}"; USE="${11}"
[ -z "$USE" ] && { echo "usage: aro.sh ROLE CLASS RULESET LABEL OPEN MODIFY DELETE SEARCH EXEC DESC USAGE"; exit 2; }
hov='const t=e.querySelector("a,span")||e;["pointerover","pointerenter","mouseover","mouseenter","mousemove"].forEach(n=>t.dispatchEvent(new MouseEvent(n,{bubbles:true})))'
# Open Create → Security on a FRESH menu: a menu left open by an earlier run ignores hovers, so close it (Escape x2) and retry the whole open.
ok=""; for i in 1 2 3; do
  devframe; "$B" press Escape >/dev/null; "$B" press Escape >/dev/null; sleep 1
  r=$("$B" snapshot -i 2>&1 | grep -E '\[link\] "Create"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null; sleep 2
  # There are two "Security" menu items (one hidden): tag the visible one and move the REAL pointer onto it (a snapshot ref can hit the hidden one,
  # and wherever the real pointer rests steals the submenu from synthetic hovers). Synthetic hover is only a fallback.
  "$B" js '(()=>{document.querySelectorAll("#aroSec").forEach(x=>x.removeAttribute("id"));const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>(x.innerText||"").trim().split("\n")[0]==="Security"&&x.offsetParent);if(!e)return "nosec";e.id="aroSec";return "tag"})()' >/dev/null
  "$B" hover '#aroSec' >/dev/null 2>&1; sleep 1
  "$B" js "(()=>{const e=document.getElementById('aroSec');if(!e)return 'nosec';$hov;return 'hov'})()" >/dev/null
  sleep 2; "$B" js '!![...document.querySelectorAll("[role=menuitem]")].find(x=>(x.innerText||"").trim()==="Access of Role to Object"&&x.offsetParent)' | tail -1 | grep -q true && { ok=1; break; }; done
[ -z "$ok" ] && { echo "FAIL: Create → Security submenu did not open"; exit 1; }
"$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>(x.innerText||"").trim()==="Access of Role to Object"&&x.offsetParent);if(!e)return "noitem";(e.querySelector("a")||e).click();return "clk"})()' | tail -1 | grep -q clk || { echo "FAIL: menu item not found"; exit 1; }
sleep 8
gadget "Add to ruleset" >/dev/null || { echo "FAIL: create form not found"; exit 1; }
"$B" fill '[name="$PpyWorkPage$ppyRulePage$ppyLabel"]' "$LBL" >/dev/null
"$B" click '[name="$PpyWorkPage$ppyRulePage$ppyAccessRole"]' >/dev/null; "$B" type "$ROLE" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 1
"$B" click '[name="$PpyWorkPage$ppyRulePage$ppyAccessToClass"]' >/dev/null; "$B" type "$CLS" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 1
"$B" select '[name="$PpyWorkPage$ppyRulePage$ppyRuleSet"]' "$RS" >/dev/null; sleep 1
echo "form: $("$B" js '[...document.querySelectorAll("input,select")].filter(i=>/ppyAccessRole|ppyAccessToClass|ppyRuleSet$/.test(i.name)).map(i=>i.name.split("$ppy").pop()+"="+i.value).join(" | ")' | tail -1)"
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Create and open");b.click();return "ok"})()' >/dev/null; sleep 10
gadget "Execute activities" >/dev/null || { echo "FAIL: rule form did not open (rule may already exist):"; "$B" js '[...document.querySelectorAll(".iconError,.errorText,[class*=error]")].filter(x=>x.offsetParent&&x.innerText.trim()).map(x=>x.innerText.trim()).slice(0,3).join(" | ")' | tail -1; exit 1; }
for kv in "CanOpenWhen:$LO" "CanModifyWhen:$LM" "CanDeleteWhen:$LD" "CanSearchWhen:$LS" "CanExecActivityWhen:$LE"; do
  k=${kv%%:*}; v=${kv#*:}; "$B" fill "[name=\"\$PpyNewResults\$ppy$k\"]" "$v" >/dev/null; "$B" press Tab >/dev/null; sleep 0.5; done
"$B" js '(()=>{const t=[...document.querySelectorAll("[role=tab],a,span")].find(x=>x.innerText&&x.innerText.trim()==="History"&&x.offsetParent);t&&t.click();return 1})()' >/dev/null; sleep 3
"$B" fill '[name="$PpyNewResults$ppyDescription"]' "$DESC" >/dev/null
"$B" fill '[name="$PpyNewResults$ppyUsage"]' "$USE" >/dev/null
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 6
err=$("$B" js '[...document.querySelectorAll(".iconError,.errorText,[class*=error]")].filter(x=>x.offsetParent&&x.innerText.trim()).map(x=>x.innerText.trim()).slice(0,5).join(" | ")' | tail -1)
if [ -n "$err" ]; then echo "SAVE ERRORS (tab left open): $err"; exit 1; fi
# (2026-11-05) do not trust the absence of error text: a JS error once printed "saved" with no record. A saved rule shows a Delete button.
ok=$("$B" js '!![...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Delete"&&x.offsetParent)' | tail -1)
[ "$ok" = true ] || { echo "NOT SAVED (no Delete button; tab left open) – check the form, then verify on the role form: Actions › Refresh › Access Class grid"; exit 1; }
echo "saved: $ROLE $CLS ($RS) open=$LO modify=$LM delete=$LD search=$LS exec=$LE  (verify: role form › Actions › Refresh › Access Class grid)"
devframe; c=$("$B" snapshot -i 2>&1 | grep -A2 '\[tab\] .*\[selected\]' | grep -E '\[button\] "Close this tab"' | grep -oE "@e[0-9]+" | head -1); [ -n "$c" ] && "$B" click "$c" >/dev/null 2>&1; sleep 1
