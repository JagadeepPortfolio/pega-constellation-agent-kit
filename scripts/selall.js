(()=>[...document.querySelectorAll("select")].filter(s=>s.offsetParent).map(s=>({name:s.name,id:s.id,v:s.value,opts:[...s.options].map(o=>o.text)})))()
