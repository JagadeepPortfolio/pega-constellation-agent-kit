set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dxapi.sh NAME 'options-js'  — PCore.getRestClient().invokeRestApi(NAME, OPTIONS)
#   e.g. dxapi.sh createDataObject '{queryPayload:{data_view_ID:"D_XSavable"},body:{data:{}}}'
#        dxapi.sh updateDataObject '{queryPayload:{data_view_ID:"D_XSavable"},body:{data:{pyGUID:"..."}}}'
. "$(dirname "$0")/dx-lib.sh"; portaltab || exit 1
"$B" js "(()=>{window.__r='pending';PCore.getRestClient().invokeRestApi('$1',$2,'').then($_ok).catch($_err);return 1})()" >/dev/null; _poll
