set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as-lib.sh — App Studio data-object helpers (Pega '25), built on the pega-browser-automation skill's pega-lib.sh.
# Source it:  . ${PEGA_KIT_TOOLS:?source config/pega.env}/as-lib.sh
# Targets the user's headed GStack Browser (daemon started from $PEGA_STUDIO_DIR; see memory gstack-browser-read-pega-branch).
# Lessons baked in (2026-11-02):
#   - Escape CLOSES the Add Field dialog: never press it inside a modal.
#   - The skill's studio() only looks in main/pxExpress; Dev Studio's switcher is in iframe "Developer" -> to_appstudio below.
#   - A browser reload returns the tab to Dev Studio (portal URL is OpenPortal_Developer).
#   - App Studio is top-level when opened from the switcher, but inside iframe pxExpress after a reload: always use asframe.
#   - The field Type control is an anypicker; options are li[role=treeitem] (labels: "User Reference", "Data Reference", "Embedded Data", ...).
. "$KIT_ROOT"/scripts/pega-lib.sh
T=${PEGA_KIT_TOOLS:?source config/pega.env}
mkdir -p /private/tmp/pega-browse-js && cp "$T"/*.js /private/tmp/pega-browse-js/ 2>/dev/null
J=/private/tmp/pega-browse-js

mjs(){ "$B" js "$1" 2>&1 | tail -1; }                         # run JS in the current frame, print last line
modal(){ mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();return m?m.innerText.replace(/\s+/g,' ').slice(0,${1:-160}):'nomodal'})()"; }
mbtn(){ mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();if(!m)return 'nomodal';const b=[...m.querySelectorAll('button')].find(x=>x.innerText.trim()=='$1');if(!b)return 'nobtn';b.click();return 'ok'})()"; }

# Switch the Pega tab to App Studio (from Dev Studio or already there).
to_appstudio(){
  "$B" frame main >/dev/null
  [ "$(mjs 'document.title')" = "Pega App Studio" ] && return 0
  devframe
  mjs "(()=>{const a=document.querySelector('a.Application_name');if(!a)return 'none';a.click();setTimeout(()=>{const e=[...document.querySelectorAll('a.menu-item-anchor')].find(x=>x.innerText.trim().toUpperCase()=='APP STUDIO');e&&e.click()},1500);return 'ok'})()" >/dev/null
  local i; for i in $(seq 1 10); do sleep 3; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega App Studio" ] && { sleep 5; return 0; }; done
  echo "ERR to_appstudio"; return 1
}

# Open App Studio > Data list.
data_list(){ asframe; mjs '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Data");if(!e)return "nodata";e.click();return "ok"})()'; sleep 5
  local i; for i in $(seq 1 10); do asframe; [ "$(mjs '(()=>{const t=document.body.innerText;return t.includes("Data Objects")&&(t.includes("Systems of record")||t.includes("No data objects"))&&!t.includes("Loading Content")})()')" = true ] && { sleep 2; return 0; }; sleep 3; done; echo "WARN data_list not loaded"; }

# Open a data object by its label from the Data list.
open_do(){ data_list >/dev/null
  # The list renders only visible rows once it is long: filter with the search box first.
  "$B" click 'input[placeholder="Search Data Objects..."]' >/dev/null 2>&1 && { "$B" press Meta+A >/dev/null; "$B" type "$1" >/dev/null; "$B" press Enter >/dev/null; sleep 5; }
  local r; r=$(mjs "(()=>{const a=[...document.querySelectorAll('a')].filter(x=>x.offsetParent&&x.innerText.trim()=='$1');if(!a.length)return 'nolink';a[0].click();return 'ok'})()")
  [ "$r" = ok ] || { echo "ERR open_do $1: $r"; return 1; }; sleep 10
  mjs "document.body.innerText.replace(/\s+/g,' ').match(/Data object:/)?'ok':'notopen'"; }

# Print the current data object's field rows "Label|ID|Type|Options|Layer" (non-system fields).
do_fields(){ asframe; "$B" eval $J/as_fields.js 2>&1 | tail -1; }

# Field IDs already present on the open data object (space separated).
do_ids(){ do_fields | tr '\n' ' ' | tr ';' '\n' | awk -F'|' 'NF>=5{gsub(/ /,"",$2); print $2}' | tr '\n' ' '; }

# Create a data object. $1 label, $2 Now|Later (source data), $3 parent class for "Reuse assets from" ("" = default).
mk_do(){ local L="$1" SRC="${2:-Now}" PARENT="$3" r
  data_list >/dev/null
  mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>(x.innerText||"").trim()=="New"&&x.offsetParent);if(!b)return "noNew";b.click();return "ok"})()' >/dev/null; sleep 5
  "$B" click '[name="$PpyWorkPage$ppyDataTypeDetails$ppyLabel"]' >/dev/null || { echo "ERR nodialog $L"; return 1; }
  "$B" type "$L" >/dev/null; "$B" press Tab >/dev/null; sleep 2
  if [ -n "$PARENT" ]; then
    mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();const a=[...m.querySelectorAll('a,button,h2,h3,span,div[role=button]')].find(x=>x.offsetParent&&x.innerText.trim()=='Advanced');a&&a.click();return 1})()" >/dev/null; sleep 3
    "$B" select '[role=dialog] select[name$="pyDerivesFrom"]' "$PARENT" >/dev/null 2>&1 || { echo "ERR parent $PARENT"; return 1; }; sleep 2
    echo "  parent: $(mjs "document.querySelector('[role=dialog] [name\$=pyDerivesFrom]').value")"
  fi
  # Define source data radios: first = Now, second = Later
  mjs "(()=>{const r=[...document.querySelectorAll('[role=dialog] input[type=radio][name\$=pyCreateSourceMode]')];if(r.length<2)return 'noradio';const t=r['$SRC'=='Now'?0:1];t.click();return 'ok:'+t.value})()"
  sleep 2; r=$(mbtn Next); sleep 8
  if modal 300 | grep -q "already exists"; then mbtn Cancel >/dev/null; sleep 3; echo "EXISTS $L"; open_do "$L" >/dev/null; return $?; fi
  if [ "$(modal 40 | grep -c 'Connection details')" = 1 ]; then r=$(mbtn Submit); else r=$(mbtn Submit 2>/dev/null); [ "$r" = nobtn ] && r=$(mbtn Create); fi
  local i; for i in $(seq 1 24); do sleep 5; [ "$(modal 20)" = nomodal ] && break; done
  for i in $(seq 1 12); do mjs 'document.body.innerText' | grep -q "Loading Content" || break; sleep 5; done
  for i in $(seq 1 12); do asframe; [ "$(mjs "document.body.innerText.includes('Data object:')&&!![...document.querySelectorAll('button')].find(x=>x.offsetParent&&x.innerText.trim()=='Add Field')")" = true ] && { echo "DONE $L"; return 0; }; sleep 5; done
  echo "CHECK $L: not confirmed"; return 1
}

# Add one field to the open data object.
# $1 label  $2 ID  $3 App Studio type label  $4 extra (picklist "A · B · C" | data object label for references/embedded)  $5 single|list
add_field(){ local L="$1" ID="$2" TY="$3" X="$4" CARD="${5:-single}" r
  asframe
  if [ "$(modal 40)" = nomodal ]; then mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Add Field");if(!b)return "noAdd";b.click();return "ok"})()' >/dev/null; sleep 5; fi
  "$B" click '[role=dialog] [name$="pyLabel"]' >/dev/null || { echo "ERR label $ID"; return 1; }
  "$B" press Meta+A >/dev/null; "$B" type "$L" >/dev/null; "$B" press Tab >/dev/null; sleep 2
  # Always set the type: App Studio pre-selects a type guessed from the label (e.g. "Approval flag" -> Boolean).
  [ "$(mjs "document.querySelector('[role=dialog] [name\$=pyName]')?.value")" = "$TY" ] || { pick_type "$TY" || return 1; }
  # ID (Advanced section): expand if needed, then set
  mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();const i=m.querySelector('[name\$=pyPropertyName]');if(i&&i.offsetParent)return 'vis';const a=[...m.querySelectorAll('a,button,h2,h3,span,div[role=button]')].find(x=>x.offsetParent&&x.innerText.trim()=='Advanced');a&&a.click();return 'exp'})()" >/dev/null; sleep 2
  local cur; cur=$(mjs "document.querySelector('[role=dialog] [name\$=pyPropertyName]')?.value")
  if [ "$cur" != "$ID" ]; then "$B" click '[role=dialog] [name$="pyPropertyName"]' >/dev/null && "$B" press Meta+A >/dev/null && "$B" type "$ID" >/dev/null && "$B" press Tab >/dev/null; sleep 2; fi
  if [ -n "$X" ] && [ "$(type extra_$(echo "$TY" | tr -cd 'A-Za-z') 2>/dev/null | head -1 | grep -c function)" = 1 ]; then
    extra_$(echo "$TY" | tr -cd 'A-Za-z') "$X" "$CARD" || { echo "ERR extra $ID"; return 1; }
  elif [ -n "$X" ]; then echo "ERR no handler for extra on type $TY ($ID)"; return 1; fi
  cur=$(mjs "document.querySelector('[role=dialog] [name\$=pyPropertyName]')?.value")
  [ "$cur" = "$ID" ] || { echo "ERR id mismatch $ID got $cur"; return 1; }
  r=$(mjs "document.querySelector('[role=dialog] [name\$=pyName]')?.value"); [ "$r" = "$TY" ] || { echo "ERR type before submit $ID: $r"; return 1; }
  r=$(mbtn "Submit & add another"); sleep 8
  local msg; msg=$(modal 200)
  echo "$msg" | grep -q "was successfully added" && { echo "OK $ID ($TY)"; return 0; }
  echo "ERR submit $ID: $msg"; return 1
}

# Close the Add Field dialog without Escape.
close_dialog(){ asframe; [ "$(modal 20)" = nomodal ] || mbtn Cancel >/dev/null; sleep 3; }

# Switch to Dev Studio (switcher may be in pxExpress or top level).
to_devstudio(){ local fr
  for fr in pxExpress main; do "$B" frame main >/dev/null; [ $fr = pxExpress ] && { "$B" frame --name pxExpress >/dev/null 2>&1 || continue; }
    [ "$(mjs "(()=>{const a=document.querySelector('a.Application_name');if(!a||!a.offsetParent)return 'no';a.click();setTimeout(()=>{const e=[...document.querySelectorAll('a.menu-item-anchor')].find(x=>x.innerText.trim().toUpperCase()=='DEV STUDIO');e&&e.click()},1500);return 'ok'})()")" = ok ] && break; done
  local i; for i in $(seq 1 10); do sleep 3; "$B" frame main >/dev/null; [ "$(mjs 'document.title')" = "Pega Dev Studio" ] && { sleep 5; return 0; }; done; echo "ERR to_devstudio"; return 1; }

# Dev Studio header search; prints the results popup text after the "Applies to" header.
ds_search(){ devframe; "$B" click '[name="$PpyDisplayHarness$ppySearchText"]' >/dev/null || { echo "ERR nosearch"; return 1; }
  "$B" press Meta+A >/dev/null; "$B" type "$1" >/dev/null; "$B" press Enter >/dev/null; sleep 12
  mjs '(()=>{const t=document.body.innerText;const i=t.indexOf("Applies to");return i<0?"noresults":t.slice(i+10,i+1500).replace(/\s+/g," ")})()'; }

# Choose the field Type in the open Add Field dialog (real click; synthetic events pick the wrong row, typing filters to nothing).
pick_type(){ local TY="$1" r
  mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();m.querySelector('[name\$=pyName]').parentElement.querySelector('button').click();window.__pick=$(printf %s "$TY" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))');return 1})()" >/dev/null; sleep 3
  r=$("$B" eval $J/as_mark.js 2>&1 | tail -1); [ "$r" = marked ] || { echo "ERR pick $TY: $r"; return 1; }
  "$B" click 'li[data-pick="1"]' >/dev/null 2>&1; sleep 4
  r=$(mjs "document.querySelector('[role=dialog] [name\$=pyName]')?.value"); [ "$r" = "$TY" ] || { echo "ERR pick $TY got $r"; return 1; }; }

# Picklist choices "A · B · C" (Local source).
extra_Picklist(){ local i=0 v
  while IFS= read -r v; do v=$(printf %s "$v" | sed -E 's/^ +| +$//g'); [ -z "$v" ] && continue; i=$((i+1))
    if [ "$(mjs "!!document.querySelector('[role=dialog] [name\$=\"\$l$i\$ppyLocalizedValue\"]')")" != true ]; then
      mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();const a=[...m.querySelectorAll('a,button')].find(x=>x.offsetParent&&x.innerText.trim().replace(/^\+\s*/,'')=='Add choice');if(!a)return 'noadd';a.click();return 'ok'})()" >/dev/null; sleep 2; fi
    "$B" click "[role=dialog] [name\$=\"\$l$i\$ppyLocalizedValue\"]" >/dev/null || { echo "ERR choice $i"; return 1; }
    "$B" press Meta+A >/dev/null; "$B" type "$v" >/dev/null; "$B" press Tab >/dev/null; sleep 1
  done <<< "$(printf %s "$1" | sed 's/ · /\n/g')"
  local n; n=$(mjs "[...document.querySelectorAll('[role=dialog] [name\$=ppyLocalizedValue]')].filter(i=>i.offsetParent&&i.value).length")
  [ "$n" = "$i" ] || { echo "ERR choices expected $i got $n"; return 1; }
  local got; got=$(mjs "[...document.querySelectorAll('[role=dialog] [name\$=ppyLocalizedValue]')].filter(i=>i.offsetParent).map(i=>i.value).join(' · ')")
  echo "  choices($i): $got"; }

