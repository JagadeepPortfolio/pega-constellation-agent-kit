// In the right-hand Fields panel, click button window.__btn ("Add"|"Remove"|"Configure") on the row whose label starts with window.__row.
(() => {
  const all = []; const walk = r => { r.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); }; walk(document);
  const vis = e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  const panelX = window.innerWidth * 0.55;
  const leaf = all.find(e => vis(e) && e.childElementCount === 0 && e.getBoundingClientRect().left > panelX && (e.textContent || '').trim().startsWith(window.__row));
  if (!leaf) return 'norow';
  let r = leaf; const top = leaf.getBoundingClientRect().top;
  for (let i = 0; i < 8 && r; i++) {
    r = r.parentElement || (r.getRootNode && r.getRootNode().host); if (!r || !r.querySelectorAll) break;
    const b = [...r.querySelectorAll('button')].find(x => vis(x) && Math.abs(x.getBoundingClientRect().top - top) < 25 && ((x.getAttribute('aria-label') || '') === window.__btn || (x.getAttribute('aria-label') || '').startsWith(window.__btn + ' ') || (x.textContent || '').trim() === window.__btn));
    if (b) { b.click(); return 'clicked ' + window.__btn + ' on ' + window.__row; }
  }
  return 'nobtn';
})()
