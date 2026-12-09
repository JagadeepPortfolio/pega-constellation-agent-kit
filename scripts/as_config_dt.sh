#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_config_dt.sh "APP NAME" "CONFIG SET" "CASE TYPE" "NAME" "DESCRIPTION" "EMBED FIELD LABEL" "COL|COMPARATOR" ...
#   e.g. bash "$PEGA_KIT_TOOLS"/as_config_dt.sh "My App" "Review Criteria" "Request Review" "Approval threshold" \
#          "Threshold per region and tier" "Assessment" "Region|Equal to" "Tier|Equal to" "Score|Greater than"
# App Studio › Settings › Configurations › Add configuration in CONFIG SET, scope Case type › CASE TYPE, Type Text,
# value "Calculated value from decision table" → Create new Decision Table → Configure (gear) → Add columns
# (fields picked by expanding EMBED in the column list; comparator per column) → Submit columns.
# STOPS with the table designer open: the grid cells are not plain inputs, so the developer types the rows, then Submit ×2.
# If the configuration must live in another (e.g. delegated) ruleset: re-login, Save As into it in Dev Studio, check in, delete the original copy.
# Proven step by step on Infinity '25 (2026-11-03). Dev/trial instance only.
APP="$1"; SET="$2"; CT="$3"; shift 3
NAME="$1"; DESC="$2"; EMB="$3"; shift 3
{ [ -z "$CT" ] || [ -z "$EMB" ] || [ $# -lt 1 ]; } && { echo "usage: as_config_dt.sh APP SET CASETYPE NAME DESC EMBED 'COL|CMP'..." >&2; exit 2; }
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1
fail(){ echo "FAIL: $*"; "$B" screenshot "$PEGA_EVIDENCE_DIR"/as_config_dt-fail.png >/dev/null 2>&1; exit 1; }
W='const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);all.forEach(e=>e.removeAttribute&&e.removeAttribute("data-pick"));const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};'
setsel(){ mjs "(()=>{$W const s=all.filter(e=>e.tagName==='SELECT'&&vis(e)&&[...e.options].some(o=>o.text==='$1'));if(s.length!=1)return 'x'+s.length;const o=[...s[0].options].find(x=>x.text==='$2');s[0].value=o.value;s[0].dispatchEvent(new Event('input',{bubbles:true,composed:true}));s[0].dispatchEvent(new Event('change',{bubbles:true,composed:true}));return 'set '+s[0].options[s[0].selectedIndex].text})()"; }
pickopt(){ mjs "(()=>{$W const o=all.filter(e=>vis(e)&&e.getAttribute&&/option|treeitem/.test(e.getAttribute('role')||'')&&e.textContent.trim()===$(printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))'));if(o.length!=1)return 'x'+o.length;o[0].setAttribute('data-pick','opt');return 'ok'})()"; }
D='const d=all.filter(e=>e.getAttribute&&e.getAttribute("role")==="dialog"&&vis(e)&&/Add columns/.test(e.textContent)&&/Comparator/.test(e.textContent)).pop();'

require_app "$APP" || exit 1
pega_tab; to_appstudio >/dev/null; asframe
mjs '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Settings");e.click();return 1})()' >/dev/null; sleep 4; asframe
mjs '(()=>{document.querySelectorAll("[data-pick]").forEach(e=>e.removeAttribute("data-pick"));const a=[...document.querySelectorAll("a,li,span,div")].filter(x=>x.offsetParent&&x.childElementCount==0&&(x.innerText||"").trim()==="Configurations");(a[0].closest("a,li")||a[0]).setAttribute("data-pick","cfg");return 1})()' >/dev/null
"$B" click '[data-pick="cfg"]' >/dev/null 2>&1; sleep 8; asframe
ref=$("$B" snapshot 2>&1 | grep -E '\[button\] "Add configuration"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || fail "no Add configuration"
"$B" click "$ref" >/dev/null 2>&1; sleep 6; asframe
S(){ "$B" snapshot 2>&1 | sed -n '/dialog\] "Create Configuration"/,/button\] "Submit"/p'; }
for kv in "Name\\*|$NAME" "Description\\*|$DESC"; do lab=${kv%%|*}; v=${kv#*|}; ref=$(S | grep -E "textbox\] \"$lab\"" | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || fail "no $lab"; "$B" click "$ref" >/dev/null 2>&1; "$B" type "$v" >/dev/null; sleep 1; done
ref=$(S | grep -E 'combobox\] "Configuration set\*"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 3; "$B" type "$SET" >/dev/null; sleep 6
# the set suggestions load late: if "No results found", clear and retype (seen 2026-11-03)
ref=$("$B" snapshot 2>&1 | grep -F "treeitem] \"$SET\"" | grep -oE "@e[0-9]+" | head -1)
if [ -z "$ref" ]; then sb=$("$B" snapshot 2>&1 | grep -E 'searchbox\] "Configuration set"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$sb" >/dev/null 2>&1; "$B" press Meta+A >/dev/null; "$B" press Backspace >/dev/null; sleep 2; "$B" type "$SET" >/dev/null; sleep 6; ref=$("$B" snapshot 2>&1 | grep -F "treeitem] \"$SET\"" | grep -oE "@e[0-9]+" | head -1); fi
[ -n "$ref" ] || fail "set suggestion"; "$B" click "$ref" >/dev/null 2>&1; sleep 3; asframe
echo "scope: $(setsel "Application" "Case type")"; sleep 3; asframe
echo "case type: $(setsel "$CT" "$CT")"; sleep 3; asframe
echo "value: $(setsel "Calculated value from decision tree" "Calculated value from decision table")"; sleep 4; asframe
ref=$(S | grep -E 'combobox\] "Select\.\.\."' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || fail "no table picker"; "$B" click "$ref" >/dev/null 2>&1; sleep 3
ref=$("$B" snapshot 2>&1 | grep -E 'treeitem\] "Create new Decision Table"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || fail "no Create new Decision Table"; "$B" click "$ref" >/dev/null 2>&1; sleep 5; asframe
ref=$("$B" snapshot 2>&1 | grep -E 'button\] "Configure decision table"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || fail "no Configure decision table"; "$B" click "$ref" >/dev/null 2>&1; sleep 6; asframe
ref=$("$B" snapshot 2>&1 | grep -E 'button\] "Add columns"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || fail "no Add columns"; "$B" click "$ref" >/dev/null 2>&1; sleep 4; asframe
i=0
for spec in "$@"; do COL="${spec%%|*}"; CMP="${spec#*|}"
  if [ $i -gt 0 ]; then mjs "(()=>{$W $D const b=[...d.querySelectorAll('button')].find(x=>vis(x)&&x.textContent.trim()==='Add column');b.setAttribute('data-pick','addcol');return 1})()" >/dev/null; "$B" click '[data-pick="addcol"]' >/dev/null 2>&1; sleep 2; asframe; fi
  mjs "(()=>{$W $D const b=[...d.querySelectorAll('button')].filter(x=>vis(x)&&x.getAttribute('aria-label')==='Open combobox list');b[$((i*2))].setAttribute('data-pick','colopen');return b.length})()" >/dev/null
  "$B" click '[data-pick="colopen"]' >/dev/null 2>&1; sleep 3; asframe
  r=$(pickopt "$COL"); if [ "$r" != ok ]; then pickopt "$EMB" >/dev/null; "$B" click '[data-pick="opt"]' >/dev/null 2>&1; sleep 3; asframe; r=$(pickopt "$COL"); fi
  [ "$r" = ok ] || fail "column '$COL' ($r)"; "$B" click '[data-pick="opt"]' >/dev/null 2>&1; sleep 2; asframe
  if [ "$CMP" != "Equal to" ]; then
    mjs "(()=>{$W $D const b=[...d.querySelectorAll('button')].filter(x=>vis(x)&&x.getAttribute('aria-label')==='Open combobox list');b[$((i*2+1))].setAttribute('data-pick','cmpopen');return 1})()" >/dev/null
    "$B" click '[data-pick="cmpopen"]' >/dev/null 2>&1; sleep 2; asframe
    r=$(pickopt "$CMP"); [ "$r" = ok ] || r=$(pickopt "$CMP$(echo "$CMP" | sed -E 's/^Not equal to$/!=/;s/^Greater than or equal to$/>=/;s/^Less than or equal to$/<=/;s/^Greater than$/>/;s/^Less than$/</')")   # labels carry the symbol, e.g. 'Less than<'
    [ "$r" = ok ] || fail "comparator '$CMP' ($r)"; "$B" click '[data-pick="opt"]' >/dev/null 2>&1; sleep 2; asframe; fi
  i=$((i+1)); done
echo "columns: $(mjs "(()=>{$W $D return [...d.querySelectorAll('input')].filter(e=>vis(e)&&e.getAttribute('role')==='combobox').map(e=>e.value).join(' | ')})()")"
mjs "(()=>{$W $D const b=[...d.querySelectorAll('button')].filter(x=>vis(x)&&x.textContent.trim()==='Submit');b[0].setAttribute('data-pick','colsub');return 1})()" >/dev/null
"$B" click '[data-pick="colsub"]' >/dev/null 2>&1; sleep 4
echo "READY: table designer open for '$NAME' — developer types the rows, then Submit (table) and Submit (configuration)."
