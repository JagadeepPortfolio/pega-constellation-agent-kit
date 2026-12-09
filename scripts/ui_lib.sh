set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ui_lib.sh — drive the Constellation UI like a tester (real Playwright clicks/fills) in the ISOLATED persona daemon,
# with screenshot evidence. No DX API calls to progress cases (tester-run rule, see skills/pega-ui-persona-test).
# Source:  . ${PEGA_KIT_TOOLS:?source config/pega.env}/ui_lib.sh
# Scope = top visible [role=dialog] if any, else <main>. Controls are found by visible label / aria-label, tagged with
# data-ui, then filled/clicked by Playwright through that selector (real input events).
cd "${PEGA_WORKDIR:?source config/pega.env}" || return 1
export BROWSE_STATE_FILE=$PEGA_PERSONA_BROWSE_STATE
B=$GSTACK_BROWSE
EV=${UI_EV:-${PEGA_EVIDENCE_DIR:?source config/pega.env}/test-evidence}
H=${UI_HOST:-https://${PEGA_HOST:?set PEGA_HOST (config/pega.env)}}

uj(){ "$B" js "$1" 2>&1 | tail -1; }
# JS prelude: scope() and find(label,n) → element
_UIP='const scope=()=>{const d=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent&&x.innerText.trim());return d.length?d[d.length-1]:(document.querySelector("main")||document.body)};
const norm=s=>(s||"").replace(/\*/g,"").replace(/\s+/g," ").trim().toLowerCase();
const ctl="input:not([type=hidden]),select,textarea,[role=combobox],button[aria-haspopup]";
const find=(lab,n)=>{const L=norm(lab),S=scope(),out=[];
 S.querySelectorAll("label,legend").forEach(l=>{if(norm(l.innerText)!==L)return;let c=l.htmlFor&&document.getElementById(l.htmlFor);
  if(!c){const p=l.closest("fieldset")||l.parentElement;c=p&&p.querySelector(ctl)}if(c&&c.offsetParent!==null&&!out.includes(c))out.push(c)});
 S.querySelectorAll(ctl).forEach(c=>{if(c.offsetParent!==null&&norm(c.getAttribute("aria-label"))===L&&!out.includes(c))out.push(c)});
 out.sort((a,b)=>a.compareDocumentPosition(b)&Node.DOCUMENT_POSITION_FOLLOWING?-1:1);
 return n==="last"?out[out.length-1]:out[(n||1)-1]};'

# ui_tag LABEL [N|last] → prints tag name of the control (or none); control gets data-ui="t"
ui_tag(){ uj "(()=>{${_UIP}document.querySelectorAll('[data-ui]').forEach(e=>e.removeAttribute('data-ui'));const c=find($(printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))'),'${2:-1}');if(!c)return 'none';c.setAttribute('data-ui','t');c.scrollIntoView({block:'center'});return c.tagName+':'+(c.type||c.getAttribute('role')||'')})()"; }
_q(){ printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))'; }

ui_fill(){ local t; t=$(ui_tag "$1" "$3"); [ "$t" = none ] && { echo "ERR fill: no field '$1'"; return 1; }
  "$B" fill '[data-ui="t"]' "$2" >/dev/null 2>&1 || { echo "ERR fill '$1'"; return 1; }
  uj "document.querySelector('[data-ui=\"t\"]').blur()" >/dev/null; sleep 1; echo "fill $1=$2"; }

ui_select(){ local t; t=$(ui_tag "$1" "$3"); [ "$t" = none ] && { echo "ERR select: no field '$1'"; return 1; }
  case "$t" in SELECT*) "$B" select '[data-ui="t"]' "$2" >/dev/null 2>&1 || { echo "ERR select '$1'='$2'"; return 1; }
       uj "document.querySelector('[data-ui=\"t\"]').blur()" >/dev/null;;
    *) ui_combo "$1" "$2" "$3"; return;; esac; sleep 2; echo "select $1=$2"; }

