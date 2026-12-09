#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_dt_rows.sh TABLABEL — READ-ONLY: click an open Dev Studio rule tab (data transform) and print header + every row
# (nested rows indented by their $lN path): Action | Target | Relation | Source. Proven 2026-11-03 (practice instance).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
pega_tab >/dev/null; devframe
"$B" js "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(x=>x.offsetParent&&x.innerText.trim().startsWith('$1'));if(!t)return 'none';t.click();return 'ok'})()" | tail -1 | grep -q ok || { echo "ERR tab $1 not open"; exit 1; }
sleep 5
# expand collapsed child rows first (collapsed children are not rendered, 2026-11-04)
for f in $(devframe; "$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)&&f.offsetParent).map(f=>f.name).join(" ")' | tail -1); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 && { "$B" js '[...document.querySelectorAll("[title]")].filter(x=>x.offsetParent&&/Expand to show child rows/i.test(x.title)).forEach(x=>x.click())' >/dev/null; break; }; done; sleep 3
for f in $(devframe; "$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)&&f.offsetParent).map(f=>f.name).join(" ")' | tail -1); do devframe; "$B" frame --name "$f" >/dev/null 2>&1 && break; done
"$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const h=(t.match(/Edit Data Transform: .{0,120}?RS: \S+/)||["?"])[0];const msg=(t.match(/This record has[^.]{0,100}/)||[""])[0];
const rows={};[...document.querySelectorAll("input,select,textarea")].filter(x=>/pyProperties\$l/.test(x.name||"")&&x.type!="hidden").forEach(x=>{const m=x.name.match(/^(.*pyProperties\$l\d+)\$ppy(\w+)$/);if(!m)return;const k=m[1].replace(/\$PpyNewResults|\$PRH_\d+/g,"");(rows[k]=rows[k]||{})[m[2]]=x.tagName=="SELECT"?(x.options[x.selectedIndex]||{}).text:x.value});
const out=Object.keys(rows).map(k=>{const r=rows[k];const path=(k.match(/\$l\d+/g)||[]).map(s=>s.slice(2)).join(".");const d=(path.split(".").length-1);return "  ".repeat(d)+path+" "+[r.ActionName,r.PropertiesName,r.PropertiesRelation,r.PropertiesValue].filter(v=>v!==undefined&&v!=="").join(" | ")});
return h+"\n"+msg+"\n"+out.join("\n")})()' | tail -60
