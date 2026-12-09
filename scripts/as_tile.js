// Mark the "More" control of the Library tile whose title == window.__tile and layer == window.__layer. Returns its info.
(() => {
  document.querySelectorAll('[data-pick]').forEach(e => e.removeAttribute('data-pick'));
  const leaves = [...document.querySelectorAll('*')].filter(x => x.offsetParent && x.childElementCount === 0 && (x.innerText || '').trim() === window.__tile);
  for (const l of leaves) {
    let t = l; for (let i = 0; i < 8 && t; i++) { t = t.parentElement; if (t && (t.innerText || '').includes(window.__layer) && t.querySelector('button,a[aria-haspopup],[aria-label*=ore],[title*=ore]')) break; }
    if (!t) continue;
    const txt = t.innerText.replace(/\s+/g, ' ');
    if (!txt.startsWith(window.__tile + ' ' + window.__layer)) continue;
    const b = [...t.querySelectorAll('button,a')].find(x => x.offsetParent && /more/i.test((x.getAttribute('aria-label') || '') + (x.title || '') + x.innerText + x.className));
    if (!b) return 'nomore:' + txt.slice(0, 80) + ' :: ' + [...t.querySelectorAll('button,a')].map(x => (x.getAttribute('aria-label') || x.title || x.innerText || x.className)).join('|');
    b.setAttribute('data-pick', 'more'); b.scrollIntoView({ block: 'center' });
    return 'marked: ' + txt.slice(0, 80);
  }
  return 'notile';
})()
