// list-personas.js — run on /blueprint/<ID>/personas via `$B eval`.
// Enumerates persona cards GENERICALLY (never match a known-name list — that is
// exactly how a real/duplicate persona gets missed). Best-effort; the human
// confirms the list at GATE 1.
(() => {
  const noise = /^(Pega|Platform|Explore|Capabilities|Demos|Solutions|Use Cases|Industries|Customers|Learn|Support|Events|Partners|Community|Academy|Sign|Language|Search|Dashboard|Notifications|Personas?|Summary|Application Context|Workflows?|Workflow Details|Data & Integrations|Add|Edit|Actions|Generate|Hello)/i;
  // Strategy A: cards tagged with a persona testid
  let names = [...document.querySelectorAll('[data-testid*="persona"]')]
    .map(c => (c.querySelector('h1,h2,h3,h4,[role="heading"],strong')?.textContent || c.getAttribute('aria-label') || '').trim())
    .filter(Boolean);
  // Strategy B: headings/strong in the main region that read like a role/name
  if (names.length < 2) {
    const main = document.querySelector('main') || document.body;
    names = [...main.querySelectorAll('h2,h3,h4,strong')]
      .map(e => (e.textContent || '').trim())
      .filter(t => t && t.length >= 3 && t.length < 40 && !noise.test(t) && /^[A-Z]/.test(t) && !/\.$/.test(t));
  }
  const uniq = [...new Set(names)];
  return { count: uniq.length, personas: uniq,
    note: 'GENERIC extraction — confirm against the brief at GATE 1; drop any persona that is not an app user.' };
})()
