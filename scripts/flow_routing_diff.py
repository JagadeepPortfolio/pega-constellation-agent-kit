#!/usr/bin/env python3
"""flow_routing_diff.py BEFORE_DIR AFTER_DIR — compare Pega flow XMLs (View XML text): per assignment routing, plus every shape
(class, name, implementation, rule names) and connector (name, from→to, when/likelihood) so an App Studio save that dropped or
changed something shows up. Read-only, prints a report. (2026-11-09, MyApp2 routing check)"""
import sys, glob, os, re, xml.etree.ElementTree as ET
def load(p):
    t=open(p,errors="ignore").read(); i=t.find("<pagedata"); t=t[i:] if i>=0 else t[t.find("<"):]; t=re.sub(r"<\?xml[^>]*\?>","",t); t=t[:t.rfind(">")+1]; t=re.sub(r"&(?!(amp|lt|gt|quot|apos|#\d+);)","&amp;",t); t=re.sub(r"<(?=[\s=\d(@.])","&lt;",t)
    return ET.fromstring(t)
def txt(e,tag):
    x=e.find(tag); return (x.text or '').strip() if x is not None and x.text else ''
def shapes(root):
    out={}
    for r in root.iter('rowdata'):
        cls=txt(r,'pxObjClass')
        if not cls.startswith('Data-MO-') or cls.startswith('Data-MO-Event') or r.find('pyMOId') is None: continue
        mid=txt(r,'pyMOId') or r.get('REPEATINGINDEX')
        rules=sorted({(x.text or '').strip() for x in r.iter('pyRuleName') if x.text and x.text.strip()})
        d=dict(cls=cls,name=txt(r,'pyMOName'),impl=txt(r,'pyImplementation'),route=txt(r,'pyRouteTo'),wb=txt(r,'pyWorkBasket'),
               rules=rules,frm=txt(r,'pyFromMOId'),to=txt(r,'pyToMOId'),when=txt(r,'pyWhenName') or txt(r,'pyCondition'),
               lik=txt(r,'pyLikelihood'),fa=txt(r,'pyFlowActionName'))
        out[mid]=d
    return out
B,A=sys.argv[1],sys.argv[2]
for p in sorted(glob.glob(os.path.join(A,'*.xml'))):
    f=os.path.basename(p); ra=load(p); sa=shapes(ra)
    upd=re.findall(r'<pxUpdateDateTime>([^<]*)',open(p,errors='ignore').read())[:1]
    bp=os.path.join(B,f); sb=shapes(load(bp)) if os.path.exists(bp) else {}
    print(f"== {f[:-4]}  updated {upd[0] if upd else '?'}  shapes {len(sb)}→{len(sa)}")
    for k,d in sa.items():
        if d['cls']=='Data-MO-Activity-Assignment':
            print(f"   ASSIGN {d['name']!r}: route={d['route']} impl={d['impl']} wb={d['wb'] or '-'}")
    for k in sorted(set(sb)|set(sa)):
        b,a=sb.get(k),sa.get(k)
        if b is None: print(f"   + ADDED {k} {a['cls']} {a['name']!r}"); continue
        if a is None: print(f"   - REMOVED {k} {b['cls']} {b['name']!r}"); continue
        ch=[x for x in b if b[x]!=a[x] and not (b['cls']=='Data-MO-Activity-Assignment' and x in('route','impl','wb','rules'))]
        if ch: print(f"   ~ {k} {a['name']!r}: "+'; '.join(f"{x}: {b[x]} → {a[x]}" for x in ch))
