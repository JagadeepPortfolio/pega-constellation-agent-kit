// Tag the "Add Step" button of stage SLUG (data-testid "<slug>:stage:"): climb from the stage until the container has exactly one Add Step.
(slug, procIndex) => { document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));
  let c=document.querySelector(`[data-testid="${slug}:stage:"]`); if(!c) return 'nostage';
  for(let i=0;i<5&&c;i++){ const b=[...c.querySelectorAll('button')].filter(x=>x.innerText.trim()=='Add Step'||x.getAttribute('aria-label')=='Add Step');
    if(b.length>=1 && !c.querySelector('[data-testid$=":stage:"]:not([data-testid="'+slug+':stage:"])')){ const t=b[Math.min(procIndex||0,b.length-1)]; t.setAttribute('data-pick','addstep'); return 'ok '+b.length; }
    c=c.parentElement; } return 'none'; }
