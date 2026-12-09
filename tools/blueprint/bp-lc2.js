(() => {
  const cur = document.querySelector('[data-testid*="case-type-selector"] [class*=singleValue]');
  const stages = [...document.querySelectorAll('[data-testid$=":stage:"]')].map(st => {
    const slug = st.getAttribute('data-testid').replace(/:stage:$/, '');
    const steps = [...document.querySelectorAll(`[data-testid^="${slug}_"][data-testid$=":step:"]`)].map(s => {
      const icon = s.querySelector('svg[role=img]');
      return (s.getAttribute('data-selectable-display') || '') + ' [' + (icon ? icon.getAttribute('aria-label') : '?') + ']';
    });
    return slug + ': ' + steps.join(' | ');
  });
  return (cur ? cur.textContent : '?') + '\n' + stages.join('\n');
})()
