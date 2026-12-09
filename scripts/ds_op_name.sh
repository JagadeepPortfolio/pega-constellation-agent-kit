#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_op_name.sh OPERATOR "Full name" EMAIL — set Operator ID Full name (pyUserName) + email (pyAddresses(Email).pyEmailAddress),
# Save, read back from XML. Opens the operator by key if not open. developer-approved name/email edits only. (2026-11-09)
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/dsf.env; . "$KIT_ROOT"/scripts/dsf-lib.sh >/dev/null 2>&1
OP="$1"; NM="$2"; EM="$3"; pega_tab >/dev/null || exit 1
F=$(ds_open "$OP" "" Data-Admin-Operator-ID) || { echo "ERR open $OP"; exit 1; }
bash "$DSF_SKILL"/ds_setn.sh "$F" 'pyUserName' "$NM" >/dev/null 2>&1
bash "$DSF_SKILL"/ds_setn.sh "$F" 'pyAddresses$gEmail$ppyEmailAddress' "$EM" >/dev/null 2>&1
ds_btn "$F" Save >/dev/null; sleep 6
devframe; "$B" frame --name "$F" >/dev/null; err=$(mjs '(document.body.innerText.match(/(error|invalid|failed)[^\n]{0,120}/i)||[""])[0]')
O=/private/tmp/dsf-op-$$.xml; DSF_XML_OUT=$O bash "$DSF_SKILL"/ds_xml.sh "$F" >/dev/null 2>&1
echo "$OP: name=$(grep -o '<pyUserName>[^<]*' $O|head -1|cut -d'>' -f2) email=$(grep -o '<pyEmailAddress>[^<]*' $O|head -1|cut -d'>' -f2) upd=$(grep -o '<pxUpdateDateTime>[^<]*' $O|head -1|cut -d'>' -f2) ${err:+ERRTEXT: $err}"; rm -f $O
