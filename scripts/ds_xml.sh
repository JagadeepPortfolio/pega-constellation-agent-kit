#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_xml.sh FRAME|RULEID [CLASS] [RULETYPE] — READ-ONLY: open rule form › Actions › View XML (new browser tab), save the XML text to $DSF_XML_OUT
# (default /private/tmp/dsf-rule.xml) and close the tab. Used by ds_flow_xml.sh; handy for any rule (association joins, view metadata).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh"
OUT="${DSF_XML_OUT:-/private/tmp/dsf-rule.xml}"; pega_tab >/dev/null || exit 1; F=$(ds_open "$1" "${2:-}" "${3:-}") || exit 1
before=$("$B" tabs 2>&1 | grep -oE '\[[0-9]+\]' | grep -oE '[0-9]+' | sort -n | tail -1)
devframe; "$B" frame --name "$F" >/dev/null
"$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.innerText.trim()=="Actions"&&x.getBoundingClientRect().height>0);b.click();return 1})()' >/dev/null; sleep 2
r=$(mjs '(()=>{const m=[...document.querySelectorAll("[role=menuitem]")].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=="View XML");if(!m)return "nomenu";(m.querySelector("a")||m).click();return "ok"})()'); [ "$r" = ok ] || { echo "ERR View XML: $r"; exit 1; }
sleep 7; T=$("$B" tabs 2>&1 | grep -oE '\[[0-9]+\]' | grep -oE '[0-9]+' | sort -n | tail -1); [ "$T" -gt "${before:-0}" ] || { echo "ERR no XML tab"; exit 1; }
"$B" tab "$T" >/dev/null; "$B" js 'document.body.innerText' > "$OUT" 2>&1; "$B" closetab "$T" >/dev/null 2>&1; pega_tab >/dev/null
echo "XML $(wc -c < "$OUT" | tr -d ' ') bytes → $OUT"
