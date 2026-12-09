// Mark (data-pick=popadd) the Add button of the open multi-select popover (the container holding the "Filter by name..." input).
(() => {
  const all = []; const walk = r => { r.querySelectorAll('*').forEach(e => { all.push(e); if (e.shadowRoot) walk(e.shadowRoot); }); }; walk(document);
  all.forEach(e => e.getAttribute && e.getAttribute('data-pick') === 'popadd' && e.removeAttribute('data-pick'));
  const inp = all.find(e => e.tagName === 'INPUT' && /Filter by name/.test(e.placeholder || '') && e.getBoundingClientRect().width > 0);
  if (!inp) return 'nopopover';
  let c = inp; for (let i = 0; i < 10 && c; i++) { c = c.parentElement || (c.getRootNode() && c.getRootNode().host); if (c && c.querySelectorAll) { const b = [...c.querySelectorAll('button')].find(x => /^Add\s*\d+$/.test((x.textContent || '').trim()) && x.getBoundingClientRect().width > 0); if (b) { b.setAttribute('data-pick', 'popadd'); return 'marked disabled=' + b.disabled; } } }
  return 'noadd';
})()
