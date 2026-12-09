// list-case-types.js — run on /blueprint/<ID>/workflows via `$B eval`.
// Returns [{name, description}] for each generated case type.
// Robust to the pega.com mega-nav: parses the canvas region, keyed off the
// "CASE TYPE" label that follows each case name (verified on BPSG-000000).
(() => {
  const anchor = [...document.querySelectorAll('h1,h2,h3,h4')]
    .find(h => /define your workflows/i.test(h.textContent || ''));
  let region = anchor;
  for (let i = 0; i < 6 && region; i++) region = region.parentElement;
  region = region || document.querySelector('main') || document.body;
  const lines = (region.innerText || '').split('\n').map(s => s.trim());
  const out = [];
  for (let i = 0; i < lines.length; i++) {
    if (lines[i] === 'CASE TYPE') {
      // name is the previous non-empty line; description is the next non-empty line
      let name = '';
      for (let j = i - 1; j >= 0; j--) { if (lines[j]) { name = lines[j]; break; } }
      let desc = '';
      for (let j = i + 1; j < lines.length; j++) { if (lines[j]) { desc = lines[j]; break; } }
      if (name && !out.some(o => o.name === name)) out.push({ name, description: desc.slice(0, 200) });
    }
  }
  return { count: out.length, caseTypes: out };
})()
