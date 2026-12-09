(() => { const h=[...document.querySelectorAll('h2,h3')].find(x=>/^Add Step$|^Edit Step$/.test(x.textContent.trim()));
 if(!h) return 'no dialog'; let d=h; for(let i=0;i<8 && d && !d.querySelector('button');i++) d=d.parentElement;
 while(d && ![...d.querySelectorAll('button')].some(b=>b.textContent.trim()==='Save')) d=d.parentElement;
 const b=[...d.querySelectorAll('button')].find(b=>b.textContent.trim()==='Save'); if(!b) return 'no save'; if(b.disabled) return 'disabled'; b.click(); return 'clicked'; })()
