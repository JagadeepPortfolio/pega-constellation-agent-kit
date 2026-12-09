(() => { const names=JSON.parse(window.__rm||'[]'); const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent)||document; const out=[];
 for(const n of names){ const row=[...d.querySelectorAll('tr,[role=row]')].find(r=>r.textContent.trim().replace(/\s+/g,' ')===n);
  if(!row){out.push('norow '+n);continue;} const bs=[...row.querySelectorAll('button')]; const t=bs.find(b=>/delete|remove|trash/i.test((b.getAttribute('aria-label')||'')+b.title))||bs[bs.length-1]; t.click(); out.push('rm '+n+' via '+(t.getAttribute('aria-label')||'')); }
 return out; })()
