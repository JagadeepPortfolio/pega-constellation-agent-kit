// Double-click the deepest element at viewport point window.__xy (CSS px), descending same-origin iframes and shadow roots.
(() => {
  let [x, y] = window.__xy, doc = document, el, path = [];
  for (let hop = 0; hop < 8; hop++) {
    el = doc.elementFromPoint(x, y);
    while (el && el.shadowRoot) { const inner = el.shadowRoot.elementFromPoint(x, y); if (!inner || inner === el) break; el = inner; }
    if (el && el.tagName === 'IFRAME') { const r = el.getBoundingClientRect(); path.push(el.name); x -= r.left; y -= r.top; doc = el.contentDocument; continue; }
    break;
  }
  if (!el) return 'null';
  const view = el.ownerDocument.defaultView;
  for (const t of ['mousedown', 'mouseup', 'click', 'mousedown', 'mouseup', 'click', 'dblclick'])
    el.dispatchEvent(new view.MouseEvent(t, { bubbles: true, cancelable: true, view, clientX: x, clientY: y, detail: t === 'dblclick' ? 2 : 1 }));
  return path.join('>') + ' > ' + el.tagName + '.' + (el.className && el.className.baseVal !== undefined ? el.className.baseVal : el.className) + ' "' + (el.textContent || '').trim().slice(0, 30) + '"';
})()
