#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dx_dp_page.sh OPERATOR D_PAGE "F1,F2,…" — log in OPERATOR in the ISOLATED persona daemon (persona_check.sh) and read a page data page
# through PCore (getPageDataAsync, invalidateCache) → prints the fields. Read-only. (2026-11-10, T-SEC-08 D_OperatorScope)
cd "${PEGA_WORKDIR:?source config/pega.env}" || exit 1
OP="$1" DP="$2" FL="$3"
bash "$PEGA_KIT_TOOLS"/persona_check.sh "$OP" | grep -E "^==" | cut -c1-40
export BROWSE_STATE_FILE=$PEGA_PERSONA_BROWSE_STATE; B=$GSTACK_BROWSE
"$B" js "(()=>{window.__p='pending';PCore.getDataPageUtils().getPageDataAsync('$DP','app/primary',{},{invalidateCache:true}).then(r=>{window.__p=r}).catch(e=>{window.__p={err:String(e&&e.message||e)}});return 1})()" >/dev/null
for i in $(seq 1 15); do sleep 2; [ "$("$B" js 'window.__p==="pending"?"p":"d"')" = d ] && break; done
"$B" js "(()=>{const p=window.__p;if(p.err)return '$OP ERR '+p.err;return '$OP: '+'$FL'.split(',').map(k=>k+'='+JSON.stringify(p[k])).join(' ')})()" | tail -1
