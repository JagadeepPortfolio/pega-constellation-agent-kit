# flow_xml_parse.py FLOW.xml [...] — READ-ONLY parser for a Dev Studio "View XML" dump of a Rule-Obj-Flow (2026-11-09).
# Prints shapes (id, type, name), each shape's implementation + call params, decision/wait details found in the shape block,
# and connectors (from -> to [label] condition/likelihood). Usage: python3 -I "$PEGA_KIT_TOOLS"/flow_xml_parse.py <evidence>/.../X.xml
import re, sys, html
def v(r, n):
    m = re.search('<' + n + '>([^<]*)</' + n + '>', r); return html.unescape(m.group(1)) if m else ''
def top_rows(b):
    # split a PageList block into its top-level <rowdata> entries (nested rowdata kept inside)
    out, depth, start = [], 0, None
    for m in re.finditer(r'<rowdata\b[^>]*>|</rowdata>', b):
        if m.group(0).startswith('<rowdata'):
            if depth == 0: start = m.start()
            depth += 1
        else:
            depth -= 1
            if depth == 0 and start is not None: out.append(b[start:m.end()])
    return out
def blk(t, n):
    i = t.find('<' + n); j = t.find('</' + n + '>', i); return t[i:j] if i >= 0 else ''
for f in sys.argv[1:]:
    t = open(f).read()
    print('#', f.split('/')[-1], '| ID', v(t, 'pyFlowName') or v(t, 'pyRuleName'), '| RS', v(t, 'pyRuleSetVersion'), '| label', v(t, 'pyLabel'), '| updated', v(t, 'pxUpdateDateTime'), v(t, 'pxUpdateOperator'))
    for r in top_rows(blk(t, 'pyShapes')):
        i = v(r, 'pyMOId') or v(r, 'pyID')
        if not i: continue
        cls = v(r, 'pxObjClass'); name = v(r, 'pyMOName') or v(r, 'pyShapeDisplayName')
        impl = re.findall(r'<pyImplementation>([^<]*)', r)
        cps = re.findall(r'<pyCallParams[^>]*>(.*?)</pyCallParams>', r, re.S)
        params = [(k, html.unescape(x)) for c in cps for k, x in re.findall(r'<([A-Za-z]+)>([^<]*)</\1>', c) if k not in ('pxObjClass',) and x]
        extra = {k: v(r, k) for k in ('pyDecisionType', 'pyExpression', 'pyWhenName', 'pyWaitType', 'pyTimerType', 'pyFutureDateTime', 'pyWaitDateTime', 'pyStageID', 'pyStageName', 'pyFlowActionName', 'pyFlowName') if v(r, k)}
        print('SHAPE', i, cls.replace('Data-MO-', ''), '|', name, '| impl', impl[:2], '| params', params, '|', extra if extra else '')
    for r in top_rows(blk(t, 'pyConnectors')):
        if v(r, 'pyFrom'):
            extra = {k: v(r, k) for k in ('pyConditionType', 'pyWhen', 'pyExpression', 'pyResult', 'pyFlowActionName', 'pyLikelihood', 'pyConnectorType') if v(r, k)}
            print('CONN ', v(r, 'pyFrom'), '->', v(r, 'pyTo'), '[' + v(r, 'pyMOName') + ']', extra)
    print()
