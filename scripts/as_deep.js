// Deep element at viewport point (window.__xy=[x,y] CSS px), piercing shadow roots and same-origin iframes. Returns a path.
(() => {
  let [x, y] = window.__xy, doc = document, out = [], el;
  for (let hop = 0; hop < 8; hop++) {
    el = doc.elementFromPoint(x, y);
    while (el && el.shadowRoot) { const inner = el.shadowRoot.elementFromPoint(x, y); if (!inner || inner === el) break; out.push('#shadow(' + el.tagName + ')'); el = inner; }
    if (el && el.tagName === 'IFRAME') { const r = el.getBoundingClientRect(); out.push('iframe[' + el.name + ']'); x -= r.left; y -= r.top; doc = el.contentDocument; continue; }
    break;
  }
  return out.join(' > ') + ' > ' + (el ? el.tagName + '.' + el.className + ' "' + (el.innerText || el.textContent || '').trim().slice(0, 40) + '"' : 'null');
})()