# Data Reference: $1 target data object label (as listed in the picker), $2 single|list|many
extra_DataReference(){ local r
  mjs "(()=>{const i=document.querySelector('[role=dialog] [name\$=pyClassLabel]');i.parentElement.querySelector('button').click();window.__pick=$(printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))');return 1})()" >/dev/null; sleep 4
  r=$("$B" eval $J/as_mark.js 2>&1 | tail -1); [ "$r" = marked ] || { echo "ERR dataobject $1: $r"; return 1; }
  "$B" click 'li[data-pick="1"]' >/dev/null 2>&1; sleep 4
  r=$(mjs "document.querySelector('[role=dialog] [name\$=pyClassLabel]')?.value"); [ "$r" = "$1" ] || { echo "ERR dataobject got $r"; return 1; }
  local idx=0; [ "$2" = list ] && idx=1; [ "$2" = many ] && idx=2
  mjs "(()=>{const r=[...document.querySelectorAll('[role=dialog] input[type=radio][name\$=pyType]')];r[$idx].click();return r[$idx].checked})()" >/dev/null; sleep 2; }

# Plan helpers (used by the plans generators/gen_build_plans.py writes).
# start_class LABEL Now|Later : open the object if it exists in the Data list, else create it; sets HAVE (existing field IDs).
start_class(){ local L="$1" r P="$3"
  to_appstudio || return 1; data_list >/dev/null
  "$B" click 'input[placeholder="Search Data Objects..."]' >/dev/null 2>&1 && { "$B" press Meta+A >/dev/null; "$B" type "$L" >/dev/null; "$B" press Enter >/dev/null; sleep 5; }
  r=$(mjs "[...document.querySelectorAll('a')].some(x=>x.offsetParent&&x.innerText.trim()=='$L')")
  if [ "$r" = true ]; then open_do "$L" >/dev/null || return 1; echo "OPEN $L"; else mk_do "$L" "$2" "$P" || return 1; fi
  sleep 3; HAVE=" $(do_ids) "; }
# af = add_field unless the ID already exists.
af(){ case "$HAVE" in *" $2 "*) echo "SKIP $2";; *) add_field "$@" || return 1; HAVE="$HAVE$2 ";; esac; }

# Open the settings (gear) dialog of the field whose ID cell equals $1 on the open data object.
field_gear(){ asframe; mjs "(()=>{const r=[...document.querySelectorAll('tr')].find(x=>x.offsetParent&&!x.querySelector('tr')&&[...x.querySelectorAll('td')].some(td=>td.innerText.trim()=='$1'));if(!r)return 'norow';const g=[...r.querySelectorAll('button,a,i,span')].filter(x=>x.offsetParent&&/gear|setting|config|edit/i.test((x.className||'')+(x.title||'')+(x.getAttribute('aria-label')||'')));if(!g.length)return 'nogear';g[0].click();return 'ok'})()"; sleep 6; }
# relabel ID "New label" : change a field's display label (ID unchanged).
relabel(){ local r; r=$(field_gear "$1"); [ "$r" = ok ] || { echo "ERR gear $1: $r"; return 1; }
  "$B" click '[role=dialog] [name$="pyLabel"]' >/dev/null || { echo "ERR label input"; return 1; }
  "$B" press Meta+A >/dev/null; "$B" type "$2" >/dev/null; "$B" press Tab >/dev/null; sleep 2
  r=$(mjs "document.querySelector('[role=dialog] [name\$=pyPropertyName]')?.value"); [ -z "$r" ] || [ "$r" = "$1" ] || { echo "ERR id changed to $r"; mbtn Cancel >/dev/null; return 1; }
  mbtn Submit >/dev/null; sleep 8; echo "RELABEL $1 -> $2 ($(modal 20))"; }

