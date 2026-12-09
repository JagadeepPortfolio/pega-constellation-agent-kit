#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_flow_xml.sh FLOWID [CLASS] — READ-ONLY flow read-back from the rule XML: every shape (id:type:name) and every connector
# "FROM -> TO [result/flow action]". More reliable than double-clicking canvas shapes (unlabelled connectors, routing).
# Opens the flow from an already-open tab, else via search (row whose class contains CLASS). Proven 2026-11-05 on Create_Flow (Delivery).
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh"
FLOW="$1"; C="${2:-}"; [ -z "$FLOW" ] && { echo "usage: ds_flow_xml.sh FLOWID [CLASS]"; exit 2; }
pega_tab >/dev/null || exit 1; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] || to_devstudio >/dev/null
F=$(ds_open "$FLOW" "$C") || exit 1
devframe; "$B" frame --name "$F" >/dev/null; mjs '((document.body.innerText||"").replace(/\s+/g," ").match(/Flow: .{0,60}?CL: \S+ ID: \S+ RS: \S+/)||["?"])[0]'
DSF_XML_OUT=/private/tmp/dsf-flow.xml bash "$DSF"/ds_xml.sh "$F" >/dev/null || exit 1
python3 -I - /private/tmp/dsf-flow.xml <<'PY'
import re,sys
t=open(sys.argv[1]).read()
def blk(n):
    i=t.find('<'+n); j=t.find('</'+n+'>',i); return t[i:j] if i>=0 else ''
def v(r,n):
    m=re.search('<'+n+'>([^<]*)</'+n+'>',r); return m.group(1) if m else ''
for r in blk('pyShapes').split('<rowdata')[1:]:
    i=v(r,'pyMOId') or v(r,'pyID') or v(r,'pyName'); 
    if i: print('SHAPE', i, v(r,'pyShapeType') or '-', v(r,'pyMOName') or v(r,'pyShapeDisplayName'))
for r in blk('pyConnectors').split('<rowdata')[1:]:
    if v(r,'pyFrom'): print('CONN ', v(r,'pyFrom'),'->',v(r,'pyTo'),'['+v(r,'pyMOName')+']')
PY
rm -f /private/tmp/dsf-flow.xml
