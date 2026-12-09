#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_op_wbfirst.sh OPERATOR — Dev Studio: open operator, Work tab, tick "Get from work queues first" (pyWorkbasketFirst), Save,
# View XML read-back (pyWorkbasketFirst, pyMergeWorkbaskets, work queues). Needs PEGA_TAB. Created 2026-11-06 (T-SEC-13 / T-SEC-06 step 18).
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; . "${PEGA_KIT_TOOLS:?source config/pega.env}"/dsf.env; . "$DSF_SKILL"/dsf-lib.sh >/dev/null 2>&1
OP="$1"; [ -z "$OP" ] && { sed -n 2,3p "$0"; exit 2; }
pega_tab >/dev/null; devframe
mjs '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(!a)return 0;a.click();return 1})()' >/dev/null; sleep 2
mjs '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(!m)return 0;m.click();return 1})()' >/dev/null; sleep 3
devframe; "$B" js "pega.desktop.openRule('DATA-ADMIN-OPERATOR-ID $(printf %s "${OP}" | tr "[:lower:]" "[:upper:]")');1" >/dev/null; sleep 8
F=""; devframe; for f in $("$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do devframe; "$B" frame --name "$f" >/dev/null; [ "$(mjs "(document.body.innerText||'').replace(/\\s+/g,' ').includes('ID: $OP')?'hit':''")" = hit ] && F=$f; done
[ -z "$F" ] && { echo "ERR $OP not opened"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null
mjs '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(e=>e.getBoundingClientRect().height>0&&e.innerText.trim()=="Work");t.click();return 1})()' >/dev/null; sleep 3
r=$(mjs '(()=>{const c=[...document.querySelectorAll("input[type=checkbox]")].find(e=>/pyWorkbasketFirst$/.test(e.name||""));if(!c)return "nocb";if(c.checked)return "already";c.setAttribute("data-pick","wbf");return "ok"})()')
[ "$r" = ok ] && { "$B" click '[data-pick="wbf"]' >/dev/null 2>&1; sleep 2; }
[ "$r" = nocb ] && { echo "ERR $OP checkbox not found"; exit 1; }
mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 8
O=/private/tmp/dsf-op-wbf.xml; : > $O; DSF_XML_OUT=$O bash "$DSF_SKILL"/ds_xml.sh "$F" >/dev/null 2>&1
python3 -I - $O "$OP" <<'PY'
import re,sys
t=re.sub(r"\s+"," ",open(sys.argv[1]).read())
print('OP',sys.argv[2],'| upd',re.findall(r'<pxUpdateDateTime>([^<]*)',t)[:1],'| WorkbasketFirst',re.findall(r'<pyWorkbasketFirst>([^<]*)',t)[:1],'| Merge',re.findall(r'<pyMergeWorkbaskets>([^<]*)',t)[:1],'| queues',re.findall(r'<pyWorkBasketName>([^<]*)',t))
PY
