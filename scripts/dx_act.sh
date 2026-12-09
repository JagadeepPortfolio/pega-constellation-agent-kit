#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dx_act.sh CASEID [ACTION] ['content-js'] — as the persona signed in to the ISOLATED browse daemon (.gstack-persona), find the case's
# open assignment (DX GET /cases/MyOrg-MyApp2-WORK <ID>?viewType=none), GET it for the eTag, then (if ACTION given) PATCH
# /assignments/{ID}/actions/{ACTION} with {content:...} and If-Match. Prints assignment, assignee, result status, next assignment/stage.
# DX_ASSIGN=TEXT picks the open assignment whose ID contains TEXT (default: the first one), e.g. DX_ASSIGN=WITHDRAWSUBMISSION (2026-11-10).
# Without ACTION: just prints the case's stage + open assignments. (2026-11-09, MyApp2 runtime tests)
cd "${PEGA_WORKDIR:?source config/pega.env}" || exit 1
export BROWSE_STATE_FILE=$PEGA_PERSONA_BROWSE_STATE; B=$GSTACK_BROWSE
CASE="$1" ACT="$2" _d='{}'; CONTENT="${3:-$_d}"; K="${DX_POOL:-MyOrg-MyApp2-WORK}%20$CASE"
call(){ "$B" js "(()=>{window.__f='pending';const o={method:'$1',headers:$3};const b=$4;if(b)o.body=b;PCore.getRestClient().invokeCustomRestApi('$2',o,'').then(r=>{window.__f={ok:r.status,d:r.data,h:r.headers}}).catch(e=>{window.__f={err:e.response?e.response.status:String(e),d:e.response?e.response.data:null}});return 1})()" >/dev/null
  local i; for i in $(seq 1 15); do sleep 2; [ "$("$B" js 'window.__f==="pending"?"p":"d"')" = d ] && break; done; }
summ='(()=>{const f=window.__f;if(f.err)return "ERR "+f.err+" "+JSON.stringify(f.d).slice(0,600);const c=(f.d.data||f.d).caseInfo||{};return "status="+c.status+" stage="+c.stageLabel+" | "+(c.assignments||[]).map(a=>a.name+" → "+((a.assigneeInfo||{}).ID||"?")+" ["+a.ID+"]").join(" ; ")})()'
call GET "/api/application/v2/cases/$K?viewType=none" '{}' null; echo "case: $("$B" js "$summ")"
[ -z "$ACT" ] && exit 0
A=$("$B" js '(()=>{const c=(window.__f.d.data||window.__f.d).caseInfo||{};const L=c.assignments||[];const w="'"${DX_ASSIGN:-}"'";return ((w?L.find(a=>a.ID.includes(w)):L[0])||{}).ID||""})()'); [ -n "$A" ] || { echo "ERR no open assignment"; exit 1; }
AE=$(python3 -I -c "import urllib.parse,sys;print(urllib.parse.quote(sys.argv[1],safe=''))" "$A")
call GET "/api/application/v2/assignments/$AE?viewType=form" '{}' null; ET=$("$B" js 'window.__f.h?window.__f.h.etag:""'); [ -n "$ET" ] || { echo "ERR no etag: $("$B" js 'JSON.stringify(window.__f).slice(0,300)')"; exit 1; }
call PATCH "/api/application/v2/assignments/$AE/actions/$ACT" "{'if-match':'$ET'}" "{content:$CONTENT}"
echo "patch $ACT: $("$B" js "$summ")"
