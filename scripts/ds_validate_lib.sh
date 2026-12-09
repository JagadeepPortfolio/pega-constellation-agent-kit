set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_validate_lib.sh — helpers for a Dev Studio Validate rule form (proven on a build instance).
# Source after as-lib.sh; set VF=<gadget frame>. Semantics (proven in pega-payload-generators): the condition is the
# expression that is TRUE when the value is INVALID; the message is a quoted literal. ".Prop" in "Validate each .List().Prop"
# resolves against each row. Free-form function = "[expression evaluates to true]" (1FreeFormExpressionBoolean).
vf_go(){ devframe; "$B" frame --name "$VF" >/dev/null; }
# vf_addrow : click the ⊕ just below the LAST property input (adds the next property row)
vf_addrow(){ vf_go; mjs '(()=>{const ps=[...document.querySelectorAll("input")].filter(x=>/ppyValidations\$l\d+\$ppyPropertyName$/.test(x.name||""));const p=ps[ps.length-1].getBoundingClientRect();const a=[...document.querySelectorAll("a")].find(x=>{const r=x.getBoundingClientRect();return r.width>0&&r.y>p.bottom&&r.y<p.bottom+90&&r.x<p.x+30});if(!a)return "noplus";a.click();return "rows "+(ps.length+1)})()'; sleep 3; }
# vf_cond N PROP EXPR MESSAGE : set row N's property, open Conditions › Add (the LAST visible Add link – rows with conditions show Edit), free-form EXPR, quoted MESSAGE, Submit
vf_cond(){ local N=$1; bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_setn.sh "$VF" "pyValidations\$l$N\$ppyPropertyName" "$2" | tail -1
  vf_go; mjs "(()=>{const a=[...document.querySelectorAll('a,button')].filter(x=>x.offsetParent&&x.innerText.trim()=='Add');if(!a.length)return 'noadd';a[a.length-1].click();return 'add'})()"; sleep 5
  vf_go; mjs "(()=>{const i=document.querySelector('[name\$=\"ppyValidations\$l$N\$ppyValidWhen\$ppyCondition\$l1\$ppyFunctionData\$ppyEcho\"]');if(!i)return 'nofn';i.focus();return 'f'})()"; "$B" type "expression" >/dev/null 2>&1; sleep 4
  devframe; mjs '(()=>{document.querySelectorAll("[data-pick]").forEach(e=>e.removeAttribute("data-pick"));const c=[...document.querySelectorAll("tr,li,div,span,td")].filter(e=>e.offsetParent&&/evaluates to true/.test(e.textContent||"")&&e.childElementCount<=8).sort((a,b)=>a.textContent.length-b.textContent.length);if(!c.length)return "nosugg";(c[0].closest("tr,li")||c[0]).setAttribute("data-pick","ffe");return "tag"})()'; "$B" click '[data-pick="ffe"]' >/dev/null 2>&1; sleep 5
  bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_setn.sh "$VF" "pyValidations\$l$N\$ppyValidWhen\$ppyCondition\$l1\$ppyFunctionData\$ppyParameters\$l1\$ppxPages\$gHtmlPropPage\$ppyExpressionBuilder" "$3" | tail -1
  bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_setn.sh "$VF" "pyValidations\$l$N\$ppyMessageValue" "\"$4\"" | tail -1
  vf_go; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Submit");if(!b)return "nosubmit";b.click();return "submit"})()'; sleep 4; }
vf_dump(){ vf_go; mjs '[...document.querySelectorAll("input")].filter(x=>/ppyValidations\$l\d+\$ppy(PropertyName|MessageValue)$|ppyExpressionBuilder$/.test(x.name||"")).map(x=>x.name.replace(/^.*?ppyValidations\$l(\d+)\$p.*?(PropertyName|MessageValue|ExpressionBuilder)$/,"$1.$2")+"="+x.value).join(" ;; ")'; }
