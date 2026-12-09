// Field rows of the open App Studio data object: "Label|ID|Type|Options|Layer" joined by ';' (Pega Platform rows skipped).
(() => {
  const rows = [...document.querySelectorAll('tr')].filter(r => r.offsetParent && !r.querySelector('tr'))
    .map(r => [...r.querySelectorAll('td')].map(c => c.innerText.trim().replace(/\s+/g, ' ')))
    .map(c => (c[0] === '' ? c.slice(1) : c))
    .filter(c => c.length >= 5 && c[1] && !/Pega Platform/.test(c[4] || ''));
  return rows.map(c => c.slice(0, 5).join('|')).join(';') || 'norows';
})()
