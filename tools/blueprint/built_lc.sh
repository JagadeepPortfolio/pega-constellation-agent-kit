#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# built_lc.sh "<Case type label>" OUTNAME — READ-ONLY: App Studio (current app, tab PEGA_TAB) › Case Types › <label> › Workflow;
# saves the raw lifecycle text (main + alternate stages) to $PEGA_EVIDENCE_DIR/blueprint-align/built-OUTNAME.txt and a viewport screenshot.
# 2026-11-14 for the Blueprint alignment. Separators in the text: "¦" = line break; stage blocks are split by blank "¦   ¦".
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
D=$PEGA_EVIDENCE_DIR/blueprint-align; S=${TMPDIR:-/tmp}/bp-align; mkdir -p "$D" "$S"
asframe; mjs '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Case Types");e.click();return "ok"})()' >/dev/null; sleep 8; asframe
mjs "(()=>{const a=[...document.querySelectorAll('a,button,span')].filter(x=>x.offsetParent&&x.childElementCount==0&&x.innerText.trim()=='$1');if(!a.length)return 'none';(a[0].closest('a,button')||a[0]).click();return 'ok'})()" | grep -q ok || { echo "ERR no case type $1"; exit 1; }
for i in $(seq 1 10); do sleep 3; asframe; [ "$(mjs "/Case type:\\s*$1/.test(document.body.innerText)&&document.body.innerText.includes('Personas & Channels')")" = true ] && break; done; sleep 3; asframe
mjs '(()=>{const t=document.body.innerText;const i=t.indexOf("Life cycle");return t.slice(i).replace(/\n/g," ¦ ")})()' > "$D"/built-"$2".txt
"$B" frame main >/dev/null 2>&1; "$B" screenshot --viewport "$S"/"$2".png >/dev/null 2>&1; cp "$S"/"$2".png "$D"/built-"$2".png 2>/dev/null
echo "$1: $(wc -c < "$D"/built-"$2".txt) chars"
