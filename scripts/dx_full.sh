#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dx_full.sh METHOD /api/application/v2/... ['body-js'] > out.json
# Like the skill's dxurl.sh, but returns the FULL response JSON (dxurl.sh truncates at 3000 chars).
# Reads it back from the portal tab in 2500-char chunks. Read-only unless you pass a write METHOD.
# Example (case keys use the work-pool class):
#   bash $PEGA_KIT_TOOLS/dx_full.sh GET "/api/application/v2/cases/MyOrg-MyApp-WORK%20D-5001?viewType=none" > /tmp/x.json
. "$KIT_ROOT/scripts/dx-lib.sh"; portaltab || exit 1
"$B" js "(()=>{window.__r='pending';window.__full='';const o={method:'$1',headers:{}};const b=${3:-null};if(b)o.body=b;PCore.getRestClient().invokeCustomRestApi('$2',o,'').then(r=>{window.__full=JSON.stringify(r.data);window.__r='OK '+r.status+' '+window.__full.length}).catch(e=>{window.__full=JSON.stringify(e.response?e.response.data:String(e));window.__r='ERR '+(e.response?e.response.status:'?')+' '+window.__full.length});return 1})()" >/dev/null
st=$(_poll 15) || { echo "$st" >&2; exit 1; }
echo "$st" >&2
n=${st##* }; i=0
while [ $i -lt "$n" ]; do printf '%s' "$("$B" js "window.__full.slice($i,$((i+2500)))" | tail -1)"; i=$((i+2500)); done
echo
