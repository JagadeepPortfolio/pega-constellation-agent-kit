#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_de_value.sh TARGET "EXPRESSION" — on an OPEN Declare Expression form (ID TARGET, e.g. .LeadDays): set "Value of" EXPRESSION,
# Save, Refresh from DB and print the stored type/expression + message line. Use after ds_declare_expr.sh (its form check is flaky).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
T="$1"; X="$2"; F=$(bash "$DSF"/ds_find_form.sh "$T" | cut -d' ' -f1); [ "$F" = NOTFOUND ] && { echo "ERR form $T"; exit 1; }
go(){ devframe; "$B" frame --name "$F" >/dev/null; }
go; "$B" js '(()=>{const s=[...document.querySelectorAll("select")].find(x=>/pyExpressionType$/.test(x.name));const o=[...s.options].find(o=>o.text=="Value of");if(s.value!=o.value){s.value=o.value;s.dispatchEvent(new Event("change",{bubbles:true}))}return 1})()' >/dev/null; sleep 3
go; r=$("$B" js '(()=>{const e=[...document.querySelectorAll("input,textarea")].find(x=>/pyDefaultExpression\$ppyFunctionData\$ppyParameters\$l1\$ppyParametersParamValue$/.test(x.name)&&x.offsetParent);if(!e)return 0;e.focus();e.select();return document.activeElement===e?1:0})()' | tail -1)
[ "$r" = 1 ] || { echo "ERR value field"; exit 1; }
"$B" type "$X" >/dev/null; sleep 1; "$B" press Escape >/dev/null; "$B" js 'document.activeElement.blur()' >/dev/null; sleep 2
go; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 8
go; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 2
"$B" js "(()=>{const m=[...document.querySelectorAll('[role=menuitem]')].find(x=>x.offsetParent&&x.innerText.trim()=='Refresh');(m.querySelector('a')||m).click();return 1})()" >/dev/null; sleep 7
go; "$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const i=t.indexOf("This record");const v=[...document.querySelectorAll("input,select,textarea")].filter(e=>/pyExpressionType$|ParamValue$/.test(e.name)).map(e=>e.tagName=="SELECT"?e.options[e.selectedIndex].text:e.value).join(" = ");return v+" || "+(i<0?"no messages":t.slice(i,i+120))+" || saved="+(/Delete/.test(t.slice(0,400))?1:0)})()' | tail -1
