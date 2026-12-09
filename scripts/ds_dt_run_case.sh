#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dt_run_case.sh DT_TAB_LABEL CASEID "Prop1|Prop2|..." — run an OPEN data transform (Dev Studio tab label, e.g. InitializeReview)
# (DT = the rule ID; a truncated tab label like 'PrepareDistri...' is matched by prefix, fixed 2026-11-05)
# on a COPY of a real case's pyWorkPage and print the listed properties from the result XML. Nothing is saved, but
# sequence counters (pzGenerateUniqueID) DO advance. Closes the run tabs and the case tab (releases the lock).
# Proven 2026-11-05: a case-initialising data transform on a test case → the expected field value.
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
DT="$1"; CASE="$2"; PROPS="${3:-pyID}"; [ -z "$CASE" ] && { echo "usage: ds_dt_run_case.sh DT_TAB_LABEL CASEID 'P1|P2'"; exit 2; }
pega_tab || exit 1; "$B" frame main >/dev/null
ds_search "$CASE" >/dev/null; devframe
[ "$(mjs "(()=>{const a=[...document.querySelectorAll('a')].find(x=>x.offsetParent&&x.innerText.trim()=='$CASE');if(!a)return 0;a.click();return 1})()")" = 1 ] || { echo "ERR case $CASE not found"; exit 1; }
sleep 8; devframe
"$B" js "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(x=>{if(!x.offsetParent)return false;const l=x.innerText.trim();return l=='$DT'||(l.endsWith('...')&&'$DT'.startsWith(l.slice(0,-3)))});if(!t)return 0;t.click();return 1})()" | tail -1 | grep -q 1 || { echo "ERR DT tab $DT not open"; exit 1; }
sleep 3; F=$(bash "$DSF"/ds_find_form.sh "$DT" | cut -d' ' -f1); [ "$F" = NOTFOUND ] && { echo "ERR form $DT"; exit 1; }
before=$("$B" tabs 2>&1 | grep -oE '\[[0-9]+\]' | grep -oE '[0-9]+' | sort -n | tail -1)
devframe; "$B" frame --name "$F" >/dev/null; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 2
"$B" js "(()=>{const m=[...document.querySelectorAll('[role=menuitem]')].find(x=>x.offsetParent&&x.innerText.trim()=='Run');(m.querySelector('a')||m).click();return 1})()" >/dev/null; sleep 6
RT=$("$B" tabs 2>&1 | grep -oE '\[[0-9]+\] Run' | grep -oE '[0-9]+' | tail -1); [ -z "$RT" ] && { echo "ERR no Run window"; exit 1; }
"$B" tab "$RT" >/dev/null
sel(){ "$B" js "(()=>{const s=[...document.querySelectorAll('select')].find(x=>/ppxRunContext\\\$ppy$1\$/.test(x.name));if(!s)return 'nosel';const o=[...s.options].find(o=>o.text.startsWith('$2'));if(!o)return 'noopt';s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" | tail -1; sleep 4; }
[ "$(sel CurrentThread "$CASE")" = ok ] || { echo "ERR thread $CASE"; exit 1; }
sel TestPageOption "Copy existing page" >/dev/null; sel SelectedClipboardPage "pyWorkPage" >/dev/null
"$B" js '(()=>{const b=[...document.querySelectorAll("button,a")].filter(x=>x.offsetParent&&x.innerText.trim()=="Run");b[b.length-1].click();return 1})()' >/dev/null; sleep 8
XT=$("$B" tabs 2>&1 | grep -oE '\[[0-9]+\]' | grep -oE '[0-9]+' | sort -n | tail -1); [ "$XT" -gt "$RT" ] || { echo "ERR no result tab"; exit 1; }
"$B" tab "$XT" >/dev/null; [ -n "${DSF_RUN_OUT:-}" ] && { "$B" js 'document.body.innerText' > "$DSF_RUN_OUT" 2>&1; echo "result XML → $DSF_RUN_OUT"; }  # 2026-11-08: full result (match LEAF tags in PROPS, e.g. Round not Risk.Roundund)
"$B" js "(()=>{const t=document.body.innerText.replace(/\\s+/g,' ');return [...t.matchAll(/<($PROPS)>([^<]*)</g)].map(x=>x[1]+'='+x[2]).join(' | ')||'no matching props'})()" | tail -1
"$B" closetab "$XT" >/dev/null 2>&1; "$B" closetab "$RT" >/dev/null 2>&1; pega_tab >/dev/null; devframe
"$B" js "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(x=>x.offsetParent&&x.innerText.trim()=='$CASE');const c=t&&(t.querySelector('[title*=Close],[aria-label*=Close]')||t.parentElement.querySelector('[title*=Close],[aria-label*=Close]'));if(!c)return 'case tab not closed';c.click();return 'case tab closed'})()" | tail -1
