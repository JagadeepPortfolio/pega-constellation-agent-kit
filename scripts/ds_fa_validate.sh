#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_fa_validate.sh FLOWACTION CLASS VALIDATERULE — open a flow action (Dev Studio search, row type "Flow Action" + CLASS),
# 2026-11-09: no longer closes all Dev Studio tabs by default (the strip is shared with the developer); set ALLOW_CLOSEALL=1 to restore.
# set Validation tab › Validate (pyValidateActivity) = VALIDATERULE, Save, print the saved value. Proven 2026-11-07 (MyApp2).
. "$KIT_ROOT/scripts/dsf-lib.sh" >/dev/null 2>&1
FA="$1"; CL="$2"; VR="$3"
closeall(){ pega_tab >/dev/null; devframe; "$B" js '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(a)a.click();return 1})()' >/dev/null; sleep 2; "$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(m)m.click();return 1})()' >/dev/null; sleep 3; }
pega_tab >/dev/null; devframe
d=$("$B" js '(()=>{const o=[];document.querySelectorAll("iframe").forEach(f=>{try{if(f.contentWindow.pega.u.d.isFormDirty(true))o.push(f.name)}catch(e){}});return o.join(",")})()' | tail -1); [ -n "$d" ] && { echo "STOP dirty $d"; exit 1; }
[ -n "$ALLOW_CLOSEALL" ] && closeall; devframe; "$B" js "pega.desktop.openRuleByClassAndName('$(printf %s "${CL}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${FA}" | tr "[:lower:]" "[:upper:]")','Rule-Obj-FlowAction');1" >/dev/null 2>&1; sleep 9   # (insName "CLASS!NAME", objClass) – search was unreliable for "Create"
F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].find(f=>{try{const t=f.contentDocument.body.innerText.replace(/\\s+/g,' ');return /Flow Action:/.test(t)&&new RegExp('ID: ?$FA( |\$)').test(t)&&t.indexOf('CL: $CL')>=0}catch(e){return false}});return f?f.name:'nf'})()" | tail -1); [ "$F" = nf ] && { echo "ERR header check $FA/$CL"; exit 1; }
"$B" frame --name "$F" >/dev/null; "$B" js '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(x=>x.innerText.trim()=="Validation");t.click();return 1})()' >/dev/null; sleep 4
bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_setn.sh "$F" "ppyValidateActivity" "$VR" >/dev/null
devframe; "$B" frame --name "$F" >/dev/null
"$B" js '(()=>{const e=[...document.querySelectorAll("input")].find(x=>/ppyValidateActivity$/.test(x.name));e.blur();const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Save");b.click();return 1})()' >/dev/null; sleep 7
"$B" js '(()=>{const e=[...document.querySelectorAll(".iconError,.errorText,.inlineError")].filter(x=>x.offsetParent&&x.innerText.trim()).map(x=>x.innerText.trim().slice(0,200));return JSON.stringify({err:e.slice(0,3),dirty:pega.u.d.isFormDirty(true),validate:[...document.querySelectorAll("input")].find(x=>/ppyValidateActivity$/.test(x.name)).value})})()' | tail -1 | sed "s/^/$FA: /"
