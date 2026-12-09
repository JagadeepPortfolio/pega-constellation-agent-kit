#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_flow_shapes.sh FLOWID — READ-ONLY: open a Region Review flow in Dev Studio and print each labelled shape's
# properties (Decision: type + rule; Utility/Change stage: target stage; Assignment: name). Every dialog is CANCELLED.
# Connectors carry no canvas label, so their results/set-properties are not read here (prove them with a test run).
# Proven 2026-11-03 on a review flow (trial instance). Usage: bash $DSF/ds_flow_shapes.sh ReviewFlow
# ALLF=true bash $DSF/ds_flow_shapes.sh ReviewFlow  → also dumps EVERY field of Assignment dialogs (routing).
FLOW="$1"; [ -z "$FLOW" ] && { echo "usage: ds_flow_shapes.sh FLOWID"; exit 2; }
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
pega_tab || exit 1; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] || to_devstudio >/dev/null
devframe; "$B" js "(()=>{const t=[...document.querySelectorAll('[role=tab]')].filter(x=>x.offsetParent&&x.innerText.trim()==='$FLOW');if(t.length){t[0].click();return 'tab'}return 'none'})()" | tail -1 | grep -q tab || {
  ds_search "$FLOW" >/dev/null; devframe
  "$B" js "(()=>{const a=[...document.querySelectorAll('a')].filter(x=>x.offsetParent&&x.innerText.trim()==='$FLOW');if(!a.length)return 'nolink';a[0].click();return 'ok'})()" | tail -1 | grep -q ok || { echo "ERR flow $FLOW not found"; exit 1; }; }
sleep 10
F=""; devframe; for f in $("$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "/Flow: [^\\n]*\\n[\\s\\S]{0,200}ID:\\s*$FLOW\\b/.test(document.body&&document.body.innerText||'')||/ID:\\s*$FLOW\\s/.test((document.body&&document.body.innerText||'').replace(/\\s+/g,' '))" | tail -1 | grep -q true && { F=$f; break; }; done
[ -n "$F" ] || { echo "ERR flow frame"; exit 1; }
go(){ devframe; "$B" frame --name "$F" >/dev/null; }
go; echo "$("$B" js '((document.body.innerText||"").replace(/\s+/g," ").match(/Flow: .{0,40}?CL: \S+ ID: \S+ RS: \S+/)||["?"])[0]' | tail -1)"
# one entry per labelled shape group (duplicate labels like "Change to a specific stage" are visited separately)
n=$("$B" js '(()=>{const gs=[...new Set([...document.querySelectorAll("svg text")].map(t=>t.closest("g")).filter(Boolean))].filter(g=>g.textContent.replace(/\s+/g," ").trim().length>2);window.__fg=gs;return gs.length})()' | tail -1)
for i in $(seq 0 $((n-1))); do go
  L=$("$B" js "(()=>{const gs=[...new Set([...document.querySelectorAll('svg text')].map(t=>t.closest('g')).filter(Boolean))].filter(g=>g.textContent.replace(/\\s+/g,' ').trim().length>2);const g=gs[$i];if(!g)return '';const t=g.querySelector('text');const r=t.getBoundingClientRect();['mousedown','mouseup','click','mousedown','mouseup','click','dblclick'].forEach(nm=>g.dispatchEvent(new MouseEvent(nm,{bubbles:true,clientX:r.x+5,clientY:r.y+5,detail:nm==='dblclick'?2:1})));return g.textContent.replace(/\\s+/g,' ').trim()})()" | tail -1)
  sleep 4; go
  r=$("$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog],.modal-dialog")].filter(x=>x.offsetParent&&/(Decision|Utility|Assignment|Connector|Data Page|Data Transform)/.test(x.innerText)).pop();if(!m)return "-";const kind=(m.innerText.match(/(Decision|Utility|Assignment|Connector|Save Data Page|Run Data Transform|Data Transform|Data Page)[^:\n]*:?/)||["?"])[0];const kind0=kind;const ALLF='"${ALLF:-false}"';const v=[...m.querySelectorAll("input,select")].filter(x=>x.type!="hidden"&&(x.type=="radio"?x.checked:x.type=="checkbox"?true:(x.value||"").trim())&&(ALLF&&/^(Assignment|Connector|Utility|Decision|Run|Data)/.test(kind0)||/MOName|DecisionClass|Implementation|GotoStage|FlowActionName|ActionName|Condition|Result|Likelihood|DataPage|DTName|DataTransform|Param|pyValue|pyName/.test(x.name||""))).map(x=>(x.name||"").split("$ppy").pop()+"="+(x.tagName=="SELECT"?(x.options[x.selectedIndex]||{}).text:x.type=="checkbox"?(x.checked?"[x]":"[ ]"):x.value));const b=[...m.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()==="Cancel");b&&b.click();return kind+" "+v.join(" ; ")})()' | tail -1)
  [ "$r" != "-" ] && echo "  #$i [$L] $r"; sleep 2; done
