// Select an option in the visible App Studio anypicker popup by exact text. Usage: set window.__pick = "Text (paragraph)" then eval.
(() => {
  const want = window.__pick;
  const li = [...document.querySelectorAll('li[role=treeitem]')].find(x => x.offsetParent && x.innerText.trim() === want);
  if (!li) return 'nooption:' + want;
  const tgt = li.querySelector('span,div') || li;
  for (const t of ['pointerdown', 'mousedown', 'pointerup', 'mouseup', 'click']) tgt.dispatchEvent(new MouseEvent(t, { bubbles: true, cancelable: true, view: window }));
  return 'picked';
})()
