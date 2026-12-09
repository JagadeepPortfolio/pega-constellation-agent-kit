set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dxurl.sh METHOD /api/application/v2/... ['body-js']  — invokeCustomRestApi with portal auth
#   e.g. dxurl.sh POST /api/application/v2/data_views/D_ServiceList '{dataViewParameters:{}}'
. "$(dirname "$0")/dx-lib.sh"; portaltab || exit 1
"$B" js "(()=>{window.__r='pending';const o={method:'$1',headers:{}};const b=${3:-null};if(b)o.body=b;PCore.getRestClient().invokeCustomRestApi('$2',o,'').then($_ok).catch($_err);return 1})()" >/dev/null; _poll
