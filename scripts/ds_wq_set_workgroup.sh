#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_wq_set_workgroup.sh QUEUE WORKGROUP — set a work queue's Work group (Data-Admin-WorkBasket.pyWorkGroup), Save, XML read-back.
# Security/admin record: run only with the developer's explicit yes. (2026-11-09: MyApp2 queues default@MyOrg_MyApp → default@MyOrg_MyApp2 so the
# Constellation Todo widget, source D_pyWorkBasketsInDefaultWorkGroup, lists them for operators whose default work group is default@MyOrg_MyApp2.)
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/dsf.env"; . "$KIT_ROOT"/scripts/dsf-lib.sh >/dev/null 2>&1
Q="$1" WG="$2"; [ -z "$WG" ] && { echo "usage: ds_wq_set_workgroup.sh QUEUE WORKGROUP"; exit 2; }
pega_tab >/dev/null || exit 1; case "$("$B" url)" in *"${PEGA_HOST:?set PEGA_HOST (config/pega.env)}"*) ;; *) echo "ERR wrong host"; exit 1;; esac
devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${Q}" | tr "[:lower:]" "[:upper:]")','Data-Admin-WorkBasket');1" >/dev/null; sleep 7
F=""; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>f.getBoundingClientRect().width>0).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  mjs "/Work Queue:[\\s\\S]{0,80}ID:\\s+${Q//./\\.}\\s/.test(document.body.innerText)?'y':''" | grep -q y && F=$f; done
[ -n "$F" ] || { echo "ERR form $Q"; exit 1; }
bash "$DSF_SKILL"/ds_setn.sh "$F" 'pyWorkGroup' "$WG" >/dev/null 2>&1; devframe; "$B" frame --name "$F" >/dev/null
echo "before save: $(mjs 'document.getElementsByName("$PRH_1$ppyWorkGroup")[0].value')"
ds_btn "$F" Save >/dev/null; sleep 7; devframe; "$B" frame --name "$F" >/dev/null
echo "save: $(mjs '(()=>{const t=document.body.innerText.replace(/\s+/g," ");return (t.match(/(error|cannot|invalid|not valid|does not exist)[^.]{0,140}/i)||["no error"])[0]})()')"
O=$PEGA_EVIDENCE_DIR/2026-11-09-app2-runtime/WB-$Q-after.xml; DSF_XML_OUT=$O bash "$DSF_SKILL"/ds_xml.sh "$F" >/dev/null 2>&1
echo "READBACK $Q: $(grep -o -E '<(pyWorkGroup|pxUpdateDateTime)>[^<]*' "$O" | tr '\n' ' ')"
