// Mark the checkbox for the field labelled window.__pf in the open "Add primary fields" popover (data-pick=pfcb).
(() => {
  document.querySelectorAll('[data-pick=pfcb]').forEach(e => e.removeAttribute('data-pick'));
  const lab = [...document.querySelectorAll('label,span,div')].find(x => x.offsetParent && x.childElementCount <= 1 && (x.innerText || '').trim() === window.__pf && x.closest('li,[role=listitem],[role=option],div'));
  if (!lab) return 'nolabel:' + window.__pf;
  let row = lab; let cb = null;
  for (let i = 0; i < 4 && row && !cb; i++) { row = row.parentElement; cb = row && row.querySelector('input[type=checkbox]'); }
  if (!cb) return 'nocheckbox';
  cb.scrollIntoView({ block: 'center' });
  const tgt = cb.offsetParent ? cb : (row.querySelector('label') || lab);
  tgt.setAttribute('data-pick', 'pfcb'); return 'marked ' + tgt.tagName + ' checked=' + cb.checked;
})()
