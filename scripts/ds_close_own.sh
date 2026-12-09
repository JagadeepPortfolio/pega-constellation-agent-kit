#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_close_own.sh "TAB TEXT" — close the SELECTED Dev Studio document tab, only if its label contains TAB TEXT (a rule Claude just
# opened read-only). v3 (2026-11-09): the selected tab is [role=tab][aria-selected=true] that has a .iconCloseSmall – the old
# "to close the current tab" aria marker pointed to the wrong tab once many tabs were open (the strip is shared with the developer).
# Truncated labels ("TrackingSta...") match by prefix. If a discard/unsaved dialog appears it prints DIRTY and touches nothing else.
. "$KIT_ROOT"/scripts/dsf-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1; devframe
r=$(mjs "(()=>{document.querySelectorAll('[data-pick=closeown]').forEach(e=>e.removeAttribute('data-pick'));const t=[...document.querySelectorAll('[role=tab]')].filter(x=>x.offsetParent&&x.getAttribute('aria-selected')=='true'&&x.querySelector('.iconCloseSmall'));if(t.length!=1)return 'noselected:'+t.length;const l=(t[0].innerText||'').trim();const L=l.toUpperCase().replace(/\.\.\.$/,'');const W='$(printf %s "${1}" | tr "[:lower:]" "[:upper:]")';if(!(L.indexOf(W)>=0||W.indexOf(L)==0))return 'mismatch:'+l;t[0].querySelector('.iconCloseSmall').setAttribute('data-pick','closeown');return 'ok:'+l})()")
case "$r" in ok*) "$B" click '[data-pick="closeown"]' >/dev/null 2>&1; sleep 2; devframe
  d=$(mjs '(()=>{const v=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent&&/unsaved|discard/i.test(x.innerText));return v.length?"DIRTY":"closed"})()'); echo "$r -> $d";;
  *) echo "skip ($r)";; esac
