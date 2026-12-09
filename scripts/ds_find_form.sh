#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_find_form.sh RULEID — READ-ONLY: print the PegaGadget frame whose open rule form has "ID: RULEID", plus its header.
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
pega_tab >/dev/null; devframe
L=$("$B" js '[...document.querySelectorAll("iframe")].map(f=>f.name).join(",")' | tail -1)
IFS=',' read -r -a _parts_F <<< "$L"; for F in "${_parts_F[@]}"; do
  devframe; "$B" frame --name "$F" >/dev/null 2>&1 || continue
  h=$("$B" js "(()=>{const t=document.body.innerText.replace(/\\s+/g,' ');return t.indexOf('ID: $1 ')>=0?(t.match(/(Edit|New) [A-Za-z ]+: .{0,120}?RS: \\S+/)||['?'])[0]:''})()" | tail -1)
  [ -n "$h" ] && { echo "$F :: $h"; exit 0; }
done
echo "NOTFOUND $1"; exit 1