# autocomplete / anypicker: click, type, pick the option containing TEXT
ui_combo(){ local t; t=$(ui_tag "$1" "$3"); [ "$t" = none ] && { echo "ERR combo: no field '$1'"; return 1; }
  "$B" click '[data-ui="t"]' >/dev/null 2>&1; sleep 1
  case "$t" in INPUT*) "$B" fill '[data-ui="t"]' "$2" >/dev/null 2>&1;; esac; sleep 3
  local r; r=$(uj "(()=>{const o=[...document.querySelectorAll('[role=option],[role=menuitem],[role=treeitem]')].filter(x=>x.offsetParent&&x.innerText.trim().toLowerCase().includes($(_q "$2").toLowerCase()));if(!o.length)return 'none';o[0].setAttribute('data-ui','o');return o[0].innerText.trim()})()")
  [ "$r" = none ] && { echo "ERR combo '$1': no option '$2'"; return 1; }
  "$B" click '[data-ui="o"]' >/dev/null 2>&1; sleep 2; echo "combo $1=$r"; }

ui_check(){ local t id before after; t=$(ui_tag "$1" "$2"); [ "$t" = none ] && { echo "ERR check: no '$1'"; return 1; }
  id=$(uj "document.querySelector('[data-ui=\"t\"]').id"); before=$(uj "document.querySelector('[data-ui=\"t\"]').checked")
  "$B" click "label[for=\"$id\"]" >/dev/null 2>&1; sleep 1; after=$(uj "document.getElementById('$id').checked")
  [ "$after" = "$before" ] && { echo "ERR check '$1' did not toggle"; return 1; }; echo "check $1=$after"; }

# radio: group label + option label (walks up from each radio to the closest ancestor whose text starts with the group label)
ui_radio(){ local r; r=$(uj "(()=>{${_UIP}const S=scope(),G=norm($(_q "$1")),O=norm($(_q "$2"));
  const rs=[...S.querySelectorAll('input[type=radio]')].filter(x=>{let p=x.parentElement;for(let k=0;k<7&&p;k++,p=p.parentElement){if(norm(p.innerText).startsWith(G))return true;if(p.querySelectorAll('input[type=radio]').length>4)return false}return false});
  if(!rs.length)return 'nogroup';const i=rs.find(x=>norm(x.labels?.[0]?.innerText||x.value)===O);if(!i)return 'noopt';
  document.querySelectorAll('[data-ui]').forEach(e=>e.removeAttribute('data-ui'));(i.labels?.[0]||i).setAttribute('data-ui','t');return 'ok'})()")
  [ "$r" = ok ] || { echo "ERR radio '$1'='$2': $r"; return 1; }; "$B" click '[data-ui="t"]' >/dev/null 2>&1; sleep 1; echo "radio $1=$2"; }

# button / link by exact visible text inside scope (N-th match)
ui_btn(){ local r; r=$(uj "(()=>{${_UIP}document.querySelectorAll('[data-ui]').forEach(e=>e.removeAttribute('data-ui'));const T=norm($(_q "$1"));
  const b=[...scope().querySelectorAll('button,a,[role=button],[role=tab],[role=menuitem]')].filter(x=>x.offsetParent&&(norm(x.innerText)===T||norm(x.getAttribute('aria-label'))===T));
  const e=b[${2:-1}-1];if(!e)return 'none';e.setAttribute('data-ui','t');e.scrollIntoView({block:'center'});return 'ok'})()")
  [ "$r" = ok ] || { echo "ERR btn: no '$1'"; return 1; }; "$B" click '[data-ui="t"]' >/dev/null 2>&1; echo "btn $1"; }
# same but searches the whole document (menus, header, nav)
ui_gbtn(){ local r; r=$(uj "(()=>{document.querySelectorAll('[data-ui]').forEach(e=>e.removeAttribute('data-ui'));const T=$(_q "$1").toLowerCase();
  const b=[...document.querySelectorAll('button,a,[role=button],[role=tab],[role=menuitem],li')].filter(x=>x.offsetParent&&((x.innerText||'').trim().toLowerCase()===T||(x.getAttribute('aria-label')||'').trim().toLowerCase()===T));
  const e=b[${2:-1}-1];if(!e)return 'none';e.setAttribute('data-ui','t');return 'ok'})()")
  [ "$r" = ok ] || { echo "ERR gbtn: no '$1'"; return 1; }; "$B" click '[data-ui="t"]' >/dev/null 2>&1; echo "gbtn $1"; }

