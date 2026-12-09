#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dx_form_list.sh CASEID LISTPROP "F1,F2,…" — as the persona signed in to the ISOLATED daemon, GET the case's open assignment with
# viewType=form (runs the flow action's pre-processing) and print LISTPROP rows from caseInfo.content (read-only, nothing submitted).
# (2026-11-10, TS-14/16: WithdrawalParties built by BuildWithdrawalParties)
cd "${PEGA_WORKDIR:?source config/pega.env}" || exit 1
export BROWSE_STATE_FILE=$PEGA_PERSONA_BROWSE_STATE; B=$GSTACK_BROWSE
CASE="$1" LP="$2" FL="$3"; K="${DX_POOL:-MyOrg-MyApp2-WORK}%20$CASE"
call(){ "$B" js "(()=>{window.__f='pending';PCore.getRestClient().invokeCustomRestApi('$1',{method:'GET',headers:{}},'').then(r=>{window.__f={ok:r.status,d:r.data}}).catch(e=>{window.__f={err:e.response?e.response.status:String(e)}});return 1})()" >/dev/null
  local i; for i in $(seq 1 15); do sleep 2; [ "$("$B" js 'window.__f==="pending"?"p":"d"')" = d ] && break; done; }
call "/api/application/v2/cases/$K?viewType=none"
A=$("$B" js '(()=>{const c=(window.__f.d.data||window.__f.d).caseInfo||{};return ((c.assignments||[])[0]||{}).ID||""})()'); [ -n "$A" ] || { echo "ERR no open assignment"; exit 1; }
AE=$(python3 -I -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1],safe=''))" "$A")
call "/api/application/v2/assignments/$AE?viewType=form"
"$B" js "(()=>{const f=window.__f;if(f.err)return 'ERR '+f.err;const c=(f.d.data||f.d).caseInfo||{};const L=(c.content||{})['$LP']||[];const F='$FL'.split(',');return '$CASE '+c.assignments?.[0]?.name+' | $LP rows='+L.length+' :: '+L.map(r=>F.map(k=>r[k]).join('/')).join(' ; ')})()" | tail -1
