// In open shadow roots (Constellation dialogs), find the visible leaf whose text == window.__txt and mark the nearest
// control of kind window.__kind ('checkbox' | 'button') with data-pick=window.__tag. Returns info.
(() => {
  const all = [];
  const walk = root => { root.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); };
  walk(document);
  all.forEach(e => e.getAttribute && e.getAttribute('data-pick') === window.__tag && e.removeAttribute('data-pick'));
  const vis = e => { const r = e.getBoundingClientRect(); return r.width > 0 && r.height > 0; };
  const leaves = all.filter(e => e.childElementCount === 0 && vis(e) && (e.textContent || '').trim() === window.__txt);
  for (const l of leaves) {
    let row = l, t = null;
    for (let i = 0; i < 6 && row && !t; i++) {
      row = row.parentElement || (row.getRootNode && row.getRootNode().host);
      if (!row || !row.querySelector) break;
      t = window.__kind === 'checkbox' ? row.querySelector('input[type=checkbox]') : (row.closest ? row.closest('button') : null) || row.querySelector('button');
    }
    if (window.__kind === 'button' && !t) t = l.closest && l.closest('button');
    if (!t) continue;
    t.setAttribute('data-pick', window.__tag); t.scrollIntoView({ block: 'center' });
    return 'marked ' + t.tagName + (t.type === 'checkbox' ? ' checked=' + t.checked : '') + ' disabled=' + !!t.disabled;
  }
  return 'none:' + window.__txt + ' (leaves ' + leaves.length + ')';
})()
