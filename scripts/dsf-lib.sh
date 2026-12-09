set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dsf-lib.sh — shared helpers for the pega-devstudio-forms scripts (Pega Infinity '25 Dev Studio, gstack browse daemon).
# Built on pega-browser-automation/scripts/pega-lib.sh ($B, devframe, gadget, jsawait). Source it from a script:  . "$(dirname "${BASH_SOURCE[0]:-$0}")/dsf-lib.sh"
# Project settings (env): PEGA_CTX (application context radio value, e.g. MYAPP!01.01.01), PEGA_RS (ruleset), PEGA_RSV (ruleset version).
DSF="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" 2>/dev/null && pwd)"; [ -d "$DSF" ] || DSF="$KIT_ROOT/scripts"
. "$DSF/dsf.env" || return 1 2>/dev/null || exit 1   # config check (was done by the tools/pega wrappers)
. "$KIT_ROOT/scripts/pega-lib.sh"
mjs(){ "$B" js "$1" 2>&1 | tail -1; }   # run JS in the current frame, print the LAST line only (join multi-line output with " ;; ")
modal(){ mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();return m?m.innerText.replace(/\s+/g,' ').slice(0,${1:-160}):'nomodal'})()"; }
# select the first browser tab titled Pega Dev/App Studio and its main frame
pega_tab(){ local id h="${PEGA_HOST:?set PEGA_HOST (config/pega.env)}"; if [ -n "${PEGA_TAB:-}" ]; then if [ -n "$h" ] && ! "$B" tabs 2>&1 | grep -E "\[${PEGA_TAB}\]" | grep -qF "$h"; then echo "ERR PEGA_TAB $PEGA_TAB is not on host $h" >&2; return 1; fi; "$B" tab "$PEGA_TAB" >/dev/null && "$B" frame main >/dev/null; return; fi; id=$("$B" tabs 2>&1 | grep -E 'Pega (Dev|App) Studio' | grep -F "${h:-Pega}" | head -1 | grep -oE '\[[0-9]+\]' | tr -d '[]'); [ -n "$id" ] || { echo "ERR no Pega Dev/App Studio tab on host ${h:-any}" >&2; return 1; }; "$B" tab "$id" >/dev/null; "$B" frame main >/dev/null; }
# switch the current studio to Dev Studio via the studio switcher (main or pxExpress frame)
to_devstudio(){ local fr
  for fr in pxExpress main; do "$B" frame main >/dev/null; [ $fr = pxExpress ] && { "$B" frame --name pxExpress >/dev/null 2>&1 || continue; }
    [ "$(mjs "(()=>{const a=document.querySelector('a.Application_name');if(!a||!a.offsetParent)return 'no';a.click();setTimeout(()=>{const e=[...document.querySelectorAll('a.menu-item-anchor')].find(x=>x.innerText.trim().toUpperCase()=='DEV STUDIO');e&&e.click()},1500);return 'ok'})()")" = ok ] && break; done
  local i; for i in $(seq 1 10); do sleep 3; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] && { sleep 5; return 0; }; done; echo "ERR to_devstudio"; return 1; }
# Dev Studio header search; prints the results popup text after "Applies to". Click a result afterwards by exact link text.
ds_search(){ devframe; "$B" click '[name="$PpyDisplayHarness$ppySearchText"]' >/dev/null || { echo "ERR nosearch"; return 1; }
  "$B" press Meta+A >/dev/null; "$B" type "$1" >/dev/null; "$B" press Enter >/dev/null; sleep 12
  mjs '(()=>{const t=document.body.innerText;const i=t.indexOf("Applies to");return i<0?"noresults":t.slice(i+10,i+1500).replace(/\s+/g," ")})()'; }
