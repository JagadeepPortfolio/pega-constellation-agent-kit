set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_rule_create.sh "MENU" "ITEM" "LABEL" CLASS [RULESET] [VERSION]
# Create an EMPTY rule from the Dev Studio Create menu (e.g. "Reports" "Report Definition", "Data Model" "Data Transform") → Create and open.
# Dev/trial instance only, through the developer's GStack Browser (no authoring plugin, no AI authoring).
# Same safeguards as ds_declare_expr.sh: application-layer context radio (CTX, default MyApp!01.01.01, because the access-group
# context offers only MyAppDelegated), exact-text ruleset pick, refuses to create if the ruleset differs.
# The create form can load slowly: it waits up to ~40 s for the "Create Data Transform" gadget.
# OWNER=<ruleset> env fills "Owning Ruleset" (Application Settings). CLASS "-" skips the Apply-to field (rule types without a class, e.g. "SysAdmin" "Application Settings").
# Usage: bash $DSF/ds_rule_create.sh "Reports" "Report Definition" "Asset Region Search" MyOrg-MyApp-Data-AssetRegion
T="$(cd "$(dirname "$0")" && pwd)"; . "$T/dsf-lib.sh" >/dev/null 2>&1
MENU="$1"; ITEM="$2"; LBL="$3"; CLS="$4"; RS="${5:-${PEGA_RS:?set PEGA_RS or pass RULESET}}"; VER="${6:-${PEGA_RSV:?set PEGA_RSV or pass VERSION}}"
[ -z "$CLS" ] && { echo "usage: ds_rule_create.sh MENU ITEM LABEL CLASS [RULESET] [VERSION]"; exit 2; }
pega_tab || exit 1
"$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] || to_devstudio || { echo "FAIL: cannot switch to Dev Studio"; exit 1; }
bash "$KIT_ROOT"/scripts/createmenu.sh "$MENU" "$ITEM" | tail -1
. "$T/dsf-lib.sh" >/dev/null 2>&1
F=""; for i in $(seq 1 20); do for f in $(devframe; "$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)&&f.offsetParent).map(f=>f.name).join(" ")' | tail -1); do
  devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js 'document.body.innerText.replace(/\s+/g," ").toLowerCase().includes(("Create "+"'"$ITEM"'").toLowerCase())&&!!document.querySelector("[name=\"$PpyWorkPage$ppyRulePage$ppyLabel\"]")' | tail -1 | grep -q true && { F=$f; break; }; done; [ -n "$F" ] && break; sleep 2; done
[ -n "$F" ] || { echo "FAIL: create form not found"; exit 1; }
go(){ devframe; "$B" frame --name "$F" >/dev/null; }
go; "$B" click '[name="$PpyWorkPage$ppyRulePage$ppyLabel"]' >/dev/null; "$B" type "$LBL" >/dev/null; "$B" press Tab >/dev/null; sleep 2
CTX="${CTX:-${PEGA_CTX:?set PEGA_CTX e.g. MYAPP!01.01.01}}"
"$B" js "(()=>{const r=[...document.querySelectorAll('input[type=radio]')].find(x=>/ApplicationInsName/.test(x.name)&&x.value==='$CTX');if(!r)return 'noctx';r.setAttribute('data-pick','ctx');return 'ok'})()" | tail -1 | grep -q ok || { echo "FAIL: context $CTX not offered"; exit 1; }
"$B" js "(()=>{const r=document.querySelector('[data-pick=ctx]');r.click();r.dispatchEvent(new Event('change',{bubbles:true}));return r.checked})()" >/dev/null; sleep 6; go   # a real click didn't select it (2026-11-04)
if [ "$CLS" != "-" ]; then   # CLASS "-" = rule type without Apply-to class (e.g. Application Settings), 2026-11-07
  "$B" click '[name="$PpyWorkPage$ppyRulePage$ppyClassName"]' >/dev/null || { echo "FAIL: class input not clickable"; exit 1; }; "$B" type "$CLS" >/dev/null; sleep 3; "$B" press Tab >/dev/null; sleep 4; go
fi
if [ -n "$OWNER" ]; then   # OWNER=<ruleset>: "Owning Ruleset" (pyOwner) key of Application Settings (2026-11-07)
  r=$("$B" js '(()=>{const i=[...document.getElementsByName("$PpyWorkPage$ppyRulePage$ppyOwner")].find(x=>x.offsetParent);if(!i)return "noowner";i.focus();i.select();return document.activeElement===i?"ok":"nofocus"})()' | tail -1)
  [ "$r" = ok ] || { echo "FAIL: owner input $r"; exit 1; }; "$B" type "$OWNER" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 3; go
fi
xsel(){ "$B" js "(()=>{const s=document.querySelector('[name=\"\$PpyWorkPage\$ppyRulePage\$ppy$1\"]');if(!s)return 'nosel';const o=[...s.options].find(x=>x.text.trim()==='$2'||x.value==='$2');if(!o)return 'noopt:'+[...s.options].map(x=>x.text).join(',');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" | tail -1; }
r=$(xsel RuleSet "$RS"); [ "$r" = ok ] || { echo "FAIL: ruleset $RS ($r)"; exit 1; }; sleep 3; go
r=$(xsel RuleSetVersion "$VER"); [ "$r" = ok ] || { echo "FAIL: version $VER ($r)"; exit 1; }; sleep 1
echo "form: $("$B" js '[...document.querySelectorAll("input,select")].filter(x=>x.offsetParent&&/Label|ClassName|RuleSet/.test(x.name||"")).map(x=>x.name.split("$ppy").pop()+"="+x.value).join(" | ")' | tail -1) | id: $("$B" js '(document.body.innerText.match(/Identifier\s*\n?\s*(\S+)/)||[])[1]||"?"' | tail -1)"
got=$("$B" js "document.querySelector('[name=\"\$PpyWorkPage\$ppyRulePage\$ppyRuleSet\"]').value" | tail -1); [ "$got" = "$RS" ] || { echo "FAIL: ruleset is $got, not $RS — not creating"; exit 1; }
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Create and open"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 14
F2=""; for try in 1 2 3 4 5 6; do for f in $(devframe; "$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "document.body.innerText.replace(/\\s+/g,' ').toLowerCase().includes(('Edit $ITEM').toLowerCase())" | tail -1 | grep -q true && { F2=$f; break; }; done; [ -n "$F2" ] && break; sleep 5; done
[ -n "$F2" ] || { go; echo "FAIL: $("$B" js 'document.body.innerText.replace(/\s+/g," ").match(/This record has.{0,200}|error.{0,200}/i)||"rule form did not open"' | tail -1)"; exit 1; }
devframe; "$B" frame --name "$F2" >/dev/null
echo "OPEN $("$B" js '(document.body.innerText.replace(/\s+/g," ").match(/Edit [^:]{0,40}: .{0,120}?RS: \S+/)||["?"])[0]' | tail -1) [frame $F2]"
