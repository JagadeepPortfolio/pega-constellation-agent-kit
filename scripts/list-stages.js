// list-stages.js — run on /blueprint/<ID>/workflow-details via `$B eval`, AFTER
// selecting the case in the case-type selector. Returns the currently-shown case's
// stages and steps. Verified on BPSG-000000 (this extractor was the reliable one).
(() => {
  const sel = document.querySelector('[data-testid*="case-type-selector"]');
  const caseName = sel ? (sel.textContent || '').trim().replace(/^Please select a case type\s*/i, '').slice(0, 60) : 'unknown';
  const all = [...document.querySelectorAll('[data-testid]')].map(e => e.getAttribute('data-testid'));
  const stages = [...new Set(all.filter(t => /:stage:$/.test(t)).map(t => t.replace(/:stage:$/, '')))];
  const steps = all.filter(t => /_[a-z0-9-]+:step:$/.test(t)).map(t => t.replace(/:step:$/, ''));
  const grouped = {};
  for (const s of stages) grouped[s] = [];
  for (const st of steps) {
    const stage = st.split('_')[0];
    (grouped[stage] = grouped[stage] || []).push(st.substring(stage.length + 1));
  }
  return { caseName, orderedStages: stages, grouped };
})()
