#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_ag_default_portal.sh AG PORTAL — Dev Studio: open access group AG, tick the "Default" radio (pyIsDefaultPortal) on the row whose
# pyPortalLayout = PORTAL (row must already exist), Save, View XML read-back (pyPortal = default). Then Close All. Needs PEGA_TAB.
# Proven 2026-11-06 on MyApp:Executive → ExecutivePortal (WebPortal stays listed).
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; . "${PEGA_KIT_TOOLS:?source config/pega.env}"/dsf.env; . "$DSF_SKILL"/dsf-lib.sh >/dev/null 2>&1
AG="$1"; PT="$2"; [ -z "$PT" ] && { sed -n 2,3p "$0"; exit 2; }
pega_tab >/dev/null; devframe
mjs '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(!a)return 0;a.click();return 1})()' >/dev/null; sleep 2
mjs '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(!m)return 0;m.click();return 1})()' >/dev/null; sleep 3
devframe; "$B" js "pega.desktop.openRule('DATA-ADMIN-OPERATOR-ACCESSGROUP $(printf %s "${AG}" | tr "[:lower:]" "[:upper:]")');1" >/dev/null; sleep 8
F=""; devframe; for f in $("$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do devframe; "$B" frame --name "$f" >/dev/null; [ "$(mjs "(document.body.innerText||'').replace(/\\s+/g,' ').includes('ID: $AG ')?'hit':''")" = hit ] && F=$f; done
[ -z "$F" ] && { echo "ERR $AG not opened"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null
r=$("$B" js "(()=>{const rs=[...document.querySelectorAll('input[type=radio]')].filter(e=>/pyIsDefaultPortal\$/.test(e.name||''));const t=rs.find(r=>{let p=r;for(let i=0;i<8&&p;i++){p=p.parentElement;const x=p&&p.querySelector('input[name\$=pyPortalLayout]');if(x)return x.value=='$PT'}return false});if(!t)return 'norow';t.setAttribute('data-pick','defp');return 'ok'})()" | tail -1)
[ "$r" = ok ] || { echo "ERR $AG: no row for $PT ($r)"; exit 1; }
"$B" click '[data-pick="defp"]' >/dev/null 2>&1; sleep 2
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 8
O=/private/tmp/dsf-ag-default.xml; : > $O; DSF_XML_OUT=$O bash "$DSF_SKILL"/ds_xml.sh "$F" >/dev/null 2>&1
python3 -I - $O "$AG" <<'PY'
import re,sys
t=re.sub(r"\s+"," ",open(sys.argv[1]).read())
print('AG',sys.argv[2],'| upd',re.findall(r'<pxUpdateDateTime>([^<]*)',t)[:1],'| portals',re.findall(r'<pyPortalLayout>([^<]*)',t),'| DEFAULT',re.findall(r'<pyPortal>([^<]*)',t)[:1])
PY
