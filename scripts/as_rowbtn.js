// Click (JS) the button labelled window.__btn in the row whose text starts with window.__row (shadow-DOM aware).
(() => {
  const all = []; const walk = r => { r.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); }; walk(document);
  const vis = e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  const anchor = all.find(e => vis(e) && (e.getAttribute && (e.getAttribute('aria-label') || '') === window.__row || (e.childElementCount === 0 && (e.textContent || '').trim() === window.__row)));
  if (!anchor) return 'norow';
  let r = anchor;
  for (let i = 0; i < 8 && r; i++) {
    r = r.parentElement || (r.getRootNode && r.getRootNode().host);
    if (!r || !r.querySelectorAll) break;
    const b = [...r.querySelectorAll('button')].find(x => vis(x) && ((x.getAttribute('aria-label') || '') === window.__btn || (x.textContent || '').trim() === window.__btn));
    if (b) { b.click(); return 'clicked'; }
  }
  return 'nobutton';
})()
