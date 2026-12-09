#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_appsetting_set.sh NAME VALUE — change the value of an EXISTING Application Settings rule (owning ruleset $PEGA_RS): open by key
# "<RS>!NAME" (Rule-Admin-System-Settings), set every production-level value row ($PRH_1$ppyProductionLevel$lN$ppySetting), Save,
# print the saved values and the RUNTIME value from D_pxGetApplicationSettingValue. Leaves the form open only if it was open before.
# Used for test-only timer changes (EnvCycleIntervalMinutes / SensorIntervalMinutes → 1, then restore). (2026-11-09)
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/dsf.env"; . "$KIT_ROOT"/scripts/dsf-lib.sh >/dev/null 2>&1; . "$D/ds_checkout_lib.sh"
[ -n "$OWNRS" ] && PEGA_RS=$OWNRS   # owning-ruleset key override (e.g. MyApp2-MyApp for BaseURL1)
N="$1" V="$2"; [ -z "$V" ] && { echo "usage: ds_appsetting_set.sh NAME VALUE"; exit 2; }
pega_tab >/dev/null || exit 1; case "$("$B" url)" in *"${PEGA_HOST:?set PEGA_HOST (config/pega.env)}"*) ;; *) echo "ERR wrong host"; exit 1;; esac
devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${PEGA_RS}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${N}" | tr "[:lower:]" "[:upper:]")','Rule-Admin-System-Settings');1" >/dev/null; sleep 8
F=""; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>f.getBoundingClientRect().width>0).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  mjs "/Application Settings:\\s+$N\\s/.test(document.body.innerText)?'y':''" | grep -q y && F=$f; done
[ -n "$F" ] || { echo "ERR form $N"; exit 1; }; co_checkout "$F"; devframe; "$B" frame --name "$F" >/dev/null
for nm in $(mjs '[...document.querySelectorAll("input")].filter(x=>/ppyProductionLevel\$l\d+\$ppySetting$/.test(x.name)).map(x=>x.name).join(" ")'); do
  bash "$DSF_SKILL"/ds_setn.sh "$F" "${nm#\$PRH_1\$}" "$V" >/dev/null 2>&1 || bash "$DSF_SKILL"/ds_setn.sh "$F" "$nm" "$V" >/dev/null 2>&1; done
devframe; "$B" frame --name "$F" >/dev/null
echo "before save: $(mjs '[...document.querySelectorAll("input")].filter(x=>/ppySetting$/.test(x.name)).map(x=>x.value).join(",")')"
ds_btn "$F" Save >/dev/null; sleep 7; devframe; "$B" frame --name "$F" >/dev/null
echo "saved: $(mjs '(()=>{const t=document.body.innerText.replace(/\s+/g," ");return ((t.match(/(error|cannot|invalid)[^.]{0,100}/i)||["no error"])[0])+" | values "+[...document.querySelectorAll("input")].filter(x=>/ppySetting$/.test(x.name)).map(x=>x.value).join(",")})()')"
co_checkin "$F" "${CI_COMMENT:-Test run 2026-11-12: $N = $V}"
echo "RUNTIME $(bash "$D"/ds_dp_run_multi.sh D_pxGetApplicationSettingValue "$PEGA_RS|$N" 2>&1 | tail -1 | cut -c1-200)"
