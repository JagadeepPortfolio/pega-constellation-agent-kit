"""Dump a .docx in body order (paragraphs with style, table rows as ' || '-joined cells, [IMG] markers) for diffing.
    tools/.venv-doc/bin/python tools/soldoc/docx_dump.py IN.docx > OUT.txt"""
import sys
from docx import Document
from docx.oxml.ns import qn
d = Document(sys.argv[1])
for el in d.element.body.iterchildren():
    if el.tag == qn('w:p'):
        t = ''.join(x.text or '' for x in el.iter(qn('w:t'))).strip()
        st = el.find(qn('w:pPr')); s = ''
        if st is not None and st.find(qn('w:pStyle')) is not None: s = st.find(qn('w:pStyle')).get(qn('w:val'))
        imgs = len(list(el.iter(qn('a:blip'))))
        if imgs: print(f'[IMG x{imgs}]')
        if t: print((f'<{s}> ' if s and s != 'Normal' else '') + t)
    elif el.tag == qn('w:tbl'):
        print('[TABLE]')
        for tr in el.iter(qn('w:tr')):
            cells = [' '.join(''.join(x.text or '' for x in tc.iter(qn('w:t'))).split()) for tc in tr.iter(qn('w:tc'))]
            print('  | ' + ' || '.join(cells))
        print('[/TABLE]')