# Compare the open data object's fields with an .expect file (ID|Label|Type); relabel label mismatches; report type mismatches.
# $1 = path to the .expect file (generated plans pass "$HERE/<plan>.expect"); a bare name is looked up in $T/plan/.
verify_expect(){ local exp="$1" live id lab ty got ok=0 bad=0; [ -f "$exp" ] || exp="$T/plan/$1"; [ -f "$exp" ] || { echo "ERR no expect file $1"; return 1; }
  live=$(do_fields | tr '\n' ' ' | tr ';' '\n')
  while IFS='|' read -r id lab ty; do [ -z "$id" ] && continue
    got=$(printf '%s\n' "$live" | awk -F'|' -v id="$id" '$2==id{print $1"|"$3}')
    if [ -z "$got" ]; then echo "MISSING $id"; bad=$((bad+1)); continue; fi
    [ "${got#*|}" = "$ty" ] || { echo "TYPE $id: live ${got#*|} expected $ty"; bad=$((bad+1)); }
    [ "${got%%|*}" = "$lab" ] || { relabel "$id" "$lab"; live=$(do_fields | tr '\n' ' ' | tr ';' '\n'); }
    ok=$((ok+1)); done < "$exp"
  echo "VERIFY $(basename "$1"): $ok expected, $bad problems"; [ $bad = 0 ]; }

# retype ID "Text (single line)" : change a scalar field's type in place (gear -> Change -> select pyPropertyType -> Submit).
retype(){ local r; r=$(field_gear "$1"); [ "$r" = ok ] || { echo "ERR gear $1: $r"; return 1; }
  mjs "(()=>{const m=[...document.querySelectorAll('[role=dialog]')].filter(x=>x.offsetParent&&x.innerText.trim()).pop();const a=[...m.querySelectorAll('a,button')].find(b=>b.offsetParent&&b.innerText.trim()=='Change');if(!a)return 'nochange';a.click();return 'ok'})()" >/dev/null; sleep 5
  "$B" select '[role=dialog] select[name$="pyPropertyType"]' "$2" >/dev/null 2>&1 || { echo "ERR select $2"; mbtn Cancel >/dev/null; return 1; }
  sleep 3; mbtn Submit >/dev/null; sleep 10; echo "RETYPE $1 -> $2 ($(modal 40))"; }

# Current App Studio application label (header "Application : <label>").
cur_app(){ asframe; mjs '(()=>{const m=document.body.innerText.match(/Application\s*:\s*([^\n]+)/);return m?m[1].trim():"unknown"})()'; }
# require_app "<label>" : stop unless App Studio is in that application.
require_app(){ to_appstudio >/dev/null || return 1; local a; a=$(cur_app); [ "$a" = "$1" ] && return 0; echo "ERR wrong application: '$a' (need '$1')"; return 1; }

# Embedded Data uses the same dialog controls as Data Reference (pyClassLabel picker + pyType single/list).
extra_EmbeddedData(){ extra_DataReference "$@"; }

# Attachment: $1 category ID (e.g. SupportingDocument), $2 single|list
extra_Attachment(){ "$B" click '[role=dialog] [name$="pyCategory"]' >/dev/null || { echo "ERR category input"; return 1; }
  "$B" press Meta+A >/dev/null; "$B" type "$1" >/dev/null; sleep 2; "$B" press Tab >/dev/null; sleep 2
  local r; r=$(mjs "document.querySelector('[role=dialog] [name\$=pyCategory]').value"); [ "$r" = "$1" ] || { echo "ERR category got $r"; return 1; }
  local idx=0; [ "$2" = list ] && idx=1
  mjs "(()=>{const r=[...document.querySelectorAll('[role=dialog] input[type=radio][name\$=pyType]')];r[$idx].click();return r[$idx].checked})()" >/dev/null; sleep 1; }

# start_case "<Case type label>" : open the case type's Data Model tab; sets HAVE.
start_case(){ local L="$1" r
  to_appstudio || return 1; asframe
  mjs '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Case Types");e.click();return "ok"})()' >/dev/null; sleep 8
  r=$(mjs "(()=>{const a=[...document.querySelectorAll('a,button,span')].filter(x=>x.offsetParent&&x.childElementCount==0&&x.innerText.trim()=='$L');if(!a.length)return 'nolink';(a[0].closest('a,button')||a[0]).click();return 'ok'})()")
  [ "$r" = ok ] || { echo "ERR start_case $L: $r"; return 1; }; sleep 15
  mjs '(()=>{document.querySelectorAll("[data-pick]").forEach(e=>e.removeAttribute("data-pick"));const e=[...document.querySelectorAll("[role=tab]")].find(x=>x.offsetParent&&x.innerText.trim()=="Data Model");if(!e)return "notab";e.setAttribute("data-pick","dm");return "ok"})()' >/dev/null
  "$B" click '[data-pick="dm"]' >/dev/null 2>&1; sleep 8
  [ "$(mjs "!![...document.querySelectorAll('button')].find(x=>x.offsetParent&&x.innerText.trim()=='Add Field')")" = true ] || { echo "ERR start_case $L: no Data Model"; return 1; }
  HAVE=" $(do_ids) "; echo "CASE $L (existing: $(echo "$HAVE" | wc -w | tr -d ' '))"; }
# Case Reference: same controls (pyClassLabel = case type picker, pyType single/list/many).
extra_CaseReference(){ extra_DataReference "$@"; }

