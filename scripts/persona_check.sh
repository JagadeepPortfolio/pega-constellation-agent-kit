#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# persona_check.sh OPERATOR — persona login check in an ISOLATED headless browse daemon (own cookies; the developer's GStack tab
# stays signed in). Logs off the current user, logs in OPERATOR with the developer-provided dev password ($PEGA_PERSONA_PW,
# never printed; the developer confirmed 2026-11-09 that ALL dev operators incl. @MyApp share it), accepts the cookie banner (developer approved 2026-11-09), prints portal title, nav, Create menu, home text and
# work-queue choices. Dev/test instance only. (2026-11-09)
cd "${PEGA_WORKDIR:?source config/pega.env}" || exit 1
: "${PEGA_PERSONA_PW:?export PEGA_PERSONA_PW (persona test password) - never stored in files}"  # check before logging anyone off
export BROWSE_STATE_FILE=$PEGA_PERSONA_BROWSE_STATE; B=$GSTACK_BROWSE
H=https://${PEGA_HOST:?set PEGA_HOST (config/pega.env)}; OP="$1"; [ -z "$OP" ] && { echo "usage: persona_check.sh OPERATOR"; exit 2; }
j(){ "$B" js "$1" 2>/dev/null; }
clickt(){ j "(()=>{const b=[...document.querySelectorAll('button,a,[role=menuitem]')].find(x=>x.offsetParent&&(x.innerText||'').trim()=='$1');if(!b)return 'no:$1';b.click();return 'ok'})()"; }
# log off whoever is signed in (avatar menu › Log off); fall back to a fresh daemon
if [ -z "$(j 'document.querySelector("input[name=UserIdentifier]")?"login":""')" ]; then
  [ "$(j '[...document.querySelectorAll("[role=menuitem]")].some(x=>x.offsetParent&&x.innerText.trim()=="Log off")?"open":""')" = open ] || {
  j '(()=>{const a=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&/^Account - /.test(x.getAttribute("aria-label")||""));if(!a)return "noavatar";a.click();return "ok"})()' >/dev/null; sleep 2; }
  [ "$(clickt 'Log off')" = ok ] && sleep 6
  [ -n "$(j 'document.querySelector("input[name=UserIdentifier]")?"login":""')" ] || { "$B" goto "$H/prweb/PRAuth/app/default/?pyActivity=Code-Security.pzLogoff" >/dev/null 2>&1; sleep 4; }
fi
"$B" goto "$H/prweb/" >/dev/null 2>&1; sleep 4
[ -n "$(j 'document.querySelector("input[name=UserIdentifier]")?"login":""')" ] || { echo "ERR not on login page: $(j 'document.title')"; exit 1; }
"$B" fill 'input[name=UserIdentifier]' "$OP" >/dev/null; "$B" fill 'input[name=Password]' "${PEGA_PERSONA_PW:?export PEGA_PERSONA_PW (persona test password) - never stored in files}" >/dev/null
j '(()=>{const b=[...document.querySelectorAll("button,input[type=submit]")].find(x=>x.offsetParent&&/log ?in/i.test(x.innerText||x.value||""));b&&b.click();return 1})()' >/dev/null; sleep 14
[ "$(clickt Accept)" = ok ] && sleep 10
err=$(j 'document.body.innerText.replace(/\s+/g," ").match(/(invalid|incorrect|disabled|locked|not authorized|failed)[^.]{0,100}/i)?.[0]||""')
echo "== $OP  title: $(j 'document.title')  url: $("$B" url | sed -E 's#.*/prweb/app/([^/?]*).*#\1#')  ${err:+ERR: $err}"
echo "   pcore: $(j '(()=>{try{const e=PCore.getEnvironmentInfo();return "portal="+e.getPortalName()+" ag="+e.getAccessGroup()+" op="+e.getOperatorIdentifier()}catch(x){return "n/a"}})()')"
echo "   nav: $(j '[...document.querySelectorAll("nav a, nav button, [role=navigation] a")].filter(x=>x.offsetParent).map(x=>x.innerText.trim()).filter(Boolean).join(" | ")')"
if [ "$(clickt Create)" = ok ]; then sleep 3; echo "   create: $(j '[...document.querySelectorAll("[role=menuitem]")].filter(x=>x.offsetParent).map(x=>x.innerText.trim()).join(" | ")')"; "$B" press Escape >/dev/null; else echo "   create: (no Create button)"; fi
clickt Home >/dev/null; sleep 5
echo "   home: $(j 'document.body.innerText.replace(/\s+/g," ").replace(/.*?Announcements The Announcements widget.*?Announcements widget/,"").slice(0,500)')"
echo "   queue choices: $(j '[...document.querySelectorAll("select option,[role=option],[role=tab]")].filter(x=>x.offsetParent||x.tagName=="OPTION").map(x=>x.innerText.trim()).filter(t=>/@|queue|Work/i.test(t)).join(" | ")')"
