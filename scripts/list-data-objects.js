// list-data-objects.js — run on /blueprint/<ID>/data-integrations via `$B eval`.
// Returns local data objects + registered integration systems.
// Verified on BPSG-000000.
(() => {
  // Data objects: prefer the reorder buttons; fall back to the body LOCAL..EXTERNAL slice.
  let objs = [...document.querySelectorAll('button[aria-label^="Drag to reorder "]')]
    .map(b => b.getAttribute('aria-label').replace('Drag to reorder ', '').trim());
  if (!objs.length) {
    const body = (document.querySelector('[data-testid="data-integrations:step:body"]') || document.body).innerText || '';
    const seg = body.split(/\bLOCAL\b/)[1] || '';
    const local = seg.split(/\bEXTERNAL\b/)[0] || '';
    objs = local.split('\n').map(s => s.trim())
      .filter(s => s && s.length < 40 && !/Press Control|Add|Generate|Data Objects represent/i.test(s));
  }
  // Integration systems
  const systems = [...new Set(
    [...document.querySelectorAll('button,li,[data-testid*="system"],[data-testid*="integration"]')]
      .map(e => (e.getAttribute('aria-label') || e.textContent || '').trim())
      .filter(t => /^Actions - Edit /.test(t))
      .map(t => t.replace('Actions - Edit ', ''))
  )];
  return { dataObjects: [...new Set(objs)], integrations: systems };
})()
