(() => { const bs=[...document.querySelectorAll('[role=dialog] button, dialog button, .modal button, [aria-modal=true] button')].filter(b=>b.textContent.trim()==='Save' && b.offsetParent);
 if(!bs.length){ const all=[...document.querySelectorAll('button')].filter(b=>b.textContent.trim()==='Save'&&b.offsetParent); if(all.length!==1) return 'found '+all.length; all[0].click(); return 'clicked(any)'; }
 if(bs[0].disabled) return 'disabled'; bs[0].click(); return 'clicked'; })()
