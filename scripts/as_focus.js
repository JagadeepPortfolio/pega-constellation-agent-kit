// as_focus.js — focus the visible INPUT/TEXTAREA (through shadow roots) and verify it really has focus before typing.
// Set first: window.__tag ("INPUT"|"TEXTAREA"), window.__y0 / window.__y1 (CSS px band of the element's top),
// optional window.__ph (placeholder prefix). Returns "focused", "notfocused" or "nf".
// Why: a timed-out $B click followed by $B type sends the text to whatever had focus (memory: pega-type-after-failed-click).
(() => {
  let f = null;
  const walk = r => {
    r.querySelectorAll("input,textarea").forEach(e => {
      const b = e.getBoundingClientRect();
      if (b.height > 0 && e.tagName === (window.__tag || "INPUT") && b.y > (window.__y0 ?? -1) && b.y < (window.__y1 ?? 1e6)
          && (!window.__ph || (e.placeholder || "").startsWith(window.__ph))) f = f || e;
    });
    r.querySelectorAll("*").forEach(e => e.shadowRoot && walk(e.shadowRoot));
  };
  walk(document);
  if (!f) return "nf";
  f.focus();
  let a = document.activeElement;
  while (a && a.shadowRoot && a.shadowRoot.activeElement) a = a.shadowRoot.activeElement;
  return a === f ? "focused" : "notfocused";
})()
