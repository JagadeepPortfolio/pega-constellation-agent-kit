#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dp_run_multi.sh D_PAGE "V1|V2|V3" [TABPREFIX] (KEEP=1 keeps the Run tab) — READ-ONLY: like the skill ds_dp_run.sh, but fills parameter rows 1..N
# (pxResults$lN$ppyValue) from a |-separated list, in the data page parameter order. Created 2026-11-06 for D_ActiveAssetByIdentity.
DSF_SKILL_DIR=$KIT_ROOT/scripts
. "$DSF_SKILL_DIR"/dsf-lib.sh >/dev/null 2>&1
V="$2"; pega_tab >/dev/null; case "$1" in D_*) F=$(ds_open "$1" "" Rule-Declare-Pages) || exit 1;; *) F=$(ds_resolve "$1") || exit 1;; esac; devframe
[ -n "$3" ] && { "$B" js "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(x=>x.offsetParent&&x.innerText.trim().startsWith('$3'));if(!t)return 0;t.click();return 1})()" >/dev/null; sleep 3; }
"$B" frame --name "$F" >/dev/null
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 2
r=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Run"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null 2>&1; sleep 8
RT=$("$B" tabs 2>&1 | grep -E '\] Run —' | grep -oE '\[[0-9]+\]' | tr -d '[]' | tail -1); [ -z "$RT" ] && { echo "ERR no Run tab"; exit 1; }
"$B" tab "$RT" >/dev/null; sleep 2
i=0; IFS='|' read -r -a _parts_val <<< "$V"; for val in "${_parts_val[@]}"; do i=$((i+1))
  ok=$(mjs "(()=>{const e=[...document.querySelectorAll('input')].find(x=>x.name.endsWith('pxResults\$l'+$i+'\$ppyValue'));if(!e)return 'nf';e.focus();e.select();return document.activeElement===e?'ok':'no'})()")
  [ "$ok" = ok ] || { echo "ERR param $i input: $ok"; "$B" closetab "$RT" >/dev/null 2>&1; exit 1; }
  "$B" type "$val" >/dev/null; sleep 1; done
mjs '[...document.querySelectorAll("input")].filter(x=>/ppxResults\$l\d+\$ppyValue$/.test(x.name)).map(x=>x.value).join(" | ")'
# FLUSH=1: tick "Flush all instances of this data page before execution" (2026-11-14 – after a failed run the errored instance is reused)
[ -n "$FLUSH" ] && echo "flush: $(mjs '(()=>{const c=[...document.querySelectorAll("input[type=checkbox]")].find(x=>x.getClientRects().length&&/Flush all instances/.test((x.closest("div,td,span,label")||{}).innerText||"")||x.getClientRects().length&&/Flush/i.test(document.querySelector("label[for=\""+x.id+"\"]")?.innerText||""));if(!c)return "nocheckbox";if(!c.checked)c.click();return c.checked})()')"
mjs '(()=>{const b=[...document.querySelectorAll("button,a")].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=="Run");b.click();return 1})()' >/dev/null; sleep 10
"$B" js '(()=>{const t=document.body.innerText;const i=t.indexOf("Results");const s=t.slice(i).replace(/\s+/g," ");const m=s.match(/pxResultCount.*?Value(.*)$/);return JSON.stringify({err:(t.match(/[^\n]*(error|exception)[^\n]*/i)||[""])[0].slice(0,200),tail:s.slice(0,40)})})()' 2>&1 | tail -1
"$B" js '(()=>{const t=document.body.innerText;const i=t.indexOf("Value",t.indexOf("pyMapping"));return JSON.stringify(t.slice(i,i+120).replace(/\s+/g," "))})()' 2>&1 | tail -1
"$B" js '(()=>{const a=[...document.querySelectorAll("a,span,td")].filter(x=>/pxResults/.test(x.innerText||"")&&x.children.length==0).map(x=>x.innerText.trim());return JSON.stringify(a.slice(0,5))})()' 2>&1 | tail -1
# expand pxResults, then each pxResults(k) (k ≤ 10), print the row values (text before "Live UI")
for k in "" 1 2 3 4 5 6 7 8 9 10; do lbl="pxResults"; [ -n "$k" ] && lbl="pxResults($k)"; S=$("$B" snapshot -i 2>&1)
  r=$(echo "$S" | grep -B1 "link\] \"$lbl\"" | grep Expand | grep -oE "@e[0-9]+" | head -1); [ -z "$r" ] && { [ -n "$k" ] && break; continue; }; "$B" click "$r" >/dev/null; sleep 3; done
"$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const j=t.lastIndexOf("Live UI");const s=t.slice(0,j);const m=s.match(/_pa\d+pz \S+ (.*)$/);return JSON.stringify(m?m[1].trim():s.slice(-400))})()' 2>&1 | tail -1
[ -n "$KEEP" ] && echo "KEPT RUNTAB $RT" || { "$B" closetab "$RT" >/dev/null 2>&1; pega_tab >/dev/null; }
