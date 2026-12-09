#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# mk_persona.sh "<Case type>" <stage-index 0..> "<Persona name>" — MyApp practice instance, developer's GStack Browser.
# 1) App Studio: case type › Personas & Channels › "+ PERSONA" under stage N (sorted left→right) › New persona › name › Submit › header Save.
# 2) Dev Studio: access group MyApp:<NameNoSpaces> › Add portal › WebPortal (default) › Save › XML read-back.
# Proven 2026-11-05 (a specialist persona on stage 0). A persona-only App Studio save did NOT touch the
# case type's flows (Dev Studio routing intact) – still re-check flows when unsure. Needs PEGA_TAB=<own Dev/App Studio tab>.
CT="$1"; IDX="${2:-0}"; NAME="$3"; [ -z "$NAME" ] && { echo "usage: mk_persona.sh CASETYPE STAGEIDX NAME"; exit 2; }
PFX="${PEGA_APP:?set PEGA_APP = application rule name (access group prefix)}"; AG="$PFX:$(echo "$NAME" | tr -d ' &')"
. ${PEGA_KIT_TOOLS:?source config/pega.env}/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
if [ -z "$SKIP_PERSONA" ]; then
to_appstudio >/dev/null || { echo "ERR appstudio"; exit 1; }; asframe
mjs '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Case Types");e.click();return 1})()' >/dev/null; sleep 8; asframe
mjs "(()=>{const a=[...document.querySelectorAll('a,button,span')].filter(x=>x.offsetParent&&x.childElementCount==0&&x.innerText.trim()=='$CT');(a[0].closest('a,button')||a[0]).click();return 1})()" >/dev/null; sleep 12; asframe
# 2026-11-09: STAGE may be a stage NAME (preferred): the "+ PERSONA" link in that stage's column (left edge within 80 px of the
# stage header; topmost link in the column). The numeric index counts only the TOPMOST link row, and a stage that already has a
# persona moves its link below the card – index 2 once landed on the 3rd EMPTY stage (two personas swapped stages). Use names.
if [[ "$IDX" =~ ^[0-9]+$ ]]; then
r=$(mjs "(()=>{document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const l=[...document.querySelectorAll('a,button')].filter(x=>x.offsetParent&&/PERSONA\$/.test((x.innerText||'').trim()));l.sort((a,b)=>a.getBoundingClientRect().top-b.getBoundingClientRect().top||a.getBoundingClientRect().left-b.getBoundingClientRect().left);const t=l[0]&&l[0].getBoundingClientRect().top;const row=l.filter(x=>Math.abs(x.getBoundingClientRect().top-t)<5);if(!row[$IDX])return 'nolink n='+row.length;row[$IDX].setAttribute('data-pick','per');return 'ok n='+row.length})()")
else
r=$(mjs "(()=>{document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const h=[...document.querySelectorAll('*')].filter(x=>x.offsetParent&&x.childElementCount==0&&(x.innerText||'').trim()=='$IDX');if(!h.length)return 'nostage';h.sort((a,b)=>a.getBoundingClientRect().top-b.getBoundingClientRect().top);const hx=h[0].getBoundingClientRect();const col=h[0].closest('[class*=stage],li,div')||h[0];const cx=col.getBoundingClientRect().left;const l=[...document.querySelectorAll('a,button')].filter(x=>{const r=x.getBoundingClientRect();return x.offsetParent&&/PERSONA\$/.test((x.innerText||'').trim())&&r.top>hx.top&&Math.abs(r.left-cx)<80});l.sort((a,b)=>a.getBoundingClientRect().top-b.getBoundingClientRect().top);if(!l.length)return 'nolink in column $IDX (x='+Math.round(cx)+')';l[0].scrollIntoView({block:'center'});l[0].setAttribute('data-pick','per');return 'ok col x='+Math.round(cx)})()")
fi
case "$r" in ok*) ;; *) echo "ERR persona link: $r"; exit 1;; esac
"$B" click '[data-pick="per"]' >/dev/null 2>&1; sleep 4; asframe
mjs "(()=>{document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const e=[...document.querySelectorAll('*')].filter(x=>x.offsetParent&&x.childElementCount==0&&(x.innerText||'').trim()=='New persona')[0];if(!e)return 0;(e.closest('a,li,button')||e).setAttribute('data-pick','np');return 1})()" | grep -q 1 || { echo "ERR no New persona"; exit 1; }
"$B" click '[data-pick="np"]' >/dev/null 2>&1; sleep 4; asframe
[ "$(mjs 'document.activeElement.name||""')" = '$PD_pzPersonaDetails$ppyLabel' ] || { echo "ERR name focus"; close_dialog; exit 1; }
"$B" type "$NAME" >/dev/null; sleep 1
[ "$(mjs 'document.querySelector("[role=dialog] [name$=\"pzPersonaDetails$ppyLabel\"]")?.value')" = "$NAME" ] || { echo "ERR name value"; close_dialog; exit 1; }
mbtn Submit >/dev/null; sleep 8; asframe
mjs 'document.body.innerText.replace(/\s+/g," ").match(/Personas & Channels.{0,1200}/)?.[0]' | grep -qF "$NAME" || { echo "ERR persona not on lifecycle"; exit 1; }   # window was 160 → false ERR with 4+ personas
hdr_save >/dev/null; sleep 8; asframe
e=$(mjs 'document.body.innerText.replace(/\s+/g," ").match(/(error|failed|cannot be blank)[^.]{0,140}/i)?.[0]||""'); [ -n "$e" ] && { echo "ERR save: $e"; exit 1; }
echo "PERSONA $NAME on $CT stage $IDX saved"
fi
# --- Dev Studio: WebPortal on the access group
. $KIT_ROOT/scripts/dsf-lib.sh >/dev/null 2>&1; to_devstudio >/dev/null 2>&1; sleep 4
"$B" frame main >/dev/null; mjs '(()=>{document.querySelectorAll("[data-pick]").forEach(e=>e.removeAttribute("data-pick"));const a=[...document.querySelectorAll("a[title=\"Currently open\"]")].filter(x=>x.offsetParent);if(!a.length)return 0;a[0].setAttribute("data-pick","co");return 1})()' >/dev/null; "$B" click '[data-pick="co"]' >/dev/null 2>&1; sleep 3
mjs '(()=>{const e=[...document.querySelectorAll("[role=menuitem],li a")].filter(x=>x.offsetParent&&(x.innerText||"").trim()=="Close All").pop();if(!e)return 0;e.setAttribute("data-pick","ca");return 1})()' >/dev/null; "$B" click '[data-pick="ca"]' >/dev/null 2>&1; sleep 5   # Close All first (same-prefix tabs confuse the lookup)
devframe; "$B" js "pega.desktop.openRule('DATA-ADMIN-OPERATOR-ACCESSGROUP $(echo $AG | tr a-z A-Z)');1" >/dev/null; sleep 7
F=""; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>f.getBoundingClientRect().width>0).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name $f >/dev/null 2>&1 || continue
  [ -n "$(mjs "(document.body.innerText||'').replace(/\s+/g,' ').match(/ID: $AG /)?.[0]||''")" ] && F=$f; done