# ds_gadget_for RULEID → print the PegaGadgetNIfr frame whose rule form header contains "ID: RULEID "
ds_gadget_for(){ local f re="ID: $1 "; [ -n "${2:-}" ] && re="CL: $2 ID: $1 "; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  [ "$(mjs "(()=>{const t=document.body.innerText.replace(/\s+/g,' ');return t.indexOf('$re')>=0?1:0})()")" = 1 ] && { echo "$f"; return 0; }; done; return 1; }
# ds_tab PREFIX → click the Dev Studio document tab whose label starts with PREFIX (hidden gadgets have height 0: activate before reading)
ds_tab(){ devframe; mjs "(()=>{const ts=[...document.querySelectorAll('[role=tab]')].filter(x=>x.offsetParent);const t=ts.find(x=>x.innerText.trim()==='$1')||ts.find(x=>x.innerText.trim().startsWith('$1'));if(!t)return 'none';t.click();return 'ok'})()"; sleep 2; }
# ds_btn FRAME "Label" → click a visible button by exact text inside FRAME
ds_btn(){ devframe; "$B" frame --name "$1" >/dev/null; mjs "(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.innerText.trim()==='$2'&&x.getBoundingClientRect().height>0);if(!b)return 'nobtn';b.click();return 'ok'})()"; }
# ds_banner FRAME → print the save banner ("This record has …") or "no banner"
ds_banner(){ devframe; "$B" frame --name "$1" >/dev/null; "$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const m=t.match(/This record has.{0,200}/);return m?m[0]:"no banner"})()' 2>&1 | tail -1; }
# ds_resolve FRAME|RULEID → print the gadget frame. A RULEID activates its document tab first (tab labels = rule ID cut at ~13 chars),
# because hidden gadgets have height 0 and visibility-filtered lookups then find nothing.
# 2026-11-05: optional CLASS → the open form must show "CL: CLASS ID: RULEID" (same-named rules in other classes, e.g. pyDefault, were reused).
ds_resolve(){ case "$1" in PegaGadget*) echo "$1";; *) ds_tab "${1:0:12}" >/dev/null; ds_gadget_for "$1" "${2:-}" || { echo "ERR no open form for $1" >&2; return 1; };; esac; }
# ds_open RULEID [CLASS] [RULETYPE] → open a rule and print its gadget frame.
#  With RULETYPE (e.g. Rule-Obj-Association, Rule-Obj-Report-Definition, Rule-Obj-Flow, Rule-Obj-When, Rule-Obj-Model, Rule-Obj-Property,
#  Rule-Declare-Pages [no CLASS], Rule-Access-Role-Name [no CLASS]) it uses pega.desktop.openRuleByClassAndName("CLASS!RULEID", RULETYPE):
#  deterministic and works for rules created minutes ago (the header search index lags). Without RULETYPE: header search, link RULEID + CLASS.
ds_open(){ local F; F=$(ds_resolve "$1" "${2:-}" 2>/dev/null) && { echo "$F"; return 0; }
  if [ -n "${3:-}" ]; then local key="$1"; [ -n "${2:-}" ] && key="$(printf %s "$2!$1" | tr "[:lower:]" "[:upper:]")"
    devframe; mjs "pega.desktop.openRuleByClassAndName('$key','$3');1" >/dev/null; sleep 9; ds_resolve "$1" "${2:-}"; return $?; fi
  ds_search "$1" >/dev/null; devframe
  mjs "(()=>{const a=[...document.querySelectorAll('a')].filter(x=>x.offsetParent&&x.innerText.trim()=='$1');const w=document.createTreeWalker(document.body,NodeFilter.SHOW_TEXT);const v=a.find(x=>{w.currentNode=x;let n,s=[];while((n=w.nextNode())&&s.length<3){const t=n.textContent.trim();if(t)s.push(t)}return '${2:-}'===''||s.join(' ').indexOf('${2:-}')>=0});if(!v)return 'nf';v.click();return 'ok'})()" | grep -q ok || { echo "ERR $1 not found by search (fresh rule? pass RULETYPE)" >&2; return 1; }
  sleep 10; ds_resolve "$1" "${2:-}"; }
