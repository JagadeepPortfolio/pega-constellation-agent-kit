#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_find_text.sh "TEXT" — READ-ONLY: print each Dev Studio PegaGadget frame whose body text contains TEXT (+ 200 chars of context).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
pega_tab >/dev/null; devframe
names=$("$B" js '[...document.querySelectorAll("iframe")].map(f=>f.name).filter(n=>/PegaGadget/.test(n)).join("\n")' | tail -n +1)
echo "$names" | while read -r F; do
  [ -z "$F" ] && continue
  devframe; "$B" frame --name "$F" >/dev/null 2>&1 || continue
  h=$("$B" js "(()=>{const t=document.body.innerText.replace(/\\s+/g,' ');const i=t.indexOf('$1');return i<0?'':t.slice(i,i+200)})()" | tail -1)
  [ -n "$h" ] && echo "$F :: $h"
done
