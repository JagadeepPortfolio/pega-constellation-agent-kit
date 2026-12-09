// Mark the top-right menu control of the Library card whose text starts with window.__tile + ' ' + window.__layer.
(() => {
  document.querySelectorAll('[data-pick]').forEach(e => e.removeAttribute('data-pick'));
  const want = window.__tile + ' ' + window.__layer;
  const cards = [...document.querySelectorAll('div,li,article,section')].filter(c => c.offsetParent && (c.innerText || '').replace(/\s+/g, ' ').trim().startsWith(want) && c.querySelectorAll('button,a,[role=button],[aria-haspopup]').length >= 2);
  cards.sort((a, b) => a.innerText.length - b.innerText.length);
  for (const c of cards) {
    const ctl = [...c.querySelectorAll('button,a,[role=button],[aria-haspopup],i,span')].filter(x => x.offsetParent && !(x.innerText || '').trim() && x.getBoundingClientRect().width > 0);
    if (!ctl.length) continue;
    const cr = c.getBoundingClientRect();
    ctl.sort((a, b) => (a.getBoundingClientRect().top - b.getBoundingClientRect().top) || (b.getBoundingClientRect().left - a.getBoundingClientRect().left));
    const k = ctl.find(x => x.getBoundingClientRect().left > cr.left + cr.width * 0.7);
    if (!k) continue;
    const t = k.closest('button,a,[role=button]') || k;
    t.setAttribute('data-pick', 'kebab'); t.scrollIntoView({ block: 'center' });
    return 'marked ' + t.tagName + ' ' + (t.getAttribute('aria-label') || t.title || t.className);
  }
  return 'nokebab';
})()
