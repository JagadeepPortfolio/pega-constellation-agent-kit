#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_view_baseline.sh OUTDIR CLASS VIEW... — READ-ONLY (2026-11-07): pxViewMetadata of each step view via ds_view_xml.sh,
# Close All between reads (Dev Studio stops opening forms after ~15 tabs). Writes OUTDIR/<VIEW>.json and prints a one-line summary each.
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1; DSF_SKILL="${DSF_SKILL:-$(cd "$(dirname "$0")" && pwd)}"
OUT="$1"; CL="$2"; shift 2; mkdir -p "$OUT"
closeall(){ pega_tab >/dev/null; devframe; "$B" js '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(a)a.click();return 1})()' >/dev/null; sleep 2; "$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(m)m.click();return 1})()' >/dev/null; sleep 3; }
for V in "$@"; do
  pega_tab >/dev/null; devframe
  d=$("$B" js '(()=>{const o=[];document.querySelectorAll("iframe").forEach(f=>{try{if(f.contentWindow.pega.u.d.isFormDirty(true))o.push(f.name)}catch(e){}});return o.join(",")})()' | tail -1)
  [ -n "$d" ] && { echo "STOP dirty forms ($d)"; exit 1; }
  closeall
  bash "$DSF_SKILL/ds_view_xml.sh" "$V" "$CL" > "$OUT/$V.json" 2>&1
  n=$(grep -oE '"(name|label|value)":"[^"]{1,60}"' "$OUT/$V.json" | wc -l | tr -d ' ')
  echo "$V: $(wc -c < "$OUT/$V.json" | tr -d ' ') bytes, $n name/label/value tokens"
done
closeall
