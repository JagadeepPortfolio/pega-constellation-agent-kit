#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_saveas.sh RULEID "NEW LABEL" [CLASS] — (env SAVEAS_CLASS = new Apply-to class) Save As of an existing rule into PEGA_CTX / PEGA_RS / PEGA_RSV (identifier follows the label).
# Steps proven by hand 2026-11-05 (a report definition saved under a new name): the Save menu is the UNLABELLED button right of Save
# (mark it by position, real click) → "Save as" (last visible item) → new "Save As …" gadget → label, context radio, ruleset → Create and open.
# Script assembled afterwards: not yet run end-to-end as a script.
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh"
ID="$1"; LBL="$2"; C="${3:-}"; [ -z "$LBL" ] && { echo "usage: ds_saveas.sh RULEID \"NEW LABEL\" [CLASS]"; exit 2; }
: "${PEGA_CTX:?set PEGA_CTX}"; : "${PEGA_RS:?set PEGA_RS}"; : "${PEGA_RSV:?set PEGA_RSV}"
pega_tab >/dev/null || exit 1; F=$(ds_open "$ID" "$C") || exit 1; devframe; "$B" frame --name "$F" >/dev/null
mjs '(()=>{document.querySelectorAll("[data-pick=sarrow]").forEach(x=>x.removeAttribute("data-pick"));const s=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.getBoundingClientRect().height>0);const r=s.getBoundingClientRect();const c=[...document.querySelectorAll("button")].filter(b=>b!==s&&b.getBoundingClientRect().height>0&&Math.abs(b.getBoundingClientRect().top-r.top)<10&&b.getBoundingClientRect().left>=r.right-5&&b.getBoundingClientRect().left<r.right+60);if(!c.length)return "none";c[0].setAttribute("data-pick","sarrow");return "ok"})()' | grep -q ok || { echo "ERR Save arrow not found"; exit 1; }
"$B" click '[data-pick="sarrow"]' >/dev/null 2>&1; sleep 3
mjs '(()=>{const m=[...document.querySelectorAll("[role=menuitem],li")].filter(x=>x.getBoundingClientRect().height>0&&(x.innerText||"").trim()=="Save as");if(!m.length)return "nomenu";const e=m[m.length-1];(e.querySelector("a")||e).click();return "ok"})()' | grep -q ok || { echo "ERR Save as menu"; exit 1; }
sleep 9; G=""; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)&&f.getBoundingClientRect().height>0).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name "$f" >/dev/null; mjs 'document.body.innerText.startsWith("Save As")||/^\s*Save As /.test(document.body.innerText)?1:0' | grep -q 1 && { G=$f; break; }; done
[ -z "$G" ] && { echo "ERR Save As form not found"; exit 1; }
bash "$DSF"/ds_setn.sh "$G" 'ppyLabel' "$LBL" >/dev/null
[ -n "${SAVEAS_CLASS:-}" ] && { bash "$DSF"/ds_setn.sh "$G" 'ppyClassName' "$SAVEAS_CLASS" >/dev/null; "$B" press Tab >/dev/null 2>&1; sleep 4; }   # 2026-11-05: optional target class (Apply to)
devframe; "$B" frame --name "$G" >/dev/null
mjs "(()=>{const r=[...document.querySelectorAll('input[type=radio]')].find(x=>/ApplicationInsName/.test(x.name)&&x.value==='$PEGA_CTX');if(!r)return 'noctx';if(!r.checked){r.click();r.dispatchEvent(new Event('change',{bubbles:true}))}return 'ok'})()" | grep -q ok || { echo "ERR context $PEGA_CTX not offered"; exit 1; }; sleep 4
for kv in "RuleSet:$PEGA_RS" "RuleSetVersion:$PEGA_RSV"; do k=${kv%%:*}; v=${kv#*:}; devframe; "$B" frame --name "$G" >/dev/null
  mjs "(()=>{const s=[...document.querySelectorAll('select')].find(x=>x.name.endsWith('ppy$k'));if(!s)return 'nosel';const o=[...s.options].find(x=>x.text.trim()==='$v'||x.value==='$v');if(!o)return 'noopt';s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" | grep -q ok || { echo "ERR $k $v"; exit 1; }; sleep 3; done
devframe; "$B" frame --name "$G" >/dev/null
echo "form: $(mjs '[...document.querySelectorAll("input,select")].filter(e=>e.getBoundingClientRect().height>0&&(e.checked||/Label|ClassName|RuleSet/.test(e.name))).map(e=>e.name.replace(/^.*\$p(?=py)/,"")+"="+e.value).join(" | ")') | $(mjs '(document.body.innerText.replace(/\s+/g," ").match(/Identifier \S+/)||["?"])[0]')"
[ "$(mjs "[...document.querySelectorAll('select')].find(x=>x.name.endsWith('ppyRuleSet')).value")" = "$PEGA_RS" ] || { echo "ERR ruleset mismatch – not creating"; exit 1; }
ds_btn "$G" "Create and open" >/dev/null; sleep 14
devframe; "$B" frame --name "$G" >/dev/null; echo "OPEN $(mjs '(document.body.innerText.replace(/\s+/g," ").match(/Edit [^:]{0,40}: .{0,140}?RS: \S+/)||["? (check the form)"])[0]') [frame $G]"
