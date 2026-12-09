#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_saveas_class.sh SRC_CLASS SRC_ID RULETYPE "NEW LABEL" TARGET_CLASS — Save As a rule into another class (MyApp context/ruleset from dsf.env).
# Proven 2026-11-05 (a When rule saved into a sibling class): open by class+type, Save-arrow (unlabelled button right of Save),
# click the VISIBLE a[role=menuitem] "Save as" inside the rule frame (the skill's ds_saveas.sh clicked a hidden li → no form), new gadget,
# label + class (Tab) + context radio + ruleset/version, readout, Create and open.
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh >/dev/null 2>&1; . "${PEGA_KIT_TOOLS:?source config/pega.env}"/dsf.env
SC="$1"; SID="$2"; RT="$3"; LBL="$4"; TC="$5"; [ -z "$TC" ] && { echo "usage: ds_saveas_class.sh SRC_CLASS SRC_ID RULETYPE LABEL TARGET_CLASS"; exit 2; }
pega_tab >/dev/null || exit 1; "$B" frame main >/dev/null
gl(){ devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")'; }
b0=$(gl); devframe; K="$(printf %s "${SC}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${SID}" | tr "[:lower:]" "[:upper:]")"; [ "$SC" = "-" ] && K="$(printf %s "${SID}" | tr "[:lower:]" "[:upper:]")"   # data pages: pass SRC_CLASS "-" (key without class)
mjs "pega.desktop.openRuleByClassAndName('$K','$RT');1" >/dev/null; sleep 10; b1=$(gl)
F=$(comm -13 <(tr ' ' '\n' <<<"$b0"|sort) <(tr ' ' '\n' <<<"$b1"|sort) | head -1)
[ -z "$F" ] && F=$(. "$KIT_ROOT"/scripts/dsf-lib.sh >/dev/null 2>&1; [ "$SC" = "-" ] && ds_resolve "$SID" || ds_resolve "$SID" "$SC")
[ -z "$F" ] && { echo "ERR source form not open"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null
DIRECT=$(mjs '(()=>{document.querySelectorAll("[data-pick]").forEach(x=>x.removeAttribute("data-pick"));const d=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save as"&&x.getBoundingClientRect().height>0);if(d){d.setAttribute("data-pick","saitem");return "direct"}return ""})()')   # locked rules show a direct Save as button (2026-11-10)
if [ "$DIRECT" != direct ]; then
mjs '(()=>{document.querySelectorAll("[data-pick]").forEach(x=>x.removeAttribute("data-pick"));const s=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.getBoundingClientRect().height>0);if(!s)return "nosave";const r=s.getBoundingClientRect();const b=[...document.querySelectorAll("button")].filter(x=>{const q=x.getBoundingClientRect();return q.height>0&&q.left>=r.right-2&&q.left<r.right+60&&Math.abs(q.top-r.top)<10});if(!b.length)return "noarrow";b[0].setAttribute("data-pick","sarrow");return "ok"})()' | grep -q ok || { echo "ERR no save arrow"; exit 1; }
"$B" click '[data-pick="sarrow"]' >/dev/null 2>&1; sleep 3; devframe; "$B" frame --name "$F" >/dev/null
mjs '(()=>{const a=[...document.querySelectorAll("a[role=menuitem]")].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=="Save as");if(!a)return "nomenu";a.setAttribute("data-pick","saitem");return "ok"})()' | grep -q ok || { echo "ERR no visible Save as item"; exit 1; }
fi
b2=$(gl); sleep 2; "$B" click '[data-pick="saitem"]' >/dev/null 2>&1; sleep 10; b3=$(gl)
# 2026-11-05: the first item click can land while the menu is still opening – retry once if no new gadget appeared
[ "$b2" = "$b3" ] && { devframe; "$B" frame --name "$F" >/dev/null; "$B" click '[data-pick="saitem"]' >/dev/null 2>&1; sleep 10; b3=$(gl); }
G=$(comm -13 <(tr ' ' '\n' <<<"$b2"|sort) <(tr ' ' '\n' <<<"$b3"|sort) | head -1); [ -z "$G" ] && { echo "ERR Save As form not found"; exit 1; }
bash "$DSF_SKILL"/ds_setn.sh "$G" 'ppyLabel' "$LBL" >/dev/null; bash "$DSF_SKILL"/ds_setn.sh "$G" 'ppyClassName' "$TC" >/dev/null; "$B" press Tab >/dev/null 2>&1; sleep 5
devframe; "$B" frame --name "$G" >/dev/null
mjs "(()=>{const r=[...document.querySelectorAll('input[type=radio]')].find(x=>/ApplicationInsName/.test(x.name)&&x.value==='$PEGA_CTX');if(!r)return 'noctx';if(!r.checked){r.click();r.dispatchEvent(new Event('change',{bubbles:true}))}return 'ok'})()" | grep -q ok || { echo "ERR context"; exit 1; }; sleep 6
for kv in "RuleSet:$PEGA_RS" "RuleSetVersion:$PEGA_RSV"; do k=${kv%%:*}; v=${kv#*:}; devframe; "$B" frame --name "$G" >/dev/null
  mjs "(()=>{const s=[...document.querySelectorAll('select')].find(x=>x.name.endsWith('ppy$k'));if(!s)return 'nosel';const o=[...s.options].find(x=>x.text.trim()==='$v'||x.value==='$v');if(!o)return 'noopt';s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" >/dev/null; sleep 3; done
devframe; "$B" frame --name "$G" >/dev/null
RO=$(mjs '[...document.querySelectorAll("input,select")].filter(e=>e.getBoundingClientRect().height>0&&(e.checked||/Label|ClassName|RuleSet/.test(e.name))).map(e=>e.name.replace(/^.*\$p(?=py)/,"")+"="+e.value).join(" | ")'); echo "form: $RO"
case "$RO" in *"pyRuleSet=$PEGA_RS"*) ;; *) echo "ERR form mismatch – not creating"; exit 1;; esac
. "$KIT_ROOT"/scripts/dsf-lib.sh >/dev/null 2>&1; ds_btn "$G" "Create and open" >/dev/null; sleep 14
devframe; "$B" frame --name "$G" >/dev/null; echo "OPEN $(mjs '(document.body.innerText.replace(/\s+/g," ").match(/Edit [^:]{0,40}: .{0,140}?RS: \S+/)||["?"])[0]') [frame $G]"
