// Visible text of the page through open shadow roots, skipping SCRIPT/STYLE; window.__from = start marker (optional), window.__len = max chars.
(() => { const out = []; const walk = r => { r.childNodes.forEach(n => { if (n.nodeType == 3) { const t = n.textContent.trim(); if (t) out.push(t); }
  else if (n.nodeType == 1 && !/^(SCRIPT|STYLE|NOSCRIPT|TEMPLATE)$/.test(n.tagName)) { if (n.shadowRoot) walk(n.shadowRoot); walk(n); } }); };
  walk(document.body); const s = out.join(' | '); const i = window.__from ? Math.max(0, s.lastIndexOf(window.__from)) : 0; return s.slice(i, i + (window.__len || 3000)); })()
