#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dt_table_read.sh DTNAME CLASS — READ-ONLY: open a decision table by class+name (rule resolution), print header RS,
# check-out state, Table rows (cell text) and Pages & Classes. (2026-11-11)
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
DT="$1"; CL="$2"
devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${CL}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${DT}" | tr "[:lower:]" "[:upper:]")','Rule-Declare-DecisionTable');1" >/dev/null; sleep 10
F=$(devframe; mjs "[...document.querySelectorAll('iframe')].filter(f=>/PegaGadget/.test(f.name)).map(f=>{try{const t=f.contentDocument.body.innerText.replace(/\\s+/g,' ');return /Decision Table/.test(t)&&new RegExp('ID: ?$DT RS').test(t)&&f.getBoundingClientRect().height>0?f.name:''}catch(e){return ''}}).filter(Boolean).pop()||'nf'")
[ "$F" = nf ] && { echo "ERR open $DT"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null
echo "$DT [$F] $(mjs '(document.body.innerText.replace(/\s+/g," ").match(/RS: ?\S+/)||["?"])[0]') buttons: $(mjs '[...document.querySelectorAll("button")].filter(x=>x.getClientRects().length).map(x=>x.innerText.trim()).filter(Boolean).slice(0,5).join(",")')"
mjs '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Table");if(t)t.click();return 1})()' >/dev/null; sleep 3
mjs '[...document.querySelectorAll("tr")].filter(r=>r.getClientRects().length&&r.querySelector("nobr")&&!r.querySelector("tr")).map(r=>[...r.querySelectorAll("nobr")].map(n=>n.innerText.trim()).join(" | ")).filter(x=>x.replace(/[ |]/g,"")).join(" ;; ")'
echo "P&C: $(mjs '[...document.querySelectorAll("input")].filter(x=>/PagesAndClasses\$l\d+\$ppyPagesAndClasses(Page|Class)$/.test(x.name||"")).map(x=>x.value).join(" / ")')"
