#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_de_sumof.sh TARGET CLASS ".List().Prop"  (2026-11-07) — Declare Expression "Sum of" in $PEGA_RS $PEGA_RSV (PEGA_APP=MyApp2):
# creates TARGET with placeholder "Value of 0" (ds_declare_expr.sh; also overrides an imported locked version of the same key),
# switches the type to "Sum of", sets pyExpression to the list column, Save, prints RS / message / stored type + expression.
# Close All first if many forms are open ("create form not found"). Proven on a build instance (a decimal total over a page list).
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/dsf.env"; . "$D/as-lib.sh" >/dev/null 2>&1
T="$1" C="$2" X="$3"
bash "$D/ds_declare_expr.sh" "$T" "$C" '0' 2>&1 | grep -q 'after save' || { echo "FAIL create $T"; exit 1; }
pega_tab >/dev/null; devframe
F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].filter(f=>/PegaGadget/.test(f.name)&&f.getBoundingClientRect().height>0);return f.length?f[f.length-1].name:'none'})()"); "$B" frame --name "$F" >/dev/null
"$B" js '(()=>document.body.innerText.includes("'"$T"'"))()' | grep -q true || { echo "FAIL form for $T not in front"; exit 1; }
"$B" js '(()=>{const s=[...document.querySelectorAll("select")].find(x=>/pyExpressionType$/.test(x.name)&&x.offsetParent);const o=[...s.options].find(o=>o.text=="Sum of");s.value=o.value;s.dispatchEvent(new Event("change",{bubbles:true}));return 1})()' >/dev/null; sleep 5
"$B" js '(()=>{document.querySelectorAll("[data-pick=sx]").forEach(e=>e.removeAttribute("data-pick"));const i=[...document.querySelectorAll("input,textarea")].find(x=>x.offsetParent&&/ppyDefaultExpression\$ppyExpression$/.test(x.name));i.setAttribute("data-pick","sx");i.scrollIntoView({block:"center"});return 1})()' >/dev/null
"$B" click '[data-pick=sx]' >/dev/null 2>&1; [ "$("$B" js 'document.activeElement&&document.activeElement.getAttribute("data-pick")')" = sx ] || { echo "FAIL focus"; exit 1; }
"$B" press Meta+A >/dev/null; "$B" type "$X" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 2
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Save");b.setAttribute("data-pick","save");return 1})()' >/dev/null; "$B" click '[data-pick=save]' >/dev/null 2>&1; sleep 8
"$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const v=[...document.querySelectorAll("input,select")].filter(x=>x.offsetParent&&/ExpressionType$|ppyExpression$/.test(x.name)).map(x=>x.tagName=="SELECT"?x.options[x.selectedIndex].text:x.value).join(" | ");return "SAVED '"$T"' "+((t.match(/RS: \S+/)||[""])[0])+" | "+((t.match(/This record has[^(]*/)||["no msg"])[0])+"| "+v+" | dirty="+pega.u.d.isFormDirty(false)})()'
