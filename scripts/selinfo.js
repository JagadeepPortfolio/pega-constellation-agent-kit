(()=>[...document.querySelectorAll("select")].filter(s=>s.offsetParent).map(s=>({id:s.id,name:s.name,v:s.value,n:s.options.length})))()
