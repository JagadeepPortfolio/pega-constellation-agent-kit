// Mark (data-pick=1) and scroll into view the visible li[role=treeitem] whose text equals window.__pick; real-click it afterwards from the shell.
(() => {
  document.querySelectorAll('[data-pick]').forEach(e => e.removeAttribute('data-pick'));
  const li = [...document.querySelectorAll('li[role=treeitem]')].find(x => x.offsetParent && x.innerText.trim() === window.__pick);
  if (!li) return 'nooption:' + window.__pick;
  li.setAttribute('data-pick', '1'); li.scrollIntoView({ block: 'center' }); return 'marked';
})()
