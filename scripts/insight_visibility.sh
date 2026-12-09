#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# insight_visibility.sh OP... — read-only check: per persona, the portal, main navigation and which of the
# custom insights Explore Data lists (isolated persona daemon, never the developer's tab). 2026-11-15.
# Env: PEGA_INSIGHTS (JSON array of the insight names to look for), UI_HOST (optional). Output: one block per operator.
cd "${PEGA_WORKDIR:?source config/pega.env}" || exit 1
export UI_WAIT=${UI_WAIT:-2}; . "$PEGA_KIT_TOOLS"/ui_lib.sh
INS="${PEGA_INSIGHTS:?export PEGA_INSIGHTS as a JSON array of insight names, e.g. '[\"Open requests by week\",\"Approvals this month\"]'}"
for op in "$@"; do
  echo "=== $op"; l=$(ui_login "$op" | tail -1); echo "$l"; case "$l" in "login "*) ;; *) echo "SKIP: login failed"; continue;; esac
  echo "AG: $(uj '(()=>{try{return PCore.getEnvironmentInfo().getAccessGroup()}catch(x){return "?"}})()')"
  echo "nav: $(uj "[...document.querySelectorAll('nav a, nav button')].filter(x=>x.offsetParent).map(x=>x.innerText.trim()).filter(Boolean).join(' ; ')")"
  r=$(uj "(()=>{const a=[...document.querySelectorAll('nav a, nav button')].find(x=>x.offsetParent&&x.innerText.trim()=='Explore Data');if(!a)return 'no Explore Data';a.click();return 'ok'})()")
  [ "$r" = ok ] || { echo "explore: $r"; continue; }
  sleep 8; ui_idle 20; ui_until "/Insights/.test(document.querySelector('main')?.innerText||'')" 20
  echo "explore: $(uj "(()=>{const t=document.querySelector('main').innerText;const n=(t.match(/Insights\s+(\d+) results/)||[])[1];const I=$INS;return 'total '+n+' | listed: '+(I.filter(x=>t.includes(x)).join(', ')||'none of ours')})()")"
done