# ui_until 'JS boolean expr' [max s] – poll every second
ui_until(){ local i; for i in $(seq 1 "${2:-30}"); do [ "$(uj "(()=>{try{return !!($1)}catch(e){return false}})()")" = true ] && return 0; sleep 1; done; return 1; }
# wait until no busy indicator (max N s, default 30)
ui_idle(){ local i; sleep 1; for i in $(seq 1 "${1:-30}"); do
  [ "$(uj '(()=>{const b=[...document.querySelectorAll("[role=progressbar],[aria-busy=true],.progress-spinner")].filter(x=>x.offsetParent);return b.length})()')" = 0 ] && return 0; sleep 1; done; }

ui_scope_text(){ uj "(()=>{${_UIP}return scope().innerText.replace(/\s+/g,' ').slice(0,${1:-1500})})()"; }
ui_title(){ uj "(()=>{const h=document.querySelector('[role=dialog] h2')||document.querySelector('main h1, main h2');return (h&&h.innerText.trim())||document.title})()"; }
# validation / error messages currently shown
ui_msgs(){ uj "(()=>{const t=new Set();document.querySelectorAll('[role=alert],[aria-live] .error,[class*=error-text],[class*=ErrorText],[data-status=error],[id$=-info]').forEach(e=>{if(e.offsetParent&&e.innerText.trim())t.add(e.innerText.replace(/\s+/g,' ').trim())});document.querySelectorAll('[aria-invalid=true]').forEach(c=>{const d=c.getAttribute('aria-describedby');d&&d.split(' ').forEach(i=>{const x=document.getElementById(i);x&&x.innerText.trim()&&t.add(x.innerText.trim())})});return [...t].join(' | ')||'(none)'})()"; }

# ui_shot SCEN CAPTION [selector] → img/SCEN/NN.png + caption row in runs/SCEN.shots.tsv (viewport by default)
ui_shot(){ local d="$EV/img/$1"; mkdir -p "$d" "$EV/runs"; local n; n=$(printf %02d $(( $(ls "$d" 2>/dev/null | sed -n 's/^0*\([0-9]*\)\.png$/\1/p' | sort -n | tail -1) + 1 )))
  if [ -n "$3" ]; then "$B" screenshot "$3" "$d/$n.png" >/dev/null 2>&1; else "$B" screenshot --viewport "$d/$n.png" >/dev/null 2>&1; fi
  printf '%s\t%s\n' "$n.png" "$2" >> "$EV/runs/$1.shots.tsv"; echo "shot $1/$n: $2"; }

# ui_result SCEN RESULT "CASES" ["NOTE"] → runs/SCEN.json (RESULT: Passed | Partly run | Failed | Not run); read by tools/testdoc/build_evidence.py
ui_result(){ mkdir -p "$EV/runs"; python3 -I -c 'import json,sys;json.dump(dict(result=sys.argv[2],cases=sys.argv[3],note=sys.argv[4]),open(sys.argv[1],"w"),indent=1)' \
  "$EV/runs/$1.json" "$2" "$3" "${4:-}" && echo "result $1: $2"; }
