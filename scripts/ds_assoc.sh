#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_assoc.sh NAME SOURCECLASS "TARGET LABEL" TARGETCLASS FKPROP [TARGETKEYLABEL] — create an Association (Data Model › Association)
# e.g. ds_assoc.sh Asset MyOrg-Data-AssetRegion "Asset" MyOrg-Data-Asset AssetGUID "Globally unique ID"
# The three fields are autocompletes: type, then REAL-click the marked suggestion row (synthetic picks don't stick). Verify in the XML:
# pyForeignKeys/pyKeyName = FKPROP and pyClassKeysList/pyKeyName = pyGUID. Report columns/filters then use NAME.<prop>; DX select uses "NAME:<prop>".
# Steps proven by hand 2026-11-05 (AssetRegion → Asset); script assembled afterwards, not yet run end-to-end as a script.
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh"
N="$1"; SRC="$2"; TL="$3"; TC="$4"; FK="$5"; KL="${6:-Globally unique ID}"; [ -z "$FK" ] && { sed -n 2,3p "$0"; exit 2; }
bash "$DSF"/ds_rule_create.sh "Data Model" "Association" "$N" "$SRC" | tail -1
F=$(ds_resolve "$N") || exit 1
pick(){ # pick SUFFIX TYPED ROWREGEX
  bash "$DSF"/ds_setn.sh "$F" "$1" "$2" notab >/dev/null; sleep 3; devframe; "$B" frame --name "$F" >/dev/null
  r=$(mjs "(()=>{document.querySelectorAll('[data-pick=ac]').forEach(x=>x.removeAttribute('data-pick'));const rows=[...document.querySelectorAll('tr,li,[role=option]')].filter(x=>x.getBoundingClientRect().height>0&&(x.innerText||'').length<150&&new RegExp('$3').test((x.innerText||'').replace(/\\s+/g,' ').trim())&&x.closest('[class*=autocomplete],[class*=ac-],[role=listbox],#po0,.autocomplete-results,[id*=pyACParams]'));if(!rows.length)return 'nf';rows[rows.length-1].setAttribute('data-pick','ac');return 'ok'})()")
  [ "$r" = ok ] || { echo "ERR no suggestion for $2 (/$3/)"; return 1; }; "$B" click '[data-pick="ac"]' >/dev/null 2>&1; sleep 4; }
pick 'pyTargetClassLabel' "$TL" "^$TL $TC\$" || exit 1
pick 'pyForeignKeys$l1$ppyKeyValue' "$FK" "(^| )$FK\$" || exit 1
pick 'pyClassKeysList$l1$ppyKeyValue' "${KL:0:4}" "^$KL " || exit 1
devframe; "$B" frame --name "$F" >/dev/null; mjs '[...document.querySelectorAll("input")].filter(e=>/KeyValue$|TargetClassLabel$/.test(e.name)).map(e=>e.name.replace(/^.*pySimpleJoin\$p/,"")+"="+e.value).join(" ; ")'
ds_btn "$F" Save >/dev/null; sleep 8; ds_banner "$F"
DSF_XML_OUT=/private/tmp/dsf-assoc.xml bash "$DSF"/ds_xml.sh "$F" >/dev/null && { grep -oE '<pyKeyName>[^<]*</pyKeyName>|<pyTargetClass>[^<]*</pyTargetClass>' /private/tmp/dsf-assoc.xml | tr '\n' ' '; echo; rm -f /private/tmp/dsf-assoc.xml; }