# ---- Primary fields (Constellation dialog inside a shadow root; works in whichever frame App Studio is in) ----
# pf_state : current primary list text of the open dialog ("" if none open)
pf_state(){ asframe; mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const d=all.find(e=>e.getAttribute&&e.getAttribute("role")=="dialog"&&vis(e)&&/Configure Primary Fields/.test(e.textContent));return d?d.textContent.replace(/\s+/g," ").replace(/^.*?Name/,"").replace(/AddCancelSubmit.*$/,""):"nodialog"})()'; }
pf_btn(){ asframe; mjs "window.__dlg='Configure Primary Fields';window.__btn='$1'" >/dev/null; [ "$("$B" eval $J/as_sbtn.js 2>&1 | tail -1)" = marked ] || return 1; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; }
# set_primary "<field label>"... on the open data object: adds missing labels, submits, re-reads.
set_primary(){ local ref st l added=0
  asframe; ref=$("$B" snapshot -i 2>&1 | grep '"Primary Fields"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no Primary Fields button"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 5; st=$(pf_state); [ "$st" = nodialog ] && { echo "ERR primary dialog did not open"; return 1; }
  for l in "$@"; do
    case "$st" in *"$l"Text*|*"$l"Date*|*"$l"Picklist*|*"$l"Integer*) echo "  primary already: $l"; continue;; esac
    asframe; ref=$("$B" snapshot -i 2>&1 | grep '"Add primary fields"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 3
    "$B" click "li[role=menuitem][aria-label=\"$l\"]" >/dev/null 2>&1 || { echo "ERR no field '$l' in picker"; pf_btn Cancel; return 1; }; sleep 2
    [ "$("$B" eval $J/as_popadd.js 2>&1 | tail -1)" = "marked disabled=false" ] || { echo "ERR popover Add"; return 1; }
    "$B" click '[data-pick="popadd"]' >/dev/null 2>&1; sleep 3; added=$((added+1)); st=$(pf_state)
  done
  pf_btn Submit || { echo "ERR submit"; return 1; }; sleep 6
  ref=$("$B" snapshot -i 2>&1 | grep '"Primary Fields"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 5
  st=$(pf_state); pf_btn Cancel; sleep 2; echo "PRIMARY (+$added): $st"; }

# switch_app "<application label>" : App Studio header Application menu -> pick the app; verifies with cur_app.
switch_app(){ to_appstudio || return 1; [ "$(cur_app)" = "$1" ] && return 0; asframe
  mjs '(()=>{document.querySelectorAll("[data-pick]").forEach(e=>e.removeAttribute("data-pick"));const c=[...document.querySelectorAll("*")].filter(x=>x.offsetParent&&x.childElementCount<=3&&/^Application\s*:/.test((x.innerText||"").trim())).pop();if(!c)return "none";c.setAttribute("data-pick","app");return "ok"})()' >/dev/null
  "$B" click '[data-pick="app"]' >/dev/null 2>&1; sleep 4
  mjs "(()=>{const e=[...document.querySelectorAll('[role=menuitem],[role=menuitemradio],[role=option],li a')].find(x=>x.offsetParent&&x.innerText.trim()=='$1');if(!e)return 'none';e.setAttribute('data-pick','appitem');return 'ok'})()" >/dev/null
  "$B" click '[data-pick="appitem"]' >/dev/null 2>&1; sleep 20; to_appstudio
  [ "$(cur_app)" = "$1" ] && { echo "APP $1"; return 0; }; echo "ERR switch_app $1 (now $(cur_app))"; return 1; }

# ---- View editor (App Studio, Constellation) ----
# ve_fields : the Fields list text of the open "Edit View" panel
ve_fields(){ asframe; "$B" snapshot 2>&1 | sed -n '/heading\] "Fields"/,/"Add to Fields"/p' | grep -v -E 'Add to Fields|Additional info|heading' | sed -E 's/^ +//' | tr '\n' ' '; echo; }
# ve_add "<field label>" : + Add in the Fields section, pick the field, Add 1.
ve_add(){ local ref snap
  asframe
  if ! "$B" snapshot 2>&1 | grep -q 'option\] "Fields \(collapsed\|expanded\)'; then
    ref=$("$B" snapshot -i 2>&1 | grep -E "\\[button\\] \"${VE_ADDBTN:-Add to Fields}\"" | grep -oE "@e[0-9]+" | tail -1)
    [ -n "$ref" ] || { echo "ERR ve_add: no Add to Fields button"; return 1; }
    "$B" click "$ref" >/dev/null 2>&1; sleep 3; fi
  ref=$("$B" snapshot -i 2>&1 | grep -E 'option\] "Fields collapsed' | grep -oE "@e[0-9]+" | head -1)
  [ -n "$ref" ] && { "$B" click "$ref" >/dev/null 2>&1; sleep 3; }
  ref=$("$B" snapshot -i 2>&1 | grep -E "option\\] \"$1(\":| collapsed)" | grep -oE "@e[0-9]+" | head -1)
  [ -n "$ref" ] || { echo "ERR ve_add: no option '$1'"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 2
  ref=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Add [0-9]+"' | grep -oE "@e[0-9]+" | tail -1)
  [ -n "$ref" ] || { echo "ERR ve_add: no menu Add button"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 4; echo "ADDED $1"; }
# ve_required "<field label>" ["helper text"] : Configure the field in the open view -> Required Always (+ helper) -> Save.
ve_required(){ local ref r idx
  asframe; idx=$(ve_names | grep -n -x -F "$1" | head -1 | cut -d: -f1); [ -n "$idx" ] || { echo "ERR ve_required: '$1' not in Fields"; return 1; }
  ref=$("$B" snapshot 2>&1 | sed -n '/heading\] "Fields"/,/"Add to Fields"/p' | grep -E '\[button\] "Configure"' | sed -n "${idx}p" | grep -oE "@e[0-9]+")
  [ -n "$ref" ] || { echo "ERR ve_required: no Configure #$idx"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 4
  r=$(mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const h=all.find(e=>vis(e)&&e.childElementCount<=2&&/^Configure field: /.test((e.textContent||"").trim()));return h?h.textContent.trim():""})()'); case "$r" in *"Configure field: $1"*) ;; *) echo "ERR ve_required: opened [$r] not '$1'"; mjs 'window.__dlg="Configure field";window.__btn="Cancel"' >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; return 1;; esac
  ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Required"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no Required select"; return 1; }
  "$B" select "$ref" "Always" >/dev/null 2>&1; sleep 1
  if [ -n "$VE_DISPLAY" ]; then ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Display as"' | grep -oE "@e[0-9]+" | head -1); "$B" select "$ref" "$VE_DISPLAY" >/dev/null 2>&1 || echo "WARN display $VE_DISPLAY"; sleep 1; fi
  if [ -n "$2" ]; then ref=$("$B" snapshot -i 2>&1 | grep -E 'textbox\] "Helper text"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; "$B" press Meta+A >/dev/null; "$B" type "$2" >/dev/null; sleep 1; fi
  mjs "window.__dlg='Configure field: ';window.__btn='Save'" >/dev/null; r=$("$B" eval $J/as_sbtn.js 2>&1 | tail -1); [ "$r" = marked ] || { echo "ERR field Save: $r"; return 1; }
  "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 4; echo "REQUIRED $1${2:+ (helper)}"; }
# ve_remove "<field label>" : remove the field from the open view (view only; the property is untouched).
ve_remove(){ local ref; asframe
  ref=$("$B" snapshot -i 2>&1 | awk -v L="$1" 'index($0,"text]: " L " ")>0{f=1;next} f&&/\[button\] "Remove"/{match($0,/@e[0-9]+/);print substr($0,RSTART,RLENGTH);exit}')
  [ -z "$ref" ] && ref=$("$B" snapshot 2>&1 | awk -v L="$1" 'index($0,"text]: " L " ")>0{f=1;next} f&&/\[button\] "Remove"/{match($0,/@e[0-9]+/);print substr($0,RSTART,RLENGTH);exit}')
  [ -n "$ref" ] || { echo "ERR ve_remove: '$1' not in view"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 3; echo "REMOVED-FROM-VIEW $1"; }

# ve_open_step "<case type>" "<step name>" : open the step's Configure User Action (Asset Approval lifecycle).
# ve_open_step "<case type>" "<step>" [last] : open a step's view; 'last' when a process has the same name as its step
ve_open_step(){ local ref
  to_appstudio >/dev/null || return 1; asframe
  if ! mjs 'document.body.innerText.includes("Case Lifecycle")' | grep -q true || ! mjs "/Case Type:/.test(document.body.innerText)&&[...document.querySelectorAll('*')].some(x=>x.offsetParent&&x.childElementCount==0&&(x.innerText||'').trim()=='$1')" | grep -q true; then
    mjs '(()=>{const e=[...document.querySelectorAll("a.Header_nav")].find(x=>(x.innerText||"").trim()=="Case Types");e.click();return "ok"})()' >/dev/null; sleep 8; asframe
    mjs "(()=>{const a=[...document.querySelectorAll('a,button,span')].filter(x=>x.offsetParent&&x.childElementCount==0&&x.innerText.trim()=='$1');(a[0].closest('a,button')||a[0]).click();return 'ok'})()" >/dev/null; sleep 10; fi
  local k; for k in $(seq 1 15); do asframe; [ "$(mjs "[...document.querySelectorAll('*')].some(x=>x.offsetParent&&x.childElementCount==0&&(x.innerText||'').trim()=='$2')")" = true ] && break; sleep 2; done
  mjs "(()=>{document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const e=[...document.querySelectorAll('*')].filter(x=>x.offsetParent&&x.childElementCount==0&&(x.innerText||'').trim()=='$2');if(!e.length)return 'nostep';const p=('${3:-first}'=='last')?e[e.length-1]:e[0];p.setAttribute('data-pick','step');return 'ok'})()" | grep -q ok || { echo "ERR no step $2"; return 1; }
  "$B" click '[data-pick="step"]' >/dev/null 2>&1; sleep 5; asframe
  ref=$("$B" snapshot -i 2>&1 | grep -E '"Configure User Action"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no Configure User Action"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 8; echo "OPEN STEP $2"; }
# ve_names : field/column names currently in the open view's Fields list
ve_names(){ asframe; "$B" snapshot 2>&1 | sed -n '/heading\] "Fields"/,/"Add to Fields"/p' | grep -oE '\[button\] "[^"]+"|text\]: .*' | grep -v -E '"(Drag|Configure|Remove|Add to Fields)"' | sed -E 's/.*\] "//; s/"$//; s/^text\]: //; s/ (Text \(single line\)|Text \(paragraph\)|Picklist|Address|Decimal|Integer|Boolean|Date only|Date & time|Email|Phone|Attachment|Embedded Data|Data Reference)$//'; }
# ve_submit_save : Submit the Configure User Action dialog, then Save the case type; prints any error text.
ve_submit_save(){ local ref; asframe
  ref=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Submit"' | grep -oE "@e[0-9]+" | tail -1); "$B" click "$ref" >/dev/null 2>&1; sleep 8; asframe
  local r; r=$(mjs '(()=>{const b=[...document.querySelectorAll("button")].filter(x=>x.offsetParent&&x.innerText.trim()=="Save"&&x.getBoundingClientRect().top<130);if(b.length!=1)return "ERR header Save x"+b.length;b[0].click();return "ok"})()')
  [ "$r" = ok ] || { echo "$r"; return 1; }; sleep 10; asframe
  echo "SAVED: $(mjs 'document.body.innerText.replace(/\s+/g," ").match(/(error|failed|stale|conflict)[^.]{0,140}/i)?.[0]||"no error text"')"; }
# ve_pick "<Add button aria name>" "<option label>" : add one item through an Add-to-X picker (exact label, no regex).
# js_add_n : click the field picker's "Add N" button by JS (shadow roots). A real click misses: the gstack badge covers the
# bottom-right corner where the button sits (2026-11-05). Prints clicked|nobtn.
js_add_n(){ asframe; mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const b=all.filter(e=>e.tagName=="BUTTON"&&/^Add\s*\d+$/.test(e.textContent.replace(/\s+/g," ").trim())&&e.getBoundingClientRect().height>0).pop();if(!b)return "nobtn";b.click();return "clicked"})()'; }
ve_pick(){ local ref; asframe
  ref=$("$B" snapshot -i 2>&1 | grep -F "[button] \"$1\"" | grep -oE "@e[0-9]+" | tail -1); [ -n "$ref" ] || { echo "ERR no button $1"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 3
  ref=$("$B" snapshot -i 2>&1 | grep -E 'option\] "Fields collapsed' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] && { "$B" click "$ref" >/dev/null 2>&1; sleep 3; }
  # select the row by its aria-label (exact, or "<label> collapsed…" for embedded fields), scrolled into view, real click
  ref=$(mjs "(()=>{const L=$(printf %s "$2" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))');const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);all.forEach(e=>e.getAttribute&&e.getAttribute('data-pick')=='vpopt'&&e.removeAttribute('data-pick'));const o=all.find(e=>e.getAttribute&&e.getAttribute('role')=='option'&&e.getBoundingClientRect().height>0&&((e.getAttribute('aria-label')||'').trim()==L||(e.getAttribute('aria-label')||'').startsWith(L+' collapsed')));if(!o)return 'none';o.setAttribute('data-pick','vpopt');o.scrollIntoView({block:'center'});return 'ok'})()")
  [ "$ref" = ok ] || { echo "ERR no option '$2'"; "$B" press Escape >/dev/null 2>&1; return 1; }
  "$B" click '[data-pick="vpopt"]' >/dev/null 2>&1; sleep 2
  js_add_n >/dev/null; sleep 4; echo "PICKED $2"; }
# ve_cols : column names of the open Edit field panel
ve_cols(){ asframe; "$B" snapshot 2>&1 | sed -n '/heading\] "Columns"/,/Add to Columns/p' | grep 'text\]' | sed -E 's/.*text\]: //' | tr '\n' ';'; echo; }

# do_form_view "<data object>" "<view name>" "<1 column|2 column>" "<label>[*]" ... : create a Form view on a data object
# (Other Views > Form > + Create), add the fields in order (label ending in * = Required Always), save, then reopen and print the fields.
do_form_view(){ local obj="$1" vname="$2" lay="$3" ref f; shift 3
  open_do "$obj" >/dev/null || return 1; asframe
  ref=$("$B" snapshot -i 2>&1 | grep -E '\[tab\] "UX"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 7
  ref=$("$B" snapshot -i 2>&1 | grep -E '"Other Views"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 5
  if ! "$B" snapshot -i 2>&1 | grep -qF "] \"$vname\""; then
    ref=$("$B" snapshot -i 2>&1 | grep -E '\] "\+? ?Create"' | grep -oE "@e[0-9]+" | tail -1); "$B" click "$ref" >/dev/null 2>&1; sleep 5
    "$B" type "$vname" >/dev/null; sleep 1
    mjs 'window.__dlg="Create a new View";window.__btn="Submit"' >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 8; fi
  ref=$("$B" snapshot -i 2>&1 | grep -F "] \"$vname\"" | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR view $vname not created"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 7
  ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Layout"' | grep -oE "@e[0-9]+" | head -1); "$B" select "$ref" "$lay" >/dev/null 2>&1; sleep 2
  local have=" $(ve_names | tr '\n' '|') "
  for f in "$@"; do local L="${f%\*}"; case "$have" in *"|$L|"*|*" $L|"*) ;; *) ve_pick "Add to Fields" "$L" >/dev/null || echo "ERR add $L";; esac; done
  for f in "$@"; do case "$f" in *\*) ve_required "${f%\*}" >/dev/null || echo "ERR required ${f%\*}";; esac; done
  ref=$(mjs '(()=>{const b=[...document.querySelectorAll("button")].filter(x=>x.offsetParent&&x.innerText.trim()=="Save"&&x.getBoundingClientRect().top<130);if(b.length!=1)return "ERR save x"+b.length;b[0].click();return "ok"})()'); [ "$ref" = ok ] || { echo "$ref"; return 1; }; sleep 8
  data_list >/dev/null; open_do "$obj" >/dev/null; asframe
  ref=$("$B" snapshot -i 2>&1 | grep -E '\[tab\] "UX"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 7
  ref=$("$B" snapshot -i 2>&1 | grep -E '"Other Views"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 5
  ref=$("$B" snapshot -i 2>&1 | grep -F "] \"$vname\"" | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 7
  echo "VIEW $obj/$vname ($("$B" snapshot 2>&1 | grep -A3 'combobox\] "Layout"' | grep -oE '"[0-9] column" \[selected\]')): $(ve_names | tr '\n' ';')"; }

# open_view "<data object>" "<view name>" : open a data object's Form view in the editor
open_view(){ local ref; open_do "$1" >/dev/null || return 1; asframe
  ref=$("$B" snapshot -i 2>&1 | grep -E '\[tab\] "UX"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 7
  ref=$("$B" snapshot -i 2>&1 | grep -E '"Other Views"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 5
  ref=$("$B" snapshot -i 2>&1 | grep -F "] \"$2\"" | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no view $2"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 7; }
# ve_state : "Label=Required/Display" for every field of the open view (opens and cancels each config)
ve_state(){ local i=0 n ref r; n=$(ve_names | wc -l | tr -d ' ')
  for i in $(seq 1 "$n"); do asframe
    ref=$("$B" snapshot 2>&1 | sed -n '/heading\] "Fields"/,/"Add to Fields"/p' | grep -E '\[button\] "Configure"' | sed -n "${i}p" | grep -oE "@e[0-9]+")
    "$B" click "$ref" >/dev/null 2>&1; sleep 4
    r=$("$B" snapshot 2>&1 | grep -A6 -E 'combobox\] "(Required|Display as)"' | grep -E 'combobox|\[selected\]' | sed -E 's/.*combobox\] "([^"]+)".*/\1:/; s/.*option\] "([^"]+)" \[selected\].*/\1/' | tr '\n' ' ')
    echo "  #$i $(ve_names | sed -n "${i}p") => $r"
    mjs 'window.__dlg="Configure field: ";window.__btn="Cancel"' >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 2; done; }
# ve_embed_view "<field label>" "<view name>" : set an Embedded Data field's View in the open view.
ve_embed_view(){ local idx ref r
  asframe; idx=$(ve_names | grep -n -F "$1" | head -1 | cut -d: -f1); [ -n "$idx" ] || { echo "ERR '$1' not in Fields"; return 1; }
  ref=$("$B" snapshot 2>&1 | sed -n '/heading\] "Fields"/,/"Add to Fields"/p' | grep -E '\[button\] "Configure"' | sed -n "${idx}p" | grep -oE "@e[0-9]+"); "$B" click "$ref" >/dev/null 2>&1; sleep 4
  mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);all.forEach(e=>e.getAttribute&&e.getAttribute("data-pick")=="viewcb"&&e.removeAttribute("data-pick"));const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const cb=all.find(e=>e.tagName=="INPUT"&&e.getAttribute("role")=="combobox"&&vis(e)&&/Create|Edit|Details|View/.test(e.value||""));if(!cb)return "nocb";cb.setAttribute("data-pick","viewcb");return "ok"})()' | grep -q ok || { echo "ERR no View combobox"; return 1; }
  "$B" click '[data-pick="viewcb"]' >/dev/null 2>&1; "$B" press Meta+A >/dev/null; "$B" type "$2" >/dev/null; sleep 3
  ref=$("$B" snapshot -i 2>&1 | grep -F "option] \"$2\"" | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no view option $2"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 2
  r=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "View": ' | sed -E 's/.*"View": //'); [ "$r" = "$2" ] || { echo "ERR view now '$r'"; return 1; }
  mjs 'window.__dlg="Configure field: ";window.__btn="Save"' >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 4; echo "EMBED $1 -> $2"; }
# ve_clear : remove every field from the open view (view only)
ve_clear(){ local ref n; for n in $(seq 1 15); do asframe
  ref=$("$B" snapshot 2>&1 | sed -n '/heading\] "Fields"/,/"Add to Fields"/p' | grep -E '\[button\] "Remove"' | head -1 | grep -oE "@e[0-9]+"); [ -z "$ref" ] && break
  "$B" click "$ref" >/dev/null 2>&1; sleep 2; done; echo "CLEARED (left: $(ve_names | tr '\n' ';'))"; }
# --- list-script based helpers (work in case-type and data-object views) ---
vl_names(){ asframe; mjs 'window.__cfg=0;window.__sect="Fields"' >/dev/null; "$B" eval $J/as_flist.js 2>&1 | tail -1 | python3 -c 'import json,sys
t=sys.stdin.read().strip()
try:
  for n in json.loads(t): print(n)
except Exception: print("ERR "+t)'; }
vl_idx(){ vl_names | awk -v L="$1" 'index($0,L)==1{print NR; exit}'; }
vl_open(){ local i; i=$(vl_idx "$1"); [ -n "$i" ] || { echo "ERR '$1' not in Fields"; return 1; }; asframe
  mjs "window.__cfg=$i;window.__act='Configure';window.__sect='Fields'" >/dev/null; "$B" eval $J/as_flist.js 2>&1 | tail -1 | grep -q '^clicked' || { echo "ERR open $1"; return 1; }; sleep 3; cfg_wait; }
# cfg_wait : wait (≤ 30 s) until a "Configure field:" dialog is shown and no "Loading configure dialog" spinner remains
cfg_wait(){ local k; for k in $(seq 1 15); do asframe; [ "$(mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const t=document.body.innerText;return !/Loading configure dialog/.test(t)&&all.some(e=>e.tagName==="SELECT"&&e.id==="propertypanel-disabled"||(e.textContent||"").startsWith("Configure field:")&&vis(e))})()')" = true ] && { sleep 1; return 0; }; sleep 2; done; echo "WARN cfg_wait timeout"; return 0; }
vl_fsave(){ mjs 'window.__dlg="Configure field: ";window.__btn="Save"' >/dev/null; [ "$("$B" eval $J/as_sbtn.js 2>&1 | tail -1)" = marked ] || { echo "ERR field Save"; return 1; }; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 4; }
vl_cancel(){ mjs 'window.__dlg="Configure field: ";window.__btn="Cancel"' >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 2; }
# vl_required "<label>" [display] [helper]
vl_required(){ local ref; vl_open "$1" || return 1
  ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Required"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no Required ($1)"; vl_cancel; return 1; }
  "$B" select "$ref" "Always" >/dev/null 2>&1; sleep 1
  [ -n "$2" ] && { ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Display as"' | grep -oE "@e[0-9]+" | head -1); "$B" select "$ref" "$2" >/dev/null 2>&1 || echo "WARN display $2"; sleep 1; }
  [ -n "$3" ] && { ref=$("$B" snapshot -i 2>&1 | grep -E 'textbox\] "Helper text"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; "$B" press Meta+A >/dev/null; "$B" type "$3" >/dev/null; sleep 1; }
  vl_fsave && echo "REQUIRED $1${2:+ ($2)}"; }
vl_embed(){ local ref r; vl_open "$1" || return 1
  mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);all.forEach(e=>e.getAttribute&&e.getAttribute("data-pick")=="viewcb"&&e.removeAttribute("data-pick"));const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const cb=all.find(e=>e.tagName=="INPUT"&&e.getAttribute("role")=="combobox"&&vis(e)&&e.value);if(!cb)return "nocb";cb.setAttribute("data-pick","viewcb");return "ok"})()' | grep -q ok || { echo "ERR no View combobox"; vl_cancel; return 1; }
  "$B" click '[data-pick="viewcb"]' >/dev/null 2>&1; "$B" press Meta+A >/dev/null; "$B" type "$2" >/dev/null; sleep 3
  ref=$("$B" snapshot -i 2>&1 | grep -F "option] \"$2\"" | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no view option $2"; vl_cancel; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 2
  r=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "View": ' | sed -E 's/.*"View": //'); [ "$r" = "$2" ] || { echo "ERR view now '$r'"; vl_cancel; return 1; }
  vl_fsave && echo "EMBED $1 -> $2"; }
# vl_state : Required/Display of every field (opens + cancels each)
vl_state(){ local n i r; n=$(vl_names | wc -l | tr -d ' ')
  for i in $(seq 1 "$n"); do asframe; mjs "window.__cfg=$i;window.__act='Configure';window.__sect='Fields'" >/dev/null; "$B" eval $J/as_flist.js >/dev/null; sleep 4
    r=$("$B" snapshot 2>&1 | grep -A6 -E 'combobox\] "(Required|Display as|View)"' | grep -E 'combobox|\[selected\]' | sed -E 's/.*combobox\] "([^"]+)"(: (.*))?.*/\1:\3/; s/.*option\] "([^"]+)" \[selected\].*/\1/' | tr '\n' ' ')
    echo "  #$i $(vl_names | sed -n "${i}p") => $r"; vl_cancel; done; }
# vl_group "<heading>" "<field>"... : create a field group (if missing) and add fields into it (multi-select, one Add).
vl_group(){ local h="$1" ref f; shift; asframe
  if ! "$B" snapshot 2>&1 | grep -qF "text]: $h Field group"; then
    ref=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Add to Fields"' | grep -oE "@e[0-9]+" | tail -1); "$B" click "$ref" >/dev/null 2>&1; sleep 3
    ref=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Create Field Group"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$ref" >/dev/null 2>&1; sleep 4
    mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);all.forEach(e=>e.getAttribute&&e.getAttribute("data-pick")=="fgh"&&e.removeAttribute("data-pick"));const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const d=all.find(e=>e.getAttribute&&e.getAttribute("role")=="dialog"&&vis(e)&&/New field group/.test(e.textContent));const i=d&&[...d.querySelectorAll("input[type=text],input:not([type])")].find(vis);if(!i)return "noinput";i.setAttribute("data-pick","fgh");return "ok"})()' >/dev/null
    "$B" click '[data-pick="fgh"]' >/dev/null 2>&1; "$B" type "$h" >/dev/null; "$B" press Tab >/dev/null; sleep 2
    ref=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Submit"' | grep -v disabled | grep -oE "@e[0-9]+" | tail -1); "$B" click "$ref" >/dev/null 2>&1; sleep 5
    "$B" snapshot 2>&1 | grep -qF "text]: $h Field group" || { echo "ERR group $h not created"; return 1; }; fi
  ref=$("$B" snapshot 2>&1 | awk -v H="$h" 'index($0,"text]: " H " Field group"){f=1;next} f&&/\[button\] "Add"/{match($0,/@e[0-9]+/);print substr($0,RSTART,RLENGTH);exit}')
  "$B" click "$ref" >/dev/null 2>&1; sleep 3
  ref=$("$B" snapshot -i 2>&1 | grep -E 'option\] "Fields collapsed' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] && { "$B" click "$ref" >/dev/null 2>&1; sleep 3; }
  for f in "$@"; do ref=$("$B" snapshot -i 2>&1 | grep -F "option] \"$f\"" | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no option $f"; continue; }; "$B" click "$ref" >/dev/null 2>&1; sleep 1; done
  js_add_n >/dev/null; sleep 4; echo "GROUP $h: $*"; }
# vl_gadd "<group heading>" "<field label>" : add one field into a field group via its + and the picker filter.
vl_gadd(){ local ref; asframe; mjs "window.__row=$(printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))');window.__btn='Add'" >/dev/null
  "$B" eval $J/as_grpbtn.js 2>&1 | tail -1 | grep -q '^clicked' || { echo "ERR group + $1"; return 1; }; sleep 3
  ref=$("$B" snapshot -i 2>&1 | grep -E 'option\] "Fields collapsed' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] && { "$B" click "$ref" >/dev/null 2>&1; sleep 3; }
  ref=$("$B" snapshot -i 2>&1 | grep -E 'searchbox' | grep -oE "@e[0-9]+" | tail -1); [ -n "$ref" ] && { "$B" click "$ref" >/dev/null 2>&1; "$B" type "$2" >/dev/null; sleep 3; }
  ref=$("$B" snapshot -i 2>&1 | grep -F "option] \"$2\"" | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no option '$2'"; "$B" press Escape >/dev/null 2>&1; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 1
  js_add_n >/dev/null; sleep 4; echo "IN $1: $2"; }
# vg_required "<label>" [display] : Required Always (+ display) on a field anywhere in the panel (works inside field groups).
vg_required(){ local ref; asframe; mjs "window.__row=$(printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))');window.__btn='Configure'" >/dev/null
  "$B" eval $J/as_grpbtn.js 2>&1 | tail -1 | grep -q '^clicked' || { echo "ERR configure $1"; return 1; }; sleep 4
  ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Required"' | grep -oE "@e[0-9]+" | head -1); [ -n "$ref" ] || { echo "ERR no Required ($1)"; vl_cancel; return 1; }
  "$B" select "$ref" "Always" >/dev/null 2>&1; sleep 1
  [ -n "$2" ] && { ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Display as"' | grep -oE "@e[0-9]+" | head -1); "$B" select "$ref" "$2" >/dev/null 2>&1 || echo "WARN display"; sleep 1; }
  vl_fsave && echo "REQUIRED $1${2:+ ($2)}"; }
# vg_disabled "<label>" : Disabled = Always on a field anywhere in the panel (works inside field groups). Re-read with vg_disval.
vg_disabled(){ local r; asframe; mjs "window.__row=$(printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))');window.__btn='Configure'" >/dev/null
  "$B" eval $J/as_grpbtn.js 2>&1 | tail -1 | grep -q '^clicked' || { echo "ERR configure $1"; return 1; }; sleep 4; asframe
  r=$(mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const s=all.find(e=>e.tagName==="SELECT"&&e.id==="propertypanel-disabled");if(!s)return "nosel";const o=[...s.options].find(x=>x.text==="Always");s.value=o.value;s.dispatchEvent(new Event("input",{bubbles:true,composed:true}));s.dispatchEvent(new Event("change",{bubbles:true,composed:true}));return s.options[s.selectedIndex].text})()')
  [ "$r" = Always ] || { echo "ERR disabled select ($1): $r"; vl_cancel; return 1; }
  sleep 1; vl_fsave && echo "DISABLED $1"; }
# vg_state "<label>"... : READ-ONLY Disabled / Required / Display of fields anywhere in the panel (opens Configure, cancels).
vg_state(){ local l r; for l in "$@"; do asframe; mjs "window.__row=$(printf %s "$l" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))');window.__btn='Configure'" >/dev/null
  "$B" eval $J/as_grpbtn.js 2>&1 | tail -1 | grep -q '^clicked' || { echo "  $l => NOT FOUND"; continue; }; sleep 4; asframe
  r=$(mjs '(()=>{const all=[];const walk=r=>{r.querySelectorAll("*").forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const t=s=>s?s.options[s.selectedIndex].text:"-";const d=all.find(e=>e.tagName==="SELECT"&&e.id==="propertypanel-disabled");const sel=all.filter(e=>e.tagName==="SELECT"&&vis(e));const lab=e=>{const l=e.id&&all.find(x=>x.tagName==="LABEL"&&x.htmlFor===e.id);return l?l.textContent.trim():e.id};return "Disabled="+t(d)+" "+sel.filter(e=>e!==d).map(e=>lab(e)+"="+t(e)).join(" ")})()')
  echo "  $l => $r"; vl_cancel; done; }
hdr_save(){ asframe; mjs '(()=>{const b=[...document.querySelectorAll("button")].filter(x=>x.offsetParent&&x.innerText.trim()=="Save"&&x.getBoundingClientRect().top<130);if(b.length!=1)return "ERR save x"+b.length;b[0].click();return "saved"})()'; sleep 8; }

# pega_tab : make the Pega Dev/App Studio tab active (tab ids change per session; Run windows and portal tabs are skipped).
pega_tab(){ local id h="${PEGA_HOST:?set PEGA_HOST (config/pega.env)}"; if [ -n "${PEGA_TAB:-}" ]; then if [ -n "$h" ] && ! "$B" tabs 2>&1 | grep -E "\[${PEGA_TAB}\]" | grep -qF "$h"; then echo "ERR PEGA_TAB $PEGA_TAB is not on host $h" >&2; return 1; fi; "$B" tab "$PEGA_TAB" >/dev/null && "$B" frame main >/dev/null; return; fi; id=$("$B" tabs 2>&1 | grep -E 'Pega (Dev|App) Studio' | grep -F "${h:-Pega}" | head -1 | grep -oE '\[[0-9]+\]' | tr -d '[]'); [ -n "$id" ] || { echo "ERR no Pega Dev/App Studio tab on host ${h:-any}" >&2; return 1; }; "$B" tab "$id" >/dev/null; "$B" frame main >/dev/null; }

# ve_colset "<column label>" ID=Text … : open a table column's gear in the open Edit field panel (JS click, shadow DOM),
# set selects by id (e.g. propertypanel-disabled=Always propertypanel-required=Always propertypanel-componentType=Dropdown), Save. (2026-11-05)
ve_colset(){ local L="$1"; shift; asframe
  mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const lbl=all.find(e=>e.childElementCount==0&&(e.textContent||'').trim()=='$L'&&e.getBoundingClientRect().x>550&&e.getBoundingClientRect().width>0);if(!lbl)return 'nolbl';const y=lbl.getBoundingClientRect().y;const b=all.find(e=>e.tagName=='BUTTON'&&/Configure/.test(e.getAttribute('aria-label')||'')&&Math.abs(e.getBoundingClientRect().y-y)<25&&e.getBoundingClientRect().width>0);if(!b)return 'nogear';b.click();return 'gear'})()" | grep -q gear || { echo "ERR gear $L"; return 1; }; sleep 4; asframe
  local kv; for kv in "$@"; do mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const s=all.find(e=>e.tagName=='SELECT'&&e.id=='${kv%%=*}'&&e.getBoundingClientRect().width>0);if(!s)return 'nosel ${kv%%=*}';const o=[...s.options].find(o=>o.text.trim()=='${kv#*=}');if(!o)return 'noopt ${kv}';s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return '${kv%%=*}='+s.options[s.selectedIndex].text})()"; done
  sleep 1; mjs "window.__dlg='Configure field: ';window.__btn='Save'" >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null 2>&1; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 4; echo "COLSET $L"; }

# ==== App Studio view-editor table helpers (moved from views/MyApp2-views.sh, proven 2026-11-07/08 on MyApp2 V21–V39) ====
# Use after ve_open_step (with 'last' when the process has the step's name) and, for column helpers, inside the list field's
# Edit field panel (click the list field NAME). One Add per column keeps the column order; a multi-select Add does not.
# rm_row "<label>"  remove a Fields row (exact text, or list item starting with label; "..." = errored field)
# ro_table / ed_table "<list field>" "<col>"…   read-only / editable table with these columns (removes the default "Primary fields")
# cond "Allow adding|Allow editing|Allow deleting|Allow row re-ordering" Never|Always   table Conditions
# coldis / colreq "<column>"   column gear → Disabled / Required = Always;   table_editmode "Table rows"|"Modal"
rm_row(){ asframe; mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};let t=all.find(e=>vis(e)&&e.childElementCount==0&&(e.textContent||'').trim()=='$1');if(!t){const L=all.filter(e=>vis(e)&&(e.tagName=='LI'||e.getAttribute&&e.getAttribute('role')=='listitem')&&(e.textContent||'').replace(/\\s+/g,' ').trim().startsWith('$1')&&[...e.querySelectorAll('button')].some(b=>/Remove/i.test(b.getAttribute('aria-label')||b.title||'')));t=L[L.length-1];}if(!t)return 'none';let li=t;while(li&&!(li.tagName=='LI'||li.getAttribute&&li.getAttribute('role')=='listitem'))li=li.parentElement||li.getRootNode().host;const b=li&&[...li.querySelectorAll('button')].find(b=>/Remove/i.test(b.getAttribute('aria-label')||b.title||b.textContent));if(!b)return 'nobtn';b.setAttribute('data-pick','rm');return 'ok'})()" | grep -q ok && { "$B" click '[data-pick="rm"]' >/dev/null 2>&1; sleep 3; echo "REMOVED row '$1'"; }; }
pick_open(){ local r; r=$(mjs "(()=>{const L='$1';const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);all.forEach(e=>e.getAttribute&&e.getAttribute('data-pick')=='vpopt'&&e.removeAttribute('data-pick'));const o=all.find(e=>e.getAttribute&&e.getAttribute('role')=='option'&&e.getBoundingClientRect().height>0&&((e.getAttribute('aria-label')||'').trim()==L||(e.getAttribute('aria-label')||'').startsWith(L+' collapsed')));if(!o)return 'none';o.setAttribute('data-pick','vpopt');o.scrollIntoView({block:'center'});return 'ok'})()"); [ "$r" = ok ] || { echo "WARN no column option $1"; return 1; }; "$B" click '[data-pick="vpopt"]' >/dev/null 2>&1; sleep 2; }   # open column picker: select by aria-label (click order = column order)
rmcol(){ mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);document.querySelectorAll('[data-pick]').forEach(e=>e.removeAttribute('data-pick'));const vis=e=>{const r=e.getBoundingClientRect();return r.width>0&&r.height>0};const t=all.find(e=>vis(e)&&e.childElementCount==0&&(e.textContent||'').trim()=='$1'&&e.getBoundingClientRect().x>550);if(!t)return 'none';let li=t;while(li&&!(li.tagName=='LI'||li.getAttribute&&li.getAttribute('role')=='listitem'))li=li.parentElement||li.getRootNode().host;const b=li&&[...li.querySelectorAll('button')].find(b=>/Remove|Delete/i.test(b.getAttribute('aria-label')||b.title||b.textContent));if(!b)return 'nobtn';b.setAttribute('data-pick','rm');return 'ok'})()" | grep -q ok && { "$B" click '[data-pick="rm"]' >/dev/null 2>&1; sleep 3; echo "rmcol $1"; }; }   # remove a column in the open Edit field panel
ro_table(){ local FIELD="$1"; shift   # list field FIELD → read-only table with the given columns (V06 recipe)
  asframe; local ref; ref=$("$B" snapshot -i 2>&1 | grep -F "[button] \"$FIELD\"" | grep -oE "@e[0-9]+" | head -1); [ -z "$ref" ] && { echo "ERR no field button $FIELD"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 5; asframe
  ref=$("$B" snapshot -i 2>&1 | grep -E 'combobox\] "Mode"' | grep -oE "@e[0-9]+" | head -1); "$B" select "$ref" "Read-only" >/dev/null 2>&1; sleep 4; asframe
  local o; for o in "$@"; do   # one Add per column: a multi-select add does NOT keep click order (V26, 2026-11-07)
    ref=$("$B" snapshot -i 2>&1 | grep -F '[button] "Add to Columns"' | grep -oE "@e[0-9]+" | tail -1); "$B" click "$ref" >/dev/null 2>&1; sleep 4
    pick_open "$o" && { js_add_n >/dev/null; sleep 4; }; done
  rm_row "Primary fields" >/dev/null
  echo "columns($FIELD): $(ve_cols)"; }
ed_table(){ local FIELD="$1"; shift   # list field FIELD → editable table (default mode) with the given columns
  asframe; local ref; ref=$("$B" snapshot -i 2>&1 | grep -F "[button] \"$FIELD\"" | grep -oE "@e[0-9]+" | head -1); [ -z "$ref" ] && { echo "ERR no field button $FIELD"; return 1; }
  "$B" click "$ref" >/dev/null 2>&1; sleep 5; asframe
  local o; for o in "$@"; do   # one Add per column: a multi-select add does NOT keep click order (V26, 2026-11-07)
    ref=$("$B" snapshot -i 2>&1 | grep -F '[button] "Add to Columns"' | grep -oE "@e[0-9]+" | tail -1); "$B" click "$ref" >/dev/null 2>&1; sleep 4
    pick_open "$o" && { js_add_n >/dev/null; sleep 4; }; done
  rm_row "Primary fields" >/dev/null
  echo "columns($FIELD, editable): $(ve_cols)"; }
cond(){ mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const lab=all.find(e=>e.childElementCount==0&&(e.textContent||'').trim()=='$1'&&e.getBoundingClientRect().height>0);let c=lab,s=null;for(let i=0;i<6&&c&&!s;i++){c=c.parentElement||c.getRootNode().host;s=c&&c.querySelector&&c.querySelector('select')}if(!s)return 'nosel';const o=[...s.options].find(o=>o.text=='$2');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return '$1='+s.options[s.selectedIndex].text})()"; sleep 2; }   # table Conditions select (Allow adding/editing/deleting/row re-ordering)
coldis(){ local L="$1"   # table column gear → Disabled = Always → Save (verified 2026-11-07 on V30)
  mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const lbl=all.find(e=>e.childElementCount==0&&(e.textContent||'').trim()=='$L'&&e.getBoundingClientRect().x>550&&e.getBoundingClientRect().width>0);if(!lbl)return 'nolbl';const y=lbl.getBoundingClientRect().y;const b=all.find(e=>e.tagName=='BUTTON'&&/Configure/.test(e.getAttribute('aria-label')||'')&&Math.abs(e.getBoundingClientRect().y-y)<25&&e.getBoundingClientRect().width>0);if(!b)return 'nogear';b.click();return 'gear'})()" | grep -q gear || { echo "ERR gear $L"; return 1; }; sleep 4; asframe
  mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const labs=all.filter(e=>e.childElementCount==0&&(e.textContent||'').trim()=='Disabled'&&e.getBoundingClientRect().height>0);const lab=labs[labs.length-1];let c=lab,s=null;for(let i=0;i<6&&c&&!s;i++){c=c.parentElement||c.getRootNode().host;s=c&&c.querySelector&&c.querySelector('select')}if(!s)return 'nosel';const o=[...s.options].find(o=>o.text=='Always');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'Disabled='+s.options[s.selectedIndex].text})()" >/dev/null
  sleep 1; mjs "window.__dlg='Configure field: ';window.__btn='Save'" >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null 2>&1; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 4; echo "col $L disabled"; }
colreq(){ local L="$1"   # table column gear → Required = Always → Save (verified 2026-11-08 on V21)
  mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const lbl=all.find(e=>e.childElementCount==0&&(e.textContent||'').trim()=='$L'&&e.getBoundingClientRect().x>550&&e.getBoundingClientRect().width>0);if(!lbl)return 'nolbl';const y=lbl.getBoundingClientRect().y;const b=all.find(e=>e.tagName=='BUTTON'&&/Configure/.test(e.getAttribute('aria-label')||'')&&Math.abs(e.getBoundingClientRect().y-y)<25&&e.getBoundingClientRect().width>0);if(!b)return 'nogear';b.click();return 'gear'})()" | grep -q gear || { echo "ERR gear $L"; return 1; }; sleep 4; asframe
  mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const labs=all.filter(e=>e.childElementCount==0&&(e.textContent||'').trim()=='Required'&&e.getBoundingClientRect().height>0);const lab=labs[labs.length-1];let c=lab,s=null;for(let i=0;i<6&&c&&!s;i++){c=c.parentElement||c.getRootNode().host;s=c&&c.querySelector&&c.querySelector('select')}if(!s)return 'nosel';const o=[...s.options].find(o=>o.text=='Always');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'Required='+s.options[s.selectedIndex].text})()" >/dev/null
  sleep 1; mjs "window.__dlg='Configure field: ';window.__btn='Save'" >/dev/null; "$B" eval $J/as_sbtn.js >/dev/null 2>&1; "$B" click '[data-pick="sbtn"]' >/dev/null 2>&1; sleep 4; echo "col $L required"; }
table_editmode(){ mjs "(()=>{const all=[];const walk=r=>{r.querySelectorAll('*').forEach(e=>{all.push(e);if(e.shadowRoot)walk(e.shadowRoot)})};walk(document);const s=all.find(e=>e.tagName=='SELECT'&&[...e.options].some(o=>o.text=='Table rows')&&e.getBoundingClientRect().width>0);if(!s)return 'nosel';const o=[...s.options].find(o=>o.text=='${1:-Table rows}');s.value=o.value;s.dispatchEvent(new Event('change',{bubbles:true}));return 'editmode='+s.options[s.selectedIndex].text})()"; sleep 3; }   # open Edit field panel of a list: Modal | Table rows (Required on pre-added rows is enforced only with Table rows)
