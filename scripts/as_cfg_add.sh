#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_cfg_add.sh "NAME" ID "SET" TYPE VALUE ["DESCRIPTION"] — App Studio › Settings › Configurations › Add configuration (proven 2026-11-12, MyApp2
# "Timer Intervals"). Run with PEGA_TAB=<own Dev Studio tab>, app already switched. Order matters: Name/Description/ID → Type picker → value
# → Configuration set picker → real-click Submit. Anypicker recipe: focus field + type 1 char (opens popover #po0) → clear #anypicker-input by JS →
# real-click #anypicker-input → type query → click the matching li[role=treeitem]. Never use a token "remove" button (it hit the wrong picker).
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; pega_tab >/dev/null || exit 1
NAME="$1" ID="$2" SET="$3" TYPE="$4" VAL="$5" DESC="${6:-}"; [ -z "$VAL" ] && { echo 'usage: as_cfg_add.sh "NAME" ID "SET" TYPE VALUE ["DESC"]'; exit 2; }
q(){ python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1"; }
to_appstudio >/dev/null; asframe
mjs "(()=>{const a=[...document.querySelectorAll('a,button')].find(x=>x.offsetParent&&x.innerText.trim()=='Settings');a&&a.click();return 1})()" >/dev/null; sleep 4
mjs "(()=>{const a=[...document.querySelectorAll('a')].find(x=>x.offsetParent&&x.innerText.trim()=='Configurations');a&&a.click();return 1})()" >/dev/null; sleep 8; asframe
[ "$(mjs "document.body.innerText.includes($(q "$NAME"))?'y':''")" = y ] && { echo "EXISTS: $NAME – nothing done"; exit 0; }
mjs "(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=='Add configuration');document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));b.setAttribute('data-pick','addcfg');return 1})()" >/dev/null
"$B" click '[data-pick=addcfg]' >/dev/null 2>&1; sleep 5; asframe
fl(){ mjs "(()=>{const e=[...document.querySelectorAll('[role=dialog] input,[role=dialog] textarea')].find(x=>x.getBoundingClientRect().height>0&&(x.labels?.[0]?.innerText||'').trim()==$(q "$1"));document.querySelectorAll('[data-pick]').forEach(z=>z.removeAttribute('data-pick'));if(!e)return 'nf';e.setAttribute('data-pick','f');return 'ok'})()" >/dev/null; "$B" fill '[data-pick=f]' "$2" >/dev/null 2>&1; }
pick(){ # $1 field label, $2 query, $3 exact option
  mjs "(()=>{const i=[...document.querySelectorAll('[role=dialog] input')].find(x=>x.getBoundingClientRect().height>0&&(x.labels?.[0]?.innerText||'').trim()==$(q "$1"));i.focus();return 1})()" >/dev/null
  "$B" type "${2:0:1}" >/dev/null 2>&1; sleep 3
  mjs "(()=>{const i=document.querySelector('#anypicker-input');if(!i)return 0;i.value='';i.dispatchEvent(new Event('input',{bubbles:true}));return 1})()" >/dev/null
  "$B" click '#anypicker-input' >/dev/null 2>&1; "$B" type "$2" >/dev/null 2>&1; sleep 5
  mjs "(()=>{const c=[...document.querySelectorAll('#apresults-list li,#apresults-list [role=treeitem]')].filter(x=>x.getBoundingClientRect().height>0&&x.textContent.trim()==$(q "$3"));document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));if(!c.length)return 0;c[0].setAttribute('data-pick','opt');return 1})()" | grep -q 1 || { echo "ERR no option '$3' for $1"; return 1; }
  "$B" click '[data-pick=opt]' >/dev/null 2>&1; sleep 4; }
fl Name "$NAME"; [ -n "$DESC" ] && fl Description "$DESC"; sleep 1; fl ID "$ID"
pick Type "${TYPE:0:3}" "$TYPE" || exit 1
mjs "(()=>{const i=[...document.querySelectorAll('[role=dialog] input[type=number],[role=dialog] input')].filter(x=>x.getBoundingClientRect().height>0&&!x.labels?.[0]&&!x.id.startsWith('anypicker'))[0];document.querySelectorAll('[data-pick]').forEach(z=>z.removeAttribute('data-pick'));if(!i)return 0;i.setAttribute('data-pick','v');return 1})()" >/dev/null
"$B" fill '[data-pick=v]' "$VAL" >/dev/null 2>&1
pick "Configuration set" "${SET%% *}" "$SET" || exit 1
STATE=$(mjs "JSON.stringify([...document.querySelectorAll('[role=dialog] input,[role=dialog] select')].filter(x=>x.getBoundingClientRect().height>0).map(x=>(x.labels?.[0]?.innerText||'?').slice(0,18)+'='+(x.tagName=='SELECT'?x.options[x.selectedIndex]?.text:x.value).slice(0,30)))")
echo "form: $STATE"
echo "$STATE" | grep -q "Configuration set=$SET" && echo "$STATE" | grep -q "Type=$TYPE" && echo "$STATE" | grep -q "ID=$ID" || { echo "ERR form incomplete – NOT submitted (dialog left open)"; exit 1; }
mjs "(()=>{const b=[...document.querySelectorAll('[role=dialog] button')].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=='Submit');document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));b.setAttribute('data-pick','sub');return 1})()" >/dev/null
"$B" click '[data-pick=sub]' >/dev/null 2>&1; sleep 8; asframe
echo "row: $(mjs "(()=>{const r=[...document.querySelectorAll('tr')].find(x=>x.getBoundingClientRect().height>0&&!x.querySelector('tr')&&x.innerText.includes($(q "$NAME")));return r?r.innerText.replace(/\s+/g,' ').slice(0,200):'NOT CREATED'})()")"