# ui_login OP — log off + log in OP (persona_check.sh does the work); prints portal line
ui_login(){ local want="$1" cur
  if [ -z "$(uj 'document.querySelector("input[name=UserIdentifier]")?"login":""')" ]; then
    uj '(()=>{const a=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&/^Account - /.test(x.getAttribute("aria-label")||""));if(!a)return "noavatar";a.click();return "ok"})()' >/dev/null; sleep 2
    uj '(()=>{const m=[...document.querySelectorAll("[role=menuitem]")].find(x=>x.offsetParent&&x.innerText.trim()=="Log off");if(!m)return "nolog";m.click();return "ok"})()' >/dev/null
    ui_until 'document.querySelector("input[name=UserIdentifier]")||/logged off|Log in|Sign in/i.test(document.body.innerText)' 20
  fi
  # Dev / App Studio session (no portal avatar): operator menu › Log off
  "$B" frame main >/dev/null 2>&1
  if [ -n "$(uj '/Dev Studio|App Studio/.test(document.title)?"studio":""')" ]; then
    uj '(()=>{const a=[...document.querySelectorAll("button,a")].find(x=>x.offsetParent&&/@/.test(x.title||x.getAttribute("aria-label")||""));document.querySelectorAll("[data-ui]").forEach(e=>e.removeAttribute("data-ui"));if(!a)return 0;a.setAttribute("data-ui","op");return 1})()' >/dev/null
    "$B" click '[data-ui=op]' >/dev/null 2>&1; sleep 3; "$B" click 'text=Log off' >/dev/null 2>&1
    ui_until 'document.querySelector("input[name=UserIdentifier]")||/logged off/i.test(document.body.innerText)' $(( 20*${UI_WAIT:-1} ))
  fi
  # always (re)open the neutral login URL <host>/prweb/app/ – a login page left on an app alias URL (e.g. MyApp2) signs the next operator into that app
  "$B" goto "$H/prweb/app/" >/dev/null 2>&1; ui_until 'document.querySelector("input[name=UserIdentifier]")' $(( 20*${UI_WAIT:-1} ))
  [ -n "$(uj 'document.querySelector("input[name=UserIdentifier]")?"login":""')" ] || { echo "ERR not on the login page – STOP"; return 1; }
  "$B" fill 'input[name=UserIdentifier]' "$want" >/dev/null; "$B" fill 'input[name=Password]' "${PEGA_PERSONA_PW:?export PEGA_PERSONA_PW (persona test password) - never stored in files}" >/dev/null
  uj '(()=>{const b=[...document.querySelectorAll("button,input[type=submit]")].find(x=>x.offsetParent&&/log ?in/i.test(x.innerText||x.value||""));b&&b.click();return 1})()' >/dev/null
  ui_until '[...document.querySelectorAll("button")].some(x=>x.offsetParent&&(x.innerText.trim()=="Accept"||/^Account - /.test(x.getAttribute("aria-label")||"")))' $(( 40*${UI_WAIT:-1} ))
  uj '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Accept");b&&b.click();return 1})()' >/dev/null
  ui_until 'window.PCore&&PCore.getEnvironmentInfo().getOperatorIdentifier()' $(( 30*${UI_WAIT:-1} )); sleep 2; "$B" viewport 1440x900 >/dev/null
  cur=$(uj '(()=>{try{return PCore.getEnvironmentInfo().getOperatorIdentifier()}catch(x){return "?"}})()')
  [ "$cur" = "$want" ] || { echo "ERR signed in as '$cur', wanted '$want' – STOP"; return 1; }
  echo "login $want: $(uj '(()=>{try{return PCore.getEnvironmentInfo().getPortalName()}catch(x){return "?"}})()')"; }
# Create › CASE TYPE (real click on the menu item); the create form opens in a dialog
ui_create(){ local k i; for k in 1 2 3; do
    [ "$(uj "[...document.querySelectorAll('[role=menuitem]')].some(x=>x.offsetParent&&x.innerText.trim()==$(_q "$1"))?1:0")" = 1 ] || { ui_gbtn Create >/dev/null; sleep 2; }
    "$B" click "[role=menuitem]:has-text(\"$1\")" >/dev/null 2>&1
    for i in $(seq 1 15); do sleep 1; [ "$(uj "[...document.querySelectorAll('[role=dialog] h2')].some(h=>/^Create /.test(h.innerText))?1:0")" = 1 ] && { sleep 3; ui_idle; ui_title; return 0; }; done
  done; echo "ERR create dialog did not open"; return 1; }

