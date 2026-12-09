// Mark (data-pick=sbtn) the visible button with text window.__btn inside the visible dialog whose text includes window.__dlg (shadow DOM aware).
(() => {
  const all = []; const walk = r => { r.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); }; walk(document);
  all.forEach(e => e.getAttribute && e.getAttribute('data-pick') === 'sbtn' && e.removeAttribute('data-pick'));
  const vis = e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  const dlgs = all.filter(e => e.getAttribute && e.getAttribute('role') === 'dialog' && vis(e) && (e.textContent || '').includes(window.__dlg));
  for (const d of dlgs) { const b = [...d.querySelectorAll('button')].find(x => vis(x) && (x.textContent || '').trim() === window.__btn); if (b) { b.setAttribute('data-pick', 'sbtn'); return 'marked'; } }
  return 'none (' + dlgs.length + ' dialogs)';
})()
