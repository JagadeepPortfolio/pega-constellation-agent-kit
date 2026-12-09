#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dt_cell.sh DTNAME CLASS 'CELLREGEX' 'NEWVALUE' [NTH] — Decision table (MyAppDelegated, check-out ruleset): open by class+name,
# Check out if needed, Table tab, open the cell whose <nobr> text matches CELLREGEX (NTH match, default last) with dispatched
# mousedown/mouseup/click/dblclick, verify the focused input holds the old text, type NEWVALUE, Tab. Does NOT save/check in:
# use ds_dt_checkin.sh "comment". (recipe proven on a build instance, a decision-style data transform)
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
DT="$1"; CL="$2"; RX="$3"; NV="$4"; NTH="${5:-last}"
fr(){ devframe; "$B" js "[...document.querySelectorAll('iframe')].filter(f=>/PegaGadget/.test(f.name)).map(f=>{try{return /ID: ?$DT RS: ?${DTRS:-MyApp:01-01-04}/.test(f.contentDocument.body.innerText.replace(/\\s+/g,' '))?f.name:''}catch(e){return ''}}).filter(Boolean).pop()||'nf'" | tail -1; }
devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${CL}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${DT}" | tr "[:lower:]" "[:upper:]")','Rule-Declare-DecisionTable');1" >/dev/null; sleep 8; F=$(fr)   # always: also brings an open tab to the front
[ "$F" = nf ] && { echo "ERR open $DT"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null; echo "FORM $(mjs '(document.body.innerText.replace(/\s+/g," ").match(/RS: ?\S+/)||["?"])[0]') [$F]"
mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Check out");if(!b)return "no Check out button (already checked out?)";b.click();return "checked out"})()'; sleep 8
devframe; "$B" frame --name "$F" >/dev/null
mjs '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Table");if(t)t.click();return 1})()' >/dev/null; sleep 3
R=$(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$RX")
r=$(mjs "(()=>{const re=new RegExp($R);const n=[...document.querySelectorAll('nobr')].filter(e=>e.getClientRects().length&&re.test(e.innerText.trim()));if(!n.length)return 'none';const c='$NTH'=='last'?n[n.length-1]:n[parseInt('$NTH')-1];if(!c)return 'nonth:'+n.length;window.__old=c.innerText.trim();const td=c.closest('td');['mousedown','mouseup','click','dblclick'].forEach(t=>{td.dispatchEvent(new MouseEvent(t,{bubbles:true}));c.dispatchEvent(new MouseEvent(t,{bubbles:true}))});return 'ok:'+n.length+':'+window.__old})()"); echo "cell $r"; sleep 3
case "$r" in ok*) ;; *) exit 1;; esac
s=$(mjs '(()=>{const a=document.activeElement;if(a.tagName!="INPUT")return "wrong "+a.tagName;if(a.value.trim()!==window.__old.replace(/^[<>=!]+\s*/,"")&&a.value.trim()!==window.__old)return "value "+a.value;a.select();return "sel"})()'); echo "focus $s"
[ "$s" = sel ] || exit 1
"$B" type "$NV" >/dev/null 2>&1; sleep 2; "$B" press Tab >/dev/null 2>&1; sleep 2
mjs "(()=>{const n=[...document.querySelectorAll('nobr')].filter(e=>e.getClientRects().length&&e.innerText.indexOf($(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$NV"))>=0);return 'now '+n.length+' cell(s) with new value; row: '+(n.length?n[n.length-1].closest('tr').innerText.replace(/\\s+/g,' ').slice(0,160):'-')})()"
