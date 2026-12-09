#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_saveas_same.sh RULEID CLASS [RULETYPE=Rule-Obj-FlowAction] — Save As a rule into PEGA_CTX/PEGA_RS/PEGA_RSV keeping label + identifier
# (no label retype: the generic ds_saveas.sh retypes the label, which can regenerate the ID). Refuses unless the
# Save As form's Identifier equals FLOWACTION. (2026-11-11, R-15 B-lite)
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/dsf.env; . "$DSF_SKILL/dsf-lib.sh" >/dev/null 2>&1
FA="$1"; CL="$2"; RT="${3:-Rule-Obj-FlowAction}"; pega_tab >/dev/null || exit 1
devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${CL}" | tr "[:lower:]" "[:upper:]")!$(printf %s "${FA}" | tr "[:lower:]" "[:upper:]")','$RT');1" >/dev/null; sleep 10
F=$(devframe; mjs "(()=>{const f=[...document.querySelectorAll('iframe')].find(f=>{try{const t=f.contentDocument.body.innerText.replace(/\\s+/g,' ');const m=t.match(new RegExp('ID: ?$FA( |\$)'));if(!m)return false;const h=t.slice(Math.max(0,m.index-150),m.index);return t.indexOf('CL: $CL')>=0||h.indexOf('CL:')<0}catch(e){return false}});return f?f.name:'nf'})()")
[ "$F" = nf ] && { echo "ERR open $FA"; exit 1; }
devframe; "$B" frame --name "$F" >/dev/null; echo "SRC $(mjs '(document.body.innerText.replace(/\s+/g," ").match(/RS: ?\S+/)||["?"])[0]')"
if [ "$(mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Save as");if(!b)return 0;b.click();return 1})()')" != 1 ]; then
if [ "$(mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getClientRects().length&&x.innerText.trim()=="Save as");if(!b)return 0;b.click();return 1})()')" != 1 ]; then
mjs '(()=>{document.querySelectorAll("[data-pick=sarrow]").forEach(x=>x.removeAttribute("data-pick"));const s=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Save"&&x.getBoundingClientRect().height>0);if(!s)return "nosave";const r=s.getBoundingClientRect();const c=[...document.querySelectorAll("button")].filter(b=>b!==s&&b.getBoundingClientRect().height>0&&Math.abs(b.getBoundingClientRect().top-r.top)<10&&b.getBoundingClientRect().left>=r.right-5&&b.getBoundingClientRect().left<r.right+60);if(!c.length)return "none";c[0].setAttribute("data-pick","sarrow");return "ok"})()' | grep -q ok || { echo "ERR Save arrow"; exit 1; }
"$B" click '[data-pick="sarrow"]' >/dev/null 2>&1; sleep 3
mjs '(()=>{const m=[...document.querySelectorAll("[role=menuitem],li")].filter(x=>x.getBoundingClientRect().height>0&&(x.innerText||"").trim()=="Save as");if(!m.length)return "nomenu";const e=m[m.length-1];(e.querySelector("a")||e).click();return "ok"})()' | grep -q ok || { echo "ERR Save as menu"; exit 1; }
fi
fi
sleep 9; G=""; for f in $(devframe; mjs '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)&&f.getBoundingClientRect().height>0).map(f=>f.name).join(" ")'); do devframe; "$B" frame --name "$f" >/dev/null; mjs '/^\s*Save As /.test(document.body.innerText)?1:0' | grep -q 1 && { G=$f; break; }; done
[ -z "$G" ] && { echo "ERR Save As form not found"; exit 1; }
devframe; "$B" frame --name "$G" >/dev/null
mjs "(()=>{const r=[...document.querySelectorAll('input[type=radio]')].find(x=>/ApplicationInsName/.test(x.name)&&x.value==='$PEGA_CTX');if(!r)return 'noctx';if(!r.checked){r.click();r.dispatchEvent(new Event('change',{bubbles:true}))}return 'ok'})()" | grep -q ok || { echo "ERR context"; exit 1; }; sleep 4
for kv in "RuleSet:$PEGA_RS" "RuleSetVersion:$PEGA_RSV"; do k=${kv%%:*}; v=${kv#*:}; devframe; "$B" frame --name "$G" >/dev/null
  mjs "(()=>{const s=[...document.querySelectorAll('select')].find(x=>x.name.endsWith('ppy$k'));if(!s)return 'nosel';const o=[...s.options].find(x=>x.text.trim()==='$v'||x.value==='$v');if(!o)return 'noopt';s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'ok'})()" | grep -q ok || { echo "ERR $k $v"; exit 1; }; sleep 3; done
devframe; "$B" frame --name "$G" >/dev/null
id=$(mjs '(document.body.innerText.replace(/\s+/g," ").match(/Identifier \*? ?(\S+)/)||["",""])[1]'); rs=$(mjs "[...document.querySelectorAll('select')].find(x=>x.name.endsWith('ppyRuleSet')).value"); rv=$(mjs "[...document.querySelectorAll('select')].find(x=>x.name.endsWith('ppyRuleSetVersion')).value")
echo "form: id=$id rs=$rs $rv"
[ "$id" = "$FA" ] && [ "$rs" = "$PEGA_RS" ] && [ "$rv" = "$PEGA_RSV" ] || { echo "ERR mismatch – not creating (Save As tab left open)"; exit 1; }
mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()==="Create and open"&&x.getBoundingClientRect().height>0);if(!b)return 0;b.click();return 1})()' >/dev/null; sleep 14
devframe; "$B" frame --name "$G" >/dev/null; echo "OPEN $(mjs '(document.body.innerText.replace(/\s+/g," ").match(/ID: .{0,60}?RS: \S+/)||["? (check the form)"])[0]') [frame $G]"
