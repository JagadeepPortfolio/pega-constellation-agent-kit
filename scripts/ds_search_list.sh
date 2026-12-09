#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_search_list.sh "TEXT" [TYPEFILTER] — READ-ONLY: Dev Studio search, print result rows "name | type | class | ruleset" (filtered by regex TYPEFILTER on the row text).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
Q="$1"; TF="${2:-.}"; [ -z "$Q" ] && { echo "usage: ds_search_list.sh TEXT [TYPEREGEX]"; exit 2; }
pega_tab || exit 1; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] || to_devstudio >/dev/null; sleep 1; "$B" frame main >/dev/null
ds_search "$Q" >/dev/null; sleep 3; devframe
mjs "(()=>{const rows=[...document.querySelectorAll('tr')].filter(r=>r.offsetParent&&!r.querySelector('tr')&&r.querySelector('a'));return rows.map(r=>[...r.querySelectorAll('td')].map(t=>t.innerText.trim()).filter(Boolean).join(' | ')).filter(t=>new RegExp('$TF','i').test(t)).slice(0,60).join('\\n')})()"
