#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_op_disabled.sh OPERATOR... — READ-ONLY (2026-11-07): open each Operator ID by key (Close All between) and print
# DISABLED/enabled from the Security tab checkbox "Disable Operator", plus the default access group. Changes nothing.
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/as-lib.sh" >/dev/null 2>&1
closeall(){ pega_tab >/dev/null; devframe; "$B" js '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(a)a.click();return 1})()' >/dev/null; sleep 2
  "$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(m)m.click();return 1})()' >/dev/null; sleep 3; }
for O in "$@"; do closeall; devframe; "$B" js "pega.desktop.openRuleByClassAndName('$(printf %s "${O}" | tr "[:lower:]" "[:upper:]")','Data-Admin-Operator-ID');1" >/dev/null; sleep 8; devframe
  F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].filter(f=>/PegaGadget/.test(f.name)&&f.getBoundingClientRect().height>0);return f.length?f[f.length-1].name:'none'})()")
  [ "$F" = none ] && { echo "$O: NOT OPENED"; continue; }; "$B" frame --name "$F" >/dev/null
  "$B" js '(()=>{const t=[...document.querySelectorAll("[role=tab]")].find(e=>e.offsetParent&&e.innerText.trim()=="Security");if(t)t.click();return 1})()' >/dev/null; sleep 3
  echo "$O: $("$B" js '(()=>{if(/Failure opening/.test(document.body.innerText))return "NOT FOUND";const c=[...document.querySelectorAll("input[type=checkbox]")].find(x=>/Disable Operator/.test(((x.closest("label")||x.parentElement||{}).innerText||"")));const ag=[...document.querySelectorAll("input")].filter(x=>/ppyLabel$/.test(x.name)&&/pyAccessGroup|opid|AccessGroup/i.test(x.name+"")).map(x=>x.value);return (c?(c.checked?"DISABLED":"enabled"):"?")+" | AG "+(ag.join(",")||"?")})()')"
done; closeall