# open a case by ID through the header search (as a tester would)
ui_open(){ local s='input[placeholder*=earch], header input[type=search], input[aria-label*=earch]'
  uj "(()=>{const i=[...document.querySelectorAll('$s')].find(x=>x.offsetParent);if(!i)return 'nosearch';document.querySelectorAll('[data-ui]').forEach(e=>e.removeAttribute('data-ui'));i.setAttribute('data-ui','s');return 'ok'})()" >/dev/null
  "$B" fill '[data-ui="s"]' "$1" >/dev/null 2>&1; "$B" press Enter >/dev/null
  ui_until "[...document.querySelectorAll('a')].some(a=>a.offsetParent&&a.innerText.trim()=='$1')" 20
  "$B" click "a:has-text(\"$1\")" >/dev/null 2>&1
  ui_until "/Work Status/.test(document.querySelector('main')?.innerText||'')&&(document.querySelector('main').innerText.includes('$1'))" 25; sleep 1; ui_idle 10; ui_title; }

# case header status line
ui_status(){ uj "(()=>{const t=document.querySelector('main')?.innerText||'';const m=t.match(/(New|Open|Pending|Resolved)[-A-Za-z ]{0,40}/);return m?m[0].trim():'?'})()"; }

# issue log (NOT fixed during the run)
# ui_issue SCEN STEP PERSONA "ISSUE" SEVERITY "EXPECTED" "ACTUAL" → appends a row to ISSUES.md (header created on first use)
ui_issue(){ [ -s "$EV/ISSUES.md" ] || { mkdir -p "$EV"; printf '| # | Scenario | Step | Persona | Issue | Severity | Expected | Actual |\n|---|---|---|---|---|---|---|---|\n' > "$EV/ISSUES.md"; }
  printf '| %s | %s | %s | %s | %s | %s | %s | %s |\n' "$(( $(grep -c '^| [0-9]' "$EV/ISSUES.md") + 1 ))" "$1" "$2" "$3" "$4" "$5" "$6" "$7" >> "$EV/ISSUES.md"; echo "issue logged: $4"; }
# ui_login_dev OP PASSWORD – log off any portal/Dev Studio session, log in a developer operator (Dev Studio), print title + app
ui_login_dev(){ uj '(()=>{const a=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&/^Account - /.test(x.getAttribute("aria-label")||""));if(!a)return "noavatar";a.click();return "ok"})()' >/dev/null; sleep 2
  uj '(()=>{const m=[...document.querySelectorAll("[role=menuitem]")].find(x=>x.offsetParent&&x.innerText.trim()=="Log off");m&&m.click();return 1})()' >/dev/null; sleep 5
  "$B" goto "$H/prweb/app/" >/dev/null 2>&1; ui_until 'document.querySelector("input[name=UserIdentifier]")' $(( 20*${UI_WAIT:-1} )) || { echo "ERR no login page (Dev Studio session still open?)"; return 1; }
  "$B" fill 'input[name=UserIdentifier]' "$1" >/dev/null; "$B" fill 'input[name=Password]' "$2" >/dev/null
  uj '(()=>{const b=[...document.querySelectorAll("button,input[type=submit]")].find(x=>x.offsetParent&&/log ?in/i.test(x.innerText||x.value||""));b&&b.click();return 1})()' >/dev/null
  ui_until '/Dev Studio|App Studio/.test(document.title)&&document.body.innerText.length>500' $(( 50*${UI_WAIT:-1} )); sleep 8
  echo "$(uj "document.title+' | '+(document.body.innerText.match(/Application\s*:?\s*\n?\s*[^\n]{0,40}/)||[''])[0].replace(/\s+/g,' ')")"; }
# ui_login_must OP → like ui_login, but non-zero exit unless OP really signed in (2026-11-15: `ui_login X | tail -1 || continue` never fires – tail exits 0)
ui_login_must(){ local l; l=$(ui_login "$1" | tail -1); echo "$l"; case "$l" in "login "*) return 0;; *) return 1;; esac; }
