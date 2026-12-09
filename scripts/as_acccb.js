// In the open "Configure access to '<X>'" dialog: report checkbox states; if window.__set = {label:true|false,...}, click those whose state differs. Shadow-DOM aware.
(() => { const all = []; const walk = r => { r.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); }; walk(document);
  const vis = e => { const b = e.getBoundingClientRect(); return b.width > 0 && b.height > 0; };
  const cbs = all.filter(e => e.tagName == 'INPUT' && e.type == 'checkbox' && (vis(e) || (e.labels && e.labels[0] && vis(e.labels[0]))));
  const lab = c => ((c.labels && c.labels[0] && c.labels[0].innerText) || c.getAttribute('aria-label') || (c.closest('label') || {}).innerText || '').trim();
  const set = window.__set || {}; const acts = [];
  cbs.forEach(c => { const l = lab(c); if (l in set && c.checked !== set[l]) { (c.labels && c.labels[0] || c).click(); acts.push('clicked ' + l); } });
  return cbs.map(c => lab(c) + '=' + c.checked).join(', ') + (acts.length ? ' ;; ' + acts.join(', ') : ''); })()
