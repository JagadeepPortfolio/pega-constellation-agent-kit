#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dp_run.sh FRAME|RULEID VALUE [TABPREFIX]   (KEEP=1 leaves the Run tab open) — (TABPREFIX: Dev Studio tab label prefix to activate first, e.g. D_ActiveDistr; never click the "pxResults" link, it opens the platform property) READ-ONLY runtime check: open data page form in FRAME › Actions › Run, fill the first parameter with VALUE, Run,
# print the result header values and every pxResults row's values; closes the Run tab. Proven 2026-11-05. VALUE "" = page without parameters (2026-11-07).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
V="$2"; pega_tab >/dev/null; case "$1" in D_*) F=$(ds_open "$1" "" Rule-Declare-Pages) || exit 1;; *) F=$(ds_resolve "$1") || exit 1;; esac; devframe
[ -n "$3" ] && { "$B" js "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(x=>x.offsetParent&&x.innerText.trim().startsWith('$3'));if(!t)return 0;t.click();return 1})()" >/dev/null; sleep 3; }
"$B" frame --name "$F" >/dev/null
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 2
r=$("$B" snapshot -i 2>&1 | grep -E 'menuitem\] "Run"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null 2>&1; sleep 8
RT=$("$B" tabs 2>&1 | grep -E '\] Run —' | grep -oE '\[[0-9]+\]' | tr -d '[]' | tail -1); [ -z "$RT" ] && { echo "ERR no Run tab"; exit 1; }
"$B" tab "$RT" >/dev/null; sleep 2
if [ -n "$V" ]; then   # empty VALUE = data page without parameters (2026-11-07)
ok=$(mjs '(()=>{const e=[...document.querySelectorAll("input")].find(x=>/ppxResults\$l1\$ppyValue$/.test(x.name));if(!e)return "nf";e.focus();e.select();return document.activeElement===e?"ok":"no"})()')
[ "$ok" = ok ] || { echo "ERR param input: $ok"; "$B" closetab "$RT" >/dev/null 2>&1; exit 1; }
"$B" type "$V" >/dev/null; sleep 1
fi
mjs '(()=>{const b=[...document.querySelectorAll("button,a")].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=="Run");b.click();return 1})()' >/dev/null; sleep 10
"$B" js '(()=>{const t=document.body.innerText;const i=t.indexOf("Results");const s=t.slice(i).replace(/\s+/g," ");const m=s.match(/pxResultCount.*?Value(.*)$/);return JSON.stringify({err:(t.match(/[^\n]*(error|exception)[^\n]*/i)||[""])[0].slice(0,200),tail:s.slice(0,40)})})()' 2>&1 | tail -1
"$B" js '(()=>{const t=document.body.innerText;const i=t.indexOf("Value",t.indexOf("pyMapping"));return JSON.stringify(t.slice(i,i+120).replace(/\s+/g," "))})()' 2>&1 | tail -1
"$B" js '(()=>{const a=[...document.querySelectorAll("a,span,td")].filter(x=>/pxResults/.test(x.innerText||"")&&x.children.length==0).map(x=>x.innerText.trim());return JSON.stringify(a.slice(0,5))})()' 2>&1 | tail -1
# expand pxResults, then each pxResults(k) (k ≤ 10), print the row values (text before "Live UI")
for k in "" 1 2 3 4 5 6 7 8 9 10; do lbl="pxResults"; [ -n "$k" ] && lbl="pxResults($k)"; S=$("$B" snapshot -i 2>&1)
  r=$(echo "$S" | grep -B1 "link\] \"$lbl\"" | grep Expand | grep -oE "@e[0-9]+" | head -1); [ -z "$r" ] && { [ -n "$k" ] && break; continue; }; "$B" click "$r" >/dev/null; sleep 3; done
"$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const j=t.lastIndexOf("Live UI");const s=t.slice(0,j);const m=s.match(/_pa\d+pz \S+ (.*)$/);return JSON.stringify(m?m[1].trim():s.slice(-400))})()' 2>&1 | tail -1
[ -n "$KEEP" ] && echo "KEPT RUNTAB $RT" || { "$B" closetab "$RT" >/dev/null 2>&1; pega_tab >/dev/null; }
