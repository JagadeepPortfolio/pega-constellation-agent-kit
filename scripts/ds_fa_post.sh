#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_fa_post.sh FLOWACTION CLASS DATATRANSFORM [FIELDSUFFIX] — open a flow action by key, Action tab, set the
# post-processing data transform (default field ...ppyActionTransformRule, as App Studio/Dev Studio store it),
# Save, print errors + the saved value. Refuses if any open form is dirty (Close All is used). (proven on a build instance)
# Pre-processing: pass the pre field suffix as FIELDSUFFIX after checking its name with ds_form_inputs.js.
. "$KIT_ROOT/scripts/dsf-lib.sh" >/dev/null 2>&1
FA="$1"; CL="$2"; DT="$3"; FS="${4:-ppyActionTransformRule}"
[ -z "$DT" ] && { echo "usage: ds_fa_post.sh FLOWACTION CLASS DATATRANSFORM [FIELDSUFFIX]"; exit 2; }
closeall(){ pega_tab >/dev/null; devframe; "$B" js '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(a)a.click();return 1})()' >/dev/null; sleep 2; "$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(m)m.click();return 1})()' >/dev/null; sleep 3; }
pega_tab >/dev/null; devframe
d=$("$B" js '(()=>{const o=[];document.querySelectorAll("iframe").forEach(f=>{try{if(f.contentWindow.pega.u.d.isFormDirty(true))o.push(f.name)}catch(e){}});return o.join(",")})()' | tail -1); [ -n "$d" ] && { echo "STOP dirty $d"; exit 1; }
closeall; devframe; "$B" js "pega.desktop.openRuleByClassAndName('$(printf %s "${CL}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${FA}" | tr "[:lower:]" "[:upper:]")','Rule-Obj-FlowAction');1" >/dev/null 2>&1; sleep 9
F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].find(f=>{try{const t=f.contentDocument.body.innerText.replace(/\\s+/g,' ');return /Flow Action:/.test(t)&&new RegExp('ID: ?$FA( |\$)').test(t)&&t.indexOf('CL: $CL')>=0}catch(e){return false}});return f?f.name:'nf'})()" | tail -1); [ "$F" = nf ] && { echo "ERR header check $FA/$CL"; exit 1; }
"$B" frame --name "$F" >/dev/null; "$B" js '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(x=>x.innerText.trim()=="Action");t.click();return 1})()' >/dev/null; sleep 4
bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_setn.sh "$F" "$FS" "$DT" >/dev/null
devframe; "$B" frame --name "$F" >/dev/null
"$B" js "(()=>{const e=[...document.querySelectorAll('input')].find(x=>x.name&&x.name.endsWith('$FS'));if(e)e.blur();const b=[...document.querySelectorAll('button')].find(x=>x.offsetParent&&x.innerText.trim()=='Save');b.click();return 1})()" >/dev/null; sleep 7
"$B" js "(()=>{const e=[...document.querySelectorAll('.iconError,.errorText,.inlineError')].filter(x=>x.offsetParent&&x.innerText.trim()).map(x=>x.innerText.trim().slice(0,200));const v=[...document.querySelectorAll('input')].find(x=>x.name&&x.name.endsWith('$FS'));return JSON.stringify({err:e.slice(0,3),dirty:pega.u.d.isFormDirty(true),value:v?v.value:'nofield'})})()" | tail -1 | sed "s/^/$FA: /"
