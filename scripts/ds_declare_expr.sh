set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_declare_expr.sh TARGET CLASS "EXPRESSION" [RULESET] [VERSION]
# Create one Declare Expression in Dev Studio (Create → Decision → Declare Expression), "Value of" EXPRESSION, then Save.
# Proven 2026-11-02 on the practice instance ('25). Limits found:
#  - TARGET must be top-level in CLASS (".Request.pyID" is refused: "The target property should not be an embedded property").
#  - Function arguments of Java type char need a char literal: @whatComesAfterFirst(.x,' ') — " " fails to resolve.
# Prints the rule form's message line ("This record has …") after Save. Verify with a Dev Studio search afterwards.
# Usage: bash $DSF/ds_declare_expr.sh .RegionCode MyOrg-MyApp-Data-RegionRequest 'D_Region[pyGUID:.Region.pyGUID].RegionCode'
T="$(cd "$(dirname "$0")" && pwd)"; . "$T/dsf-lib.sh" >/dev/null 2>&1
TGT="$1"; CLS="$2"; EXPR="$3"; RS="${4:-${PEGA_RS:?set PEGA_RS}}"; VER="${5:-${PEGA_RSV:?set PEGA_RSV}}"
[ -z "$EXPR" ] && { echo "usage: ds_declare_expr.sh TARGET CLASS EXPRESSION [RULESET] [VERSION]"; exit 2; }
pega_tab || exit 1
"$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] || to_devstudio || { echo "FAIL: cannot switch to Dev Studio"; exit 1; }
bash "$KIT_ROOT"/scripts/createmenu.sh "Decision" "Declare Expression" | tail -1
. "$T/dsf-lib.sh" >/dev/null 2>&1
F=$(gadget "Add to ruleset") || { echo "FAIL: create form not found"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null
"$B" click '[name="$PpyWorkPage$ppyRulePage$ppyTargetProperty"]' >/dev/null; "$B" type "$TGT" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 1
"$B" click '[name="$PpyWorkPage$ppyRulePage$ppyClassName"]' >/dev/null; "$B" type "$CLS" >/dev/null; sleep 3; "$B" press Tab >/dev/null; sleep 2
# application context: the default radio is the access group (MyApp:Authors), whose list offers only the production ruleset
# MyAppDelegated; pick the application layer so MyApp is offered (developer's tip, 2026-11-03)
CTX="${CTX:-${PEGA_CTX:?set PEGA_CTX e.g. MYAPP!01.01.01}}"
"$B" js "(()=>{const r=[...document.querySelectorAll('input[type=radio]')].find(x=>/ApplicationInsName/.test(x.name)&&x.value==='$CTX');if(!r)return 'noctx';r.setAttribute('data-pick','ctx');return 'ok'})()" | tail -1 | grep -q ok || { echo "FAIL: context $CTX not offered"; exit 1; }
"$B" click '[data-pick="ctx"]' >/dev/null 2>&1; sleep 4
# exact-text select (a plain \$B select "MyApp" picked MyAppDelegated on 2026-11-03); the version list reloads after the ruleset changes
xsel(){ "$B" js "(()=>{const s=document.querySelector('[name=\"\$PpyWorkPage\$ppyRulePage\$ppy$1\"]');if(!s)return 'nosel';const o=[...s.options].find(x=>x.text.trim()==='$2'||x.value==='$2');if(!o)return 'noopt:'+[...s.options].map(x=>x.text).join(',');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" | tail -1; }
r=$(xsel RuleSet "$RS"); [ "$r" = ok ] || { echo "FAIL: ruleset $RS ($r)"; exit 1; }; sleep 3
r=$(xsel RuleSetVersion "$VER"); [ "$r" = ok ] || { echo "FAIL: version $VER ($r)"; exit 1; }; sleep 1
echo "form: $("$B" js '[...document.querySelectorAll("input,select")].filter(x=>x.offsetParent&&/TargetProperty|ClassName|RuleSet/.test(x.name||"")).map(x=>x.name.split("$ppy").pop()+"="+x.value).join(" | ")' | tail -1)"
got=$("$B" js "document.querySelector('[name=\"\$PpyWorkPage\$ppyRulePage\$ppyRuleSet\"]').value" | tail -1); [ "$got" = "$RS" ] || { echo "FAIL: ruleset is $got, not $RS — not creating"; exit 1; }
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Create and open"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 12
# the form opens in a NEW gadget frame (not $F) and its header has newlines → search all frames, whitespace-normalised, with retries
F2=""; for try in 1 2 3 4 5 6; do F2=$(bash "$T/ds_find_form.sh" "$TGT" | grep -v NOTFOUND | cut -d' ' -f1); [ -n "$F2" ] && break; sleep 5; done
[ -n "$F2" ] && F=$F2; devframe; "$B" frame --name "$F" >/dev/null
if ! "$B" js '/(Edit )?Declare Expression: /.test(document.body.innerText.replace(/\s+/g," "))' | tail -1 | grep -q true; then
  echo "FAIL: $("$B" js 'document.body.innerText.replace(/\s+/g," ").match(/This record has.{0,200}|error.{0,200}/i)||"rule form did not open"' | tail -1)"
  "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Cancel"&&x.offsetParent);b&&b.click();return 1})()' >/dev/null; exit 1; fi
S='[name="$PpyNewResults$ppyDefaultExpression$ppyFunctionData$ppyParameters$l1$ppyParametersParamValue"]'
"$B" click "$S" >/dev/null; "$B" type "$EXPR" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 2
echo "expression: $("$B" js "document.querySelector('$S').value" | tail -1)"
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 8
echo "after save: $("$B" js '(()=>{const t=document.body.innerText;const i=t.indexOf("This record has");return i<0?"no record messages":t.slice(i,i+260).replace(/\s+/g," ")})()' | tail -1)"
