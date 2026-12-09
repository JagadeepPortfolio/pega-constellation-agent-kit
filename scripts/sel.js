(() => { const el=[...document.querySelectorAll('[data-testid*="case-type-selector"], select, [role=combobox]')];
 return el.map(e=>({tag:e.tagName, tid:e.getAttribute('data-testid'), role:e.getAttribute('role'), opts: e.tagName==='SELECT'?[...e.options].map(o=>o.value+'|'+o.text):null, html:e.outerHTML.slice(0,300)})); })()
