// Lifecycle of the shown case as JSON: stages, then each process with its steps and step types.
// Used for the before/after diff around AI Assistant prompts ($PEGA_WORKDIR/blueprints/MyApp2-BPSG-000000-lifecycle-before-ai.json).
(() => {
  const procs = [...document.querySelectorAll('[data-testid$=":process:"]')];
  return JSON.stringify({
    stages: [...document.querySelectorAll('[data-testid$=":stage:"]')].map(s => s.getAttribute('data-testid').replace(':stage:', '')),
    procs: procs.map(p => {
      const lab = [...p.querySelectorAll('button[aria-label$=" process"]')].map(b => b.getAttribute('aria-label')).find(l => !l.startsWith('Actions'));
      return {
        p: p.getAttribute('data-testid').split('_')[0].replace(':process:', '') + ' / ' + (lab ? lab.replace(/ process$/, '') : '(stage process)'),
        steps: [...p.querySelectorAll('[data-testid$=":step:"]')].map(s => {
          const i = s.querySelector('svg[role=img]');
          return s.getAttribute('data-selectable-display') + ' [' + (i ? i.getAttribute('aria-label') : '?') + ']';
        }),
      };
    }),
  });
})()
