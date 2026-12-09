# view_tree.py FILE.json — print a pxViewMetadata tree (type, name, value/label, required/visibility/renderMode)
import json, sys
d = json.load(open(sys.argv[1]))
def walk(n, dep=0):
    c = n.get('config', {})
    keep = {k: v for k, v in c.items() if k in ('value', 'label', 'name', 'template', 'NumCols', 'required', 'visibility', 'renderMode', 'referenceList', 'contextClass', 'disabled')}
    print('  ' * dep + str(n.get('type', '?')), n.get('name', ''), keep)
    for ch in n.get('children', []) + c.get('children', []): walk(ch, dep + 1)
walk(d)
