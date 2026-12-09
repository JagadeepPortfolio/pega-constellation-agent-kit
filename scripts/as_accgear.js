// App Studio persona Access grid: click the gear (last button) on the row whose first cell text === window.__row. Shadow-DOM aware.
(() => { const all = []; const walk = r => { r.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); }; walk(document);
  const vis = e => { const b = e.getBoundingClientRect(); return b.width > 0 && b.height > 0; };
  const rows = all.filter(e => vis(e) && (e.tagName == 'TR' || e.getAttribute('role') == 'row'));
  const row = rows.find(r => { const c = r.querySelector('td,[role=gridcell],[role=cell]'); return c && c.innerText.trim() === window.__row; });
  if (!row) { if (rows.length) rows[rows.length - 1].scrollIntoView({ block: 'end' }); return 'norow (' + rows.length + ' rows)'; }
  const btns = [...row.querySelectorAll('button,a,[role=button]')].filter(vis); if (!btns.length) return 'nobtn';
  const b = btns[btns.length - 1]; b.scrollIntoView({ block: 'center' }); b.click(); return 'ok ' + b.tagName + ' ' + (b.getAttribute('aria-label') || b.title || ''); })()
