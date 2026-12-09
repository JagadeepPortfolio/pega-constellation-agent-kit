#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_setn.sh FRAME|RULEID 'NAMESUFFIX' 'VALUE' [notab] — set a Dev Studio form input by the END of its name attribute
# (e.g. 'pyUIFields$l2$ppyFieldName'): JS focus + select-all, check document.activeElement is that input, then type and Tab.
# Refuses (prints ERR) if focus did not land – never types blind (see memory pega-type-after-failed-click). Prints NAME=value read back.
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
N="$2"; V="$3"; pega_tab >/dev/null || exit 1; F=$(ds_resolve "$1") || exit 1; devframe; "$B" frame --name "$F" >/dev/null || { echo "ERR frame $F"; exit 1; }
NJ=$(printf %s "$N" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))')
r=$(mjs "(()=>{const e=[...document.querySelectorAll('input,textarea')].find(x=>x.name&&x.name.endsWith($NJ)&&x.getBoundingClientRect().height>0);if(!e)return 'nf';e.scrollIntoView({block:'center'});e.focus();e.select&&e.select();return document.activeElement===e?'ok':'nofocus'})()")
[ "$r" = ok ] || { echo "ERR $N: $r"; exit 1; }
if [ -z "$V" ]; then "$B" press Backspace >/dev/null; else "$B" type "$V" >/dev/null; fi; sleep 2
[ "$4" = notab ] || { "$B" press Tab >/dev/null; sleep 3; }
mjs "(()=>{const e=[...document.querySelectorAll('input,textarea')].find(x=>x.name&&x.name.endsWith($NJ));return $NJ+'='+(e?e.value:'?')})()"