[ -n "$F" ] || { echo "ERR AG $AG form"; exit 1; }
devframe; "$B" frame --name $F >/dev/null
have=$(mjs '[...document.querySelectorAll("input")].filter(x=>/pyUserPortals\$l\d+\$ppyPortalLayout$/.test(x.name||"")&&x.value).map(x=>x.value).join(",")')
if [ -z "$have" ]; then
  mjs '(()=>{const a=[...document.querySelectorAll("a")].find(x=>x.getBoundingClientRect().width>0&&(x.textContent||"").trim()=="Add portal");if(!a)return 0;a.click();return 1})()' >/dev/null; sleep 3
  bash ${PEGA_KIT_TOOLS:?source config/pega.env}/ds_setn.sh $F 'pyUserPortals$l1$ppyPortalLayout' 'WebPortal' >/dev/null 2>&1; sleep 2
  ds_btn $F Save >/dev/null; sleep 8
fi
O=/private/tmp/dsf-ag-$$.xml; DSF_XML_OUT=$O bash $DSF/ds_xml.sh $F >/dev/null 2>&1
python3 -I - $O "$AG" "$PFX" <<'PY'
import re,sys
t=open(sys.argv[1]).read()
print('AG',sys.argv[2],'updated',re.findall(r'<pxUpdateDateTime>([^<]*)',t)[:1],'| portals',re.findall(r'<pyPortalLayout>([^<]*)',t),'| roles',sorted(set(re.findall(sys.argv[3]+r':[A-Za-z]+Managed',t))))
PY
rm -f $O
