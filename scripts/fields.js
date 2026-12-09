(() => { const d=[...document.querySelectorAll('[role=dialog]')].find(x=>x.offsetParent)||document; 
 const rows=[...d.querySelectorAll('tr, [role=row]')].map(r=>r.textContent.trim().replace(/\s+/g,' ')).filter(t=>t && !/^Field Name/.test(t));
 return rows; })()
