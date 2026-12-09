#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_ag_read.sh AG [AG...] — READ-ONLY: open each access group (openRule DATA-ADMIN-OPERATOR-ACCESSGROUP <AG>), View XML, print
# update time, portals (pyUserPortals/pyPortalLayout, first = default), roles, then Close All. Needs PEGA_TAB. Created 2026-11-06 (T-SEC-11).
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; . "${PEGA_KIT_TOOLS:?source config/pega.env}"/dsf.env; . "$DSF_SKILL"/dsf-lib.sh >/dev/null 2>&1
pega_tab >/dev/null
for AG in "$@"; do devframe; "$B" js "pega.desktop.openRule('DATA-ADMIN-OPERATOR-ACCESSGROUP $(printf %s "${AG}" | tr "[:lower:]" "[:upper:]")');1" >/dev/null; sleep 7
  F=""; devframe; for f in $("$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do devframe; "$B" frame --name "$f" >/dev/null; t=$(mjs "(document.body.innerText||'').replace(/\\s+/g,' ').includes('ID: $AG ')?'hit':''"); [ "$t" = hit ] && F=$f; done
  [ -z "$F" ] && { echo "AG $AG: not opened"; continue; }
  O=/private/tmp/dsf-ag-read.xml; : > $O; DSF_XML_OUT=$O bash "$DSF_SKILL"/ds_xml.sh "$F" >/dev/null 2>&1
  python3 -I - $O "$AG" <<'PY'
import re,sys
t=re.sub(r"\s+"," ",open(sys.argv[1]).read())
print('AG',sys.argv[2],'| upd',re.findall(r'<pxUpdateDateTime>([^<]*)',t)[:1],'| portals',re.findall(r'<pyPortalLayout>([^<]*)',t),'| roles',sorted(set(re.findall(r'<pyUserRoles>([^<]*)',t)+re.findall(r'([A-Z][A-Za-z]*:[A-Za-z]+Managed)',t)+re.findall(r'(PegaRULES:[A-Za-z0-9]+)',t))))
PY
done
devframe; mjs '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(!a)return 0;a.click();return 1})()' >/dev/null; sleep 2
mjs '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(!m)return 0;m.click();return 1})()' >/dev/null; sleep 2
