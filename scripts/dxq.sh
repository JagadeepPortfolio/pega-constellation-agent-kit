set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dxq.sh – source after ui_lib.sh (portal session in the persona daemon). Read/update data objects via PCore (2026-11-13, rj8bfno1 re-save test)
# dxq D_PAGE "{field:'pyGUID'},{field:'X.pyGUID'}" [paramsJSON]  → JSON rows (cache invalidated)
# dxu D_SAVABLE '{pyGUID:"…",Field:{pyGUID:"…"}}'                  → updateDataObject result
_dxpoll(){ local i r; for i in $(seq 1 40); do r=$(uj 'window.__r'); [ "$r" != pending ] && break; sleep 1; done; echo "$r"; }
dxq(){ local _d='{}'; uj "(()=>{window.__r='pending';PCore.getDataPageUtils().getDataAsync('$1','',${3:-$_d},{pageNumber:1,pageSize:50},{select:[$2]},{invalidateCache:true}).then(r=>{window.__r=JSON.stringify(r.data||r)}).catch(e=>{window.__r='ERR '+JSON.stringify(e).slice(0,300)});return 1})()" >/dev/null; _dxpoll; }
dxu(){ uj "(()=>{window.__r='pending';PCore.getRestClient().invokeRestApi('updateDataObject',{queryPayload:{data_view_ID:'$1'},body:{data:$2}},'').then(r=>{window.__r='OK '+(r.status||'')}).catch(e=>{window.__r='ERR '+JSON.stringify(e?.response?.data||e).slice(0,400)});return 1})()" >/dev/null; _dxpoll; }
