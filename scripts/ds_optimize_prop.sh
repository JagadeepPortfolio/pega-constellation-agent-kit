#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_optimize_prop.sh CLASS PROP — "Optimize for reporting" on a TOP-LEVEL property of a class mapped to a table (e.g. case class).
# Safe variant of the skill's optprop.sh: never closes other Dev Studio tabs (the tab strip is shared with the developer). Opens the
# property by key, Actions › Optimize for reporting (unless a wizard for it is already open), ticks the eligible classes, Next, Next,
# waits for the result, Finish. Prints the wizard's column line and result. Embedded single-page properties fail (pr_other) – see GD-16.
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/dsf.env"; . "$KIT_ROOT"/scripts/dsf-lib.sh >/dev/null 2>&1
C="$1" P="$2"; [ -z "$P" ] && { echo "usage: ds_optimize_prop.sh CLASS PROP"; exit 2; }
pega_tab >/dev/null || exit 1; case "$("$B" url)" in *"${PEGA_HOST:?set PEGA_HOST (config/pega.env)}"*) ;; *) echo "ERR wrong host"; exit 1;; esac
findwiz(){ local f; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget/.test(f.name)).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  mjs "(()=>{const t=document.body.innerText.replace(/\\s+/g,' ');return t.indexOf('Property Optimization')>=0&&t.indexOf('Property Optimization for $P ')>=0?'y':''})()" | grep -q y && { echo "$f"; return 0; }; done; return 1; }
W=$(findwiz)
if [ -z "$W" ]; then
  devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${C}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${P}" | tr "[:lower:]" "[:upper:]")','Rule-Obj-Property');1" >/dev/null; sleep 7
  F=$(ds_gadget_for "$P" "$C" 2>/dev/null) || { echo "ERR property form $C.$P"; exit 1; }
  devframe; "$B" frame --name "$F" >/dev/null
  mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 2
  mjs '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>x.innerText.trim()=="Optimize for reporting"&&x.getBoundingClientRect().height>0);if(!e)return 0;(e.querySelector("a")||e).click();return 1})()' | grep -q 1 || { echo "ERR no Optimize menu"; exit 1; }
  for i in 1 2 3 4 5; do sleep 4; W=$(findwiz) && break; done
fi
[ -n "$W" ] || { echo "ERR no wizard for $P"; exit 1; }
go(){ devframe; "$B" frame --name "$W" >/dev/null; }
go; t=$(mjs 'document.body.innerText.replace(/\s+/g," ")'); echo "$t" | grep -q "Unable to perform" && { echo "ERR $(echo "$t" | grep -oE 'Unable to perform[^.]*\.[^.]*')"; exit 1; }
echo "column: $(echo "$t" | grep -oE 'exposed as a [A-Z]+(\([0-9]+\))? column' | head -1) | classes: $(echo "$t" | grep -oE "$C\([0-9]+\)" | head -1)"
mjs '(()=>{const c=[...document.querySelectorAll("input[type=checkbox]")].filter(i=>i.offsetParent);c.forEach(i=>{if(!i.checked)i.click()});return c.length})()' >/dev/null
nx(){ go; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>/^Next/.test((x.innerText||"").trim())&&x.offsetParent);if(!b)return 0;b.click();return 1})()'; }
[ "$(nx)" = 1 ] || { echo "ERR next1"; exit 1; }; sleep 8
[ "$(nx)" = 1 ] || { echo "ERR next2: $(go; mjs 'document.body.innerText.replace(/\s+/g," ").slice(0,300)')"; exit 1; }
for i in $(seq 1 25); do sleep 6; go; t=$(mjs 'document.body.innerText.replace(/\s+/g," ")'); echo "$t" | grep -qiE "successful|failed|error" && break; done
echo "result: $(echo "$t" | grep -oiE '(Optimization|Property optimization)[^.]{0,160}(successful|failed|completed)[^.]{0,80}' | head -1)"
go; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>/Finish/.test(x.innerText||"")&&x.offsetParent);if(b)b.click();return 1})()' >/dev/null; sleep 2
