#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dp_rd.sh FRAME|RULEID REPORT PARAM ["PARAM DESC"] — configure an OPEN new Data Page form (frame FRAME, from ds_rule_create.sh "Data Model" "Data Page")
# as List · source Report definition REPORT · one required String parameter PARAM mapped param.PARAM → report; Save; print read-back + banner.
# Proven 2026-11-05 (D_OpenIncidentCount, D_ActivePartnerList). Dev/trial instance only.
T="$(cd "$(dirname "$0")" && pwd)"; . "$T/dsf-lib.sh" >/dev/null 2>&1
pega_tab >/dev/null; F=$(ds_resolve "$1") || exit 1; RD="$2"; P="$3"; PD="${4:-$3}"; [ -z "$P" ] && { echo "usage: ds_dp_rd.sh FRAME REPORT PARAM [DESC]"; exit 2; }
go(){ pega_tab >/dev/null; devframe; "$B" frame --name "$F" >/dev/null; }
sel(){ go; mjs "(()=>{const s=[...document.querySelectorAll('select')].find(x=>x.name.endsWith('$1'));if(!s)return 'nosel';s.value='$2';s.dispatchEvent(new Event('change',{bubbles:true}));return s.value})()"; sleep 5; }
tab(){ go; mjs "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(e=>e.getBoundingClientRect().height>0&&e.innerText.trim()=='$1');t.click();return 1})()" >/dev/null; sleep 3; }
sel 'pyStructure' list; sel 'pyDeclarePagesDataSource' ReportDefinition
bash "$T"/ds_setn.sh "$F" 'pyLoadReportDefinition' "$RD"
tab Parameters
bash "$T"/ds_setn.sh "$F" 'pyParameters$l1$ppyParametersParamName' "$P"; bash "$T"/ds_setn.sh "$F" 'pyParameters$l1$ppyParametersParamDesc' "$PD"
sel 'pyParameters$l1$ppyParametersParamReq' '-1'
tab Definition
go; mjs '(()=>{const a=[...document.querySelectorAll("a")].filter(e=>e.getBoundingClientRect().height>0&&e.innerText.trim()=="Parameters");if(!a.length)return "nolink";a[0].click();return 1})()' >/dev/null; sleep 4
bash "$T"/ds_setn.sh "$F" 'pyActivityParams$l1$ppyValue' "param.$P"
go; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=="Submit");b.click();return 1})()' >/dev/null; sleep 3
go; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 8
go; mjs '[...document.querySelectorAll("input,select")].filter(e=>/pyStructure$|pyScope$|pyDeclarePagesDataSource$|pyLoadReportDefinition$|ParamName$|ParamReq$/.test(e.name)).map(e=>e.name.replace(/^.*\$p(?=py)/,"")+"="+e.value).join(" ;; ")'
go; "$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const m=t.match(/This record has.{0,120}/);return m?m[0]:"no banner"})()' 2>&1 | tail -1
