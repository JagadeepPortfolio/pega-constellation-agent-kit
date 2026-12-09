// Fields list of the open Edit View panel (shadow-aware). window.__cfg = N (1-based) clicks row N's Configure; else lists rows.
(() => {
  const all = []; const walk = r => { r.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); }; walk(document);
  const vis = e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  const h = all.find(e => vis(e) && /^H\d$/.test(e.tagName) && (e.textContent || '').trim() === (window.__sect || 'Fields'));
  if (!h) return 'nofields';
  let c = h.parentElement; let list = null;
  for (let i = 0; i < 4 && c && !list; i++) { list = c.querySelector('ul,[role=list]'); if (!list) c = c.parentElement; }
  if (!list) return 'nolist';
  const rows = [...list.children].filter(vis);
  const names = rows.map(r => { const b = [...r.querySelectorAll('button')].find(x => !/^(Drag|Configure|Remove)$/.test((x.getAttribute('aria-label') || x.textContent || '').trim())); const t = b ? b.textContent : r.textContent; return (t || '').trim().replace(/\s+/g, ' '); });
  if (window.__cfg) { const r = rows[window.__cfg - 1]; if (!r) return 'norow'; const b = [...r.querySelectorAll('button')].find(x => (x.getAttribute('aria-label') || '') === (window.__act || 'Configure') || (x.textContent || '').trim() === (window.__act || 'Configure')); if (!b) return 'nobtn'; b.click(); window.__cfg = 0; return 'clicked ' + names[rows.indexOf(r)]; }
  return JSON.stringify(names);
})()
