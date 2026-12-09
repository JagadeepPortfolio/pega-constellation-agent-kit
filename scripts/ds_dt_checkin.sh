#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dt_checkin.sh DTNAME "comment" — Save + Check in the checked-out decision table DTNAME (MyAppDelegated). Prints banner + buttons after.
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
DT="$1"; CM="$2"
F=$(devframe; "$B" js "[...document.querySelectorAll('iframe')].filter(f=>/PegaGadget/.test(f.name)).map(f=>{try{return /ID: ?$DT RS: ?${DTRS:-MyApp:01-01-04}/.test(f.contentDocument.body.innerText.replace(/\\s+/g,' '))?f.name:''}catch(e){return ''}}).filter(Boolean).pop()||'nf'" | tail -1)
[ "$F" = nf ] && { echo "ERR $DT not open"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null
mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Save");b.click();return 1})()' >/dev/null; sleep 8
devframe; "$B" frame --name "$F" >/dev/null; echo "save: $(mjs '(()=>{const m=document.body.innerText.match(/This record[^\n]{0,200}/);return m?m[0]:"no banner"})()')"
[ "$(mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Check in");if(!b)return 0;b.click();return 1})()')" = 1 ] || { echo "no check-in (not a check-out ruleset) – saved only"; exit 0; }; sleep 6
C=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$CM")
mjs "(()=>{const d=[...document.querySelectorAll('[role=dialog],#modalWrapper,.modal-content')].filter(x=>x.getClientRects().length).pop();if(!d)return 'nodialog';const t=d.querySelector('textarea,input[type=text]');t.focus();t.value=$C;t.dispatchEvent(new Event('change',{bubbles:true}));const b=[...d.querySelectorAll('button')].find(x=>x.innerText.trim()=='Check in');b.click();return 'check in clicked'})()"; sleep 9
devframe; "$B" frame --name "$F" >/dev/null; echo "buttons: $(mjs '[...document.querySelectorAll("button")].filter(x=>x.getClientRects().length).map(x=>x.innerText.trim()).filter(Boolean).slice(0,5).join(",")')"
