set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# deep.sh TAB "click|list|exists" "TEXT" [nth]  — find elements by exact visible text through open shadow roots
# (App Studio '25 editors live inside <pega-constellation> shadow DOM, so normal selectors/refs miss them).
export BROWSE_STATE_FILE=$PEGA_STUDIO_BROWSE_STATE BROWSE_NO_AUTOSTART=1
B=$GSTACK_BROWSE
"$B" tab "$1" >/dev/null; "$B" frame main >/dev/null
T=$(printf %s "$3" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))')
"$B" js "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);
const vis=e=>{const b=e.getBoundingClientRect();return b.width>0&&b.height>0};
const hits=all.filter(e=>vis(e)&&(e.innerText||e.textContent||'').trim()===$T&&![...e.children].some(c=>(c.innerText||c.textContent||'').trim()===$T));
if('$2'==='list')return hits.length+': '+hits.slice(0,8).map(e=>e.tagName+(e.getAttribute('role')?'['+e.getAttribute('role')+']':'')).join(' | ');
if('$2'==='exists')return hits.length>0?'yes':'no';
const e=hits[${4:-0}];if(!e)return 'notfound';const t=e.closest('a,button,[role=button],[role=tab],[role=menuitem],[role=link],[role=option]')||e;t.scrollIntoView({block:'center'});t.click();return 'clicked '+t.tagName})()" | tail -1
