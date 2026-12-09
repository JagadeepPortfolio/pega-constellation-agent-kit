#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# xml_batch.sh OUTDIR "NAME|CLASS|RULETYPE" ... — READ-ONLY: ds_xml.sh for each rule (opens + closes its own tab only; no Close All,
# so the developer's open tabs stay). Writes OUTDIR/<NAME>.<RULETYPE short>.xml and prints size + pxObjClass check. (2026-11-09)
cd "${PEGA_WORKDIR:?source config/pega.env}"; . "$PEGA_KIT_TOOLS"/dsf.env; OUT=$1; shift; mkdir -p "$OUT"
for spec in "$@"; do N=${spec%%|*}; R=${spec#*|}; C=${R%%|*}; T=${R#*|}; S=${T#Rule-}; F="$OUT/$N.$S.xml"
  DSF_XML_OUT=$F bash "$DSF_SKILL"/ds_xml.sh "$N" "$C" "$T" >/dev/null 2>&1
  if [ -s "$F" ]; then oc=$(grep -o '<pxObjClass>Rule-[^<]*' "$F" | head -1 | sed 's/<pxObjClass>//'); echo "OK  $N ($T) $(wc -c <"$F" | tr -d ' ') B class=$oc"; [ "$oc" = "$T" ] || echo "   WARN class mismatch"; else echo "ERR $N ($T)"; fi
done
