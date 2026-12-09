#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_role_dependent.sh ROLE DEPENDENTROLE — Save As an Access Role Name into PEGA_RS/PEGA_RSV (same name; skipped if it already
# resolves there), add DEPENDENTROLE under "Manage dependent roles" (if missing), Save, read back the dependents, close own tabs.
# developer-approved security change (2026-11-11, option A: app role → PegaRULES:User4 / WorkMgr4). Read-back printed.
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/dsf.env; . "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
R="$1" D="$2"; fr(){ devframe; mjs "[...document.querySelectorAll('iframe')].filter(f=>{try{return f.getBoundingClientRect().height>0&&new RegExp('ID: $R RS: ?$1').test(f.contentDocument.body.innerText.replace(/\\s+/g,' '))}catch(e){return false}}).map(f=>f.name).pop()||'nf'"; }
devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${R}" | tr "[:lower:]" "[:upper:]")','Rule-Access-Role-Name');1" >/dev/null; sleep 9
F=$(fr "$PEGA_RS:$PEGA_RSV")
if [ "$F" = nf ]; then
  S=$(fr "\\\\S+"); [ "$S" = nf ] && { echo "ERR open $R"; exit 1; }
  devframe; "$B" frame --name "$S" >/dev/null; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Save as");if(!b)return 0;b.click();return 1})()' | grep -q 1 || { echo "ERR no Save as on $R"; exit 1; }; sleep 9
  G=""; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)&&f.getBoundingClientRect().height>0).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name "$f" >/dev/null; mjs '/^\s*Save As /.test(document.body.innerText)?1:0' | grep -q 1 && { G=$f; break; }; done
  [ -z "$G" ] && { echo "ERR Save As form"; exit 1; }
  devframe; "$B" frame --name "$G" >/dev/null
  chk=$(mjs "(()=>{const t=document.body.innerText.replace(/\\s+/g,' ');const s=n=>{const e=[...document.querySelectorAll('select')].find(x=>x.name.endsWith(n));return e?e.value:'?'};return (t.indexOf('Identifier $R')>=0?'id-ok':'id-BAD')+' '+s('ppyRuleSet')+' '+s('ppyRuleSetVersion')})()")
  [ "$chk" = "id-ok $PEGA_RS $PEGA_RSV" ] || { echo "ERR Save As form: $chk (left open)"; exit 1; }
  mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Create and open"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 14
  F=$(fr "$PEGA_RS:$PEGA_RSV"); [ "$F" = nf ] && { echo "ERR copy not open"; exit 1; }
fi
devframe; "$B" frame --name "$F" >/dev/null
dlg(){ mjs '(()=>{const a=[...document.querySelectorAll("a,button")].find(x=>x.offsetParent&&x.innerText.trim()=="Manage dependent roles");a.click();return 1})()' >/dev/null; sleep 4; }
dlg; have=$(mjs '(()=>{const d=[...document.querySelectorAll("[role=dialog],.modal-content,#modalWrapper")].filter(x=>x.getBoundingClientRect().height>0).pop();return [...d.querySelectorAll("input")].map(i=>i.value).filter(Boolean).join(",")})()')
if echo ",$have," | grep -q ",$D,"; then mjs '(()=>{const d=[...document.querySelectorAll("[role=dialog],.modal-content,#modalWrapper")].filter(x=>x.getBoundingClientRect().height>0).pop();[...d.querySelectorAll("button")].find(x=>x.innerText.trim()=="Cancel").click();return 1})()' >/dev/null; sleep 2
else
  mjs '(()=>{const a=[...document.querySelectorAll("a,button")].find(x=>x.offsetParent&&x.innerText.trim()=="Add dependent role");a.click();return 1})()' >/dev/null; sleep 3
  mjs '(()=>{document.querySelectorAll("[data-pick=dep]").forEach(e=>e.removeAttribute("data-pick"));const d=[...document.querySelectorAll("[role=dialog],.modal-content,#modalWrapper")].filter(x=>x.getBoundingClientRect().height>0).pop();const i=[...d.querySelectorAll("input")].find(x=>/pyAccessRole$/.test(x.name)&&!x.value);i.setAttribute("data-pick","dep");return 1})()' >/dev/null
  "$B" click '[data-pick="dep"]' >/dev/null 2>&1; "$B" type "$D" >/dev/null; sleep 3; "$B" press Tab >/dev/null; sleep 2
  mjs '(()=>{const d=[...document.querySelectorAll("[role=dialog],.modal-content,#modalWrapper")].filter(x=>x.getBoundingClientRect().height>0).pop();[...d.querySelectorAll("button")].find(x=>x.innerText.trim()=="Submit").click();return 1})()' >/dev/null; sleep 4
  mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.getClientRects().length);b.click();return 1})()' >/dev/null; sleep 8
fi
devframe; "$B" frame --name "$F" >/dev/null
st=$(mjs '(()=>{const t=document.body.innerText.replace(/\s+/g," ");return (t.match(/RS: ?\S+/)||[""])[0]+" dirty="+pega.u.d.isFormDirty(true)+" "+((t.match(/This record has[^.]{0,80}/)||["no msg"])[0])})()')
dlg; rb=$(mjs '(()=>{const d=[...document.querySelectorAll("[role=dialog],.modal-content,#modalWrapper")].filter(x=>x.getBoundingClientRect().height>0).pop();const v=[...d.querySelectorAll("input")].map(i=>i.value).filter(Boolean).join(",");[...d.querySelectorAll("button")].find(x=>x.innerText.trim()=="Cancel").click();return v})()')
echo "$R | $st | dependents: $rb"
for i in 1 2; do bash "${PEGA_KIT_TOOLS:?source config/pega.env}"/ds_close_own.sh "${R:0:12}" >/dev/null 2>&1; sleep 1; done
