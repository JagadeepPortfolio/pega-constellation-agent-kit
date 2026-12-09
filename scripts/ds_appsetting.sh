#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_appsetting.sh NAME VALUE [CATEGORY]  (2026-11-07) — create an Application Settings rule (Owning ruleset = $PEGA_RS, e.g. PEGA_APP=MyApp2)
# in $PEGA_RS $PEGA_RSV, Category (default MyApp2Settings – must exist as a Category record), the same VALUE for production levels 1–5,
# Save, then RUNTIME check with D_pxGetApplicationSettingValue[OwningRuleset, Purpose]. Proven on EQSLowMax (build instance).
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/dsf.env"; . "$D/as-lib.sh" >/dev/null 2>&1
N="$1" V="$2" C="${3:-MyApp2Settings}"
OWNER=$PEGA_RS bash "$DSF_SKILL"/ds_rule_create.sh "SysAdmin" "Application Settings" "$N" - "$PEGA_RS" "$PEGA_RSV" | grep -E 'OPEN|FAIL' || exit 1
pega_tab >/dev/null; devframe
F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].filter(f=>/PegaGadget/.test(f.name)&&f.getBoundingClientRect().height>0);return f.length?f[f.length-1].name:'none'})()"); "$B" frame --name "$F" >/dev/null
fillv(){ "$B" js "(()=>{document.querySelectorAll('[data-pick=fv]').forEach(e=>e.removeAttribute('data-pick'));const i=[...document.getElementsByName('$1')].find(x=>x.offsetParent&&x.tagName=='INPUT');if(!i)return 'none';i.setAttribute('data-pick','fv');i.scrollIntoView({block:'center'});return 'ok'})()" | grep -q ok || { echo "ERR no input $1"; return 1; }
  "$B" click '[data-pick=fv]' >/dev/null 2>&1; [ "$("$B" js "document.activeElement&&document.activeElement.getAttribute('data-pick')")" = fv ] || { echo "ERR focus $1"; return 1; }
  "$B" press Meta+A >/dev/null; "$B" type "$2" >/dev/null; sleep 1; "$B" press Tab >/dev/null; sleep 1; }
fillv cntrl_pyCategoryName "$C" || exit 1
for l in 1 2 3 4 5; do fillv "\$PpyNewResults\$ppyProductionLevel\$l$l\$ppySetting" "$V" || exit 1; done
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Save");b.setAttribute("data-pick","save");return 1})()' >/dev/null; "$B" click '[data-pick=save]' >/dev/null 2>&1; sleep 8
"$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");return "SAVED "+((t.match(/Application Settings: \S+.*?RS: \S+/)||["?"])[0])+" err="+((t.match(/This record has[^.]*/)||["none"])[0])+" cat="+document.getElementsByName("cntrl_pyCategoryName")[0].value+" lv="+[...document.querySelectorAll("input")].filter(x=>x.offsetParent&&/ppySetting$/.test(x.name)).map(x=>x.value).join(",")})()'
echo "RUNTIME $(bash "$D"/ds_dp_run_multi.sh D_pxGetApplicationSettingValue "$PEGA_RS|$N" 2>&1 | tail -1 | grep -oE 'Pega-Setting [^ ]+' )"
