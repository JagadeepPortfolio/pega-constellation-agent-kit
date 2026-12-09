#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_flow_baseline.sh OUTDIR CLASS FLOW... — READ-ONLY (2026-11-07): ds_flow_xml.sh for each flow with Close All BETWEEN reads.
# Without Close All, a batch of reads fails on some flows ("Cannot read properties of undefined (reading 'click')"): the
# next form is not rendered/visible yet and its Actions button is not found. Use PEGA_APP=MyApp2|MyApp for the context.
D="$(cd "$(dirname "$0")" && pwd)"; . "$D/as-lib.sh" >/dev/null 2>&1
OUT=$1 CLS=$2; shift 2; mkdir -p "$OUT"
closeall(){ pega_tab >/dev/null; devframe; "$B" js '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(a)a.click();return 1})()' >/dev/null; sleep 2
  "$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(m)m.click();return 1})()' >/dev/null; sleep 4; }
for F in "$@"; do closeall; DSF_XML_OUT=/private/tmp/dsf-$F.xml bash "$D/ds_flow_xml.sh" "$F" "$CLS" > "$OUT/$F.txt" 2>&1; cp /private/tmp/dsf-"$F".xml "$OUT/$F.xml" 2>/dev/null
  echo "== $F: shapes=$(grep -c '^SHAPE' "$OUT/$F.txt")"; done; closeall
