#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_fa_prepost.sh FLOWACTION CLASS PRE_DT|- POST_DT|- — set a flow action's pre-processing (pyPreProcessingTransformRule) and/or
# post-processing (pyActionTransformRule) data transform WITHOUT Close All (the shared tab strip stays intact), Save, print the
# saved values + validate rule. "-" leaves a field unchanged. (2026-11-10, replaces ds_fa_post.sh for MyApp2)
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
FA="$1" CL="$2" PRE="${3:--}" POST="${4:--}"
devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${CL}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${FA}" | tr "[:lower:]" "[:upper:]")','Rule-Obj-FlowAction');1" >/dev/null; sleep 10
F=$(mjs "(()=>{const f=[...document.querySelectorAll('iframe')].find(f=>{try{const t=f.contentDocument.body.innerText.replace(/\\s+/g,' ');return /Flow Action:/.test(t)&&new RegExp('ID: ?$FA( |\$)').test(t)&&t.indexOf('CL: $CL')>=0}catch(e){return false}});return f?f.name:'nf'})()")
[ "$F" = nf ] && { echo "ERR header check $FA/$CL"; exit 1; }
"$B" frame --name "$F" >/dev/null; mjs '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(x=>x.innerText.trim()=="Action");t.click();return 1})()' >/dev/null; sleep 4
[ "$PRE" != - ] && { bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_setn.sh "$F" ppyPreProcessingTransformRule "$PRE" >/dev/null; "$B" press Tab >/dev/null; sleep 3; }
[ "$POST" != - ] && { bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_setn.sh "$F" ppyActionTransformRule "$POST" >/dev/null; "$B" press Tab >/dev/null; sleep 3; }
devframe; "$B" frame --name "$F" >/dev/null; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Save");b.click();return 1})()' >/dev/null; sleep 8
echo "$FA: $(mjs '(()=>{const e=[...document.querySelectorAll(".iconError,.errorText,.inlineError")].filter(x=>x.offsetParent&&x.innerText.trim()).map(x=>x.innerText.trim().slice(0,150));const g=n=>[...document.querySelectorAll("input")].find(x=>x.name.endsWith(n))?.value;return JSON.stringify({err:e.slice(0,3),dirty:pega.u.d.isFormDirty(true),pre:g("ppyPreProcessingTransformRule"),post:g("ppyActionTransformRule"),validate:g("ppyValidateActivity"),rs:(document.body.innerText.match(/RS: ?(\S+)/)||[])[1]})})()')"
bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_close_own.sh "$FA" >/dev/null 2>&1
