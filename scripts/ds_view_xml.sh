#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_view_xml.sh VIEWNAME [CLASS] — READ-ONLY: Dev Studio search → open the View rule (optionally the row whose class matches CLASS)
# → Actions › View XML → print <pxViewMetadata> JSON (the saved Constellation config: fields, conditions, data-page parameters).
# Closes the XML tab. Proven 2026-11-04 (a view with an embedded list).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1
V="$1"; C="${2:-}"; [ -z "$V" ] && { echo "usage: ds_view_xml.sh VIEWNAME [CLASS]"; exit 2; }
pega_tab || exit 1; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] || to_devstudio >/dev/null; sleep 1; "$B" frame main >/dev/null
ds_search "$V" >/dev/null; devframe
r=$(mjs "(()=>{const a=[...document.querySelectorAll('a')].filter(x=>x.offsetParent&&x.innerText.trim()=='$V');const v=a.find(x=>{const t=x.closest('tr').closest('table').closest('tr').innerText;return /View/.test(t)&&('$C'===''||t.indexOf('$C')>=0)});if(!v)return 'nf';v.click();return 'ok'})()"); [ "$r" = ok ] || { echo "ERR view $V not found"; exit 1; }
F=""; for i in $(seq 1 10); do sleep 2; devframe; L=$("$B" js '[...document.querySelectorAll("iframe")].map(f=>f.name).join(",")' | tail -1)
  IFS=',' read -r -a _parts_f <<< "$L"; for f in "${_parts_f[@]}"; do devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue; [ "$("$B" js "document.body.innerText.replace(/\s+/g,' ').indexOf('ID: $V ')>=0&&/View:/.test(document.body.innerText)?1:0" | tail -1)" = 1 ] && { F=$f; break; }; done; [ -n "$F" ] && break; done
[ -z "$F" ] && { echo "ERR form for $V did not open"; exit 1; }
before=$("$B" tabs 2>&1 | grep -oE '^\s*→?\s*\[[0-9]+\]' | grep -oE '[0-9]+' | sort -n | tail -1)
act(){ devframe; "$B" frame --name "$F" >/dev/null; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 2
  "$B" js "(()=>{const m=[...document.querySelectorAll('[role=menuitem]')].find(x=>x.offsetParent&&x.innerText.trim()=='$1');if(!m)return 0;(m.querySelector('a')||m).click();return 1})()" | tail -1; }
[ "$(act Refresh)" = 1 ] && sleep 6   # reload the form from the database (an already-open tab can be stale)
devframe; "$B" frame --name "$F" >/dev/null; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.offsetParent);b.click();return 1})()' >/dev/null; sleep 2
"$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem]")].find(x=>x.offsetParent&&x.innerText.trim()=="View XML");(m.querySelector("a")||m).click();return 1})()' >/dev/null; sleep 6
T=$("$B" tabs 2>&1 | grep -oE '\[[0-9]+\]' | grep -oE '[0-9]+' | sort -n | tail -1); [ "$T" -gt "${before:-0}" ] || { echo "ERR no XML tab"; exit 1; }
"$B" tab "$T" >/dev/null; "$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const i=t.indexOf("<pxViewMetadata>"),j=t.indexOf("</pxViewMetadata>");return i<0?"NO pxViewMetadata":t.slice(i+16,j)})()' | tail -1
"$B" closetab "$T" >/dev/null 2>&1; pega_tab >/dev/null
