#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_role_grid.sh ROLE [ROLE...] — READ-ONLY: open each Access Role Name in Dev Studio (openRuleByClassAndName) and print its
# Access Class grid (ARO rows: class + Read inst, Write inst, Delete inst, Read rules, Write rules, Delete rules, Exec reports,
# Exec activities, Privileges, Settings), then Close All. Needs PEGA_TAB=<own tab>. Switches the tab to Dev Studio.
cd "${PEGA_WORKDIR:?source config/pega.env}"; . "$PEGA_KIT_TOOLS"/as-lib.sh >/dev/null 2>&1
pega_tab >/dev/null 2>&1; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega App Studio" ] && { to_devstudio >/dev/null 2>&1; sleep 6; }
closeall(){ devframe; mjs '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(!a)return 0;a.click();return 1})()' >/dev/null; sleep 2
  mjs '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(!m)return 0;m.click();return 1})()' >/dev/null; sleep 3; }
# One role at a time: hidden gadgets have height 0, so only the visible (last opened) form can be read reliably.
for R in "$@"; do closeall; devframe; mjs "pega.desktop.openRuleByClassAndName('$(printf %s "${R}" | tr "[:lower:]" "[:upper:]")','Rule-Access-Role-Name');1" >/dev/null; sleep 9
devframe; for f in $("$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do
  devframe; "$B" frame --name "$f" >/dev/null
  mjs '(()=>{const t=(document.body.innerText||"").replace(/\s+/g," ");const id=(t.match(/ID: (\S+)/)||[])[1];if(!id)return (t.match(/Unable to open instance \S+|Please log in/)||[""])[0];
    const rows=[...document.querySelectorAll("tr")].filter(r=>/^[A-Z][\w-]+-/.test((r.cells[0]||{}).innerText?.trim()||"")&&r.cells.length>=9);
    const seen=new Set();const out=rows.map(r=>[...r.cells].map(c=>c.innerText.trim().replace(/^no value$/,"·")||"·").slice(0,11).join(" ")).filter(x=>!seen.has(x)&&seen.add(x));
    return id+" ;; "+(out.length?out.join(" ;; "):"(no AROs)")})()' | grep -v '^$' | sed 's/ ;; /\n   /g'
done; done
closeall
