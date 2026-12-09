(()=>[...document.querySelectorAll("input[type=checkbox]")].map(i=>({id:i.id,name:i.name,c:i.checked,vis:!!i.offsetParent})))()
