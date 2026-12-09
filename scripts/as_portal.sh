#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_portal.sh "Portal Name" "Description" "Keep create case types (comma, or -)" "Persona 1,Persona 2"
# App Studio › Channels › Portal tile › New portal (Work Portal type) › name/description › Submit;
# Create menu: remove every case type NOT in the keep list; Save; Configuration › Personas › + Add each persona (real click on
# a[role=menuitem]); Save. Prints the persona list read back from the page. Proven steps 2026-11-06 (Executive Portal, by hand-script).
# Read back afterwards: ds_xml.sh <PortalNoSpaces> "" Rule-Portal  and  $PEGA_KIT_TOOLS/ds_ag_read.sh MyApp:<Persona> (portal added, WebPortal stays first).
# Needs PEGA_TAB=<own tab>. Never edits pyHome or existing portals.
cd "${PEGA_WORKDIR:?source config/pega.env}"; . "$PEGA_KIT_TOOLS"/as-lib.sh >/dev/null 2>&1
NAME="$1"; DESC="$2"; KEEP="$3"; PERS="$4"; [ -z "$PERS" ] && { sed -n 2,3p "$0"; exit 2; }
pega_tab >/dev/null; to_appstudio >/dev/null 2>&1; sleep 8
fr(){ if [ -n "${PORTAL_MAIN:-}" ]; then "$B" frame main >/dev/null; else asframe; fi; }   # 2026-11-09: App Studio content now in pxExpress (asframe); PORTAL_MAIN=1 = old main-frame layout
SW='const walk=(r,fn)=>{fn(r);r.querySelectorAll("*").forEach(x=>x.shadowRoot&&walk(x.shadowRoot,fn))};'
pick(){ fr; "$B" js "(()=>{$SW let p=null;walk(document,r=>r.querySelectorAll('$1').forEach(e=>{const b=e.getBoundingClientRect();if(b.height>0&&($2))p=p||e}));if(!p)return 'nf';p.setAttribute('data-pick','$3');return 'ok'})()" | tail -1; }
rclick(){ "$B" click "[data-pick=\"$1\"]" >/dev/null 2>&1; }
save(){ r=$(pick button 'e.innerText.trim()=="Save"&&b.y<80' hdrsave); [ "$r" = ok ] || { echo "ERR no Save"; exit 1; }; rclick hdrsave; sleep 10; }
# 1. Channels › Portal tile
asframe; mjs '(()=>{const a=[...document.querySelectorAll("a,button")].find(x=>x.offsetParent&&x.innerText.trim()=="Channels");a.click();return 1})()' >/dev/null; sleep 8
asframe; mjs '(()=>{const t=[...document.querySelectorAll("a,button,div")].filter(e=>e.getBoundingClientRect().height>0&&e.innerText.trim()=="Portal"&&e.getBoundingClientRect().y<300);t.sort((a,b)=>a.getBoundingClientRect().height-b.getBoundingClientRect().height);(t[0].closest("a,button,[role=button]")||t[0]).setAttribute("data-pick","portaltile");return 1})()' >/dev/null
fr; rclick portaltile; sleep 6
# 2. name + description (verified focus) › Submit
"$B" js 'window.__tag="INPUT";window.__y0=-1;window.__y1=1e6;window.__ph="Enter a name";1' >/dev/null; r=$("$B" eval "$J"/as_focus.js 2>&1 | tail -1); [ "$r" = focused ] || { echo "ERR name focus: $r"; exit 1; }; "$B" type "$NAME" >/dev/null
"$B" js 'window.__tag="TEXTAREA";window.__y0=180;window.__y1=320;window.__ph="";1' >/dev/null; r=$("$B" eval "$J"/as_focus.js 2>&1 | tail -1); [ "$r" = focused ] && "$B" type "$DESC" >/dev/null
r=$(pick button 'e.innerText.trim()=="Submit"' npsubmit); [ "$r" = ok ] || { echo "ERR no Submit"; exit 1; }; rclick npsubmit; sleep 12
# 3. Create menu: remove case types not kept
IFS=',' read -r -a _cts <<< "${PEGA_CASE_TYPES:?export PEGA_CASE_TYPES = comma list of the application case types in the Create menu}"; for ct in "${_cts[@]}"; do
  case ",$KEEP," in *",$ct,"*) continue;; esac
  fr; r=$("$B" js "(()=>{$SW let pk=null;walk(document,r=>r.querySelectorAll('button,a').forEach(e=>{const b=e.getBoundingClientRect();if(b.height>0&&/Remove/.test((e.getAttribute('aria-label')||'')+(e.title||''))){let p=e;for(let i=0;i<5&&p;i++){p=p.parentElement;if(p&&(p.innerText||'').trim()==='$ct'){pk=e;break}}}}));if(!pk)return 'nf';pk.setAttribute('data-pick','cdel');return 'ok'})()" | tail -1)
  [ "$r" = ok ] && { rclick cdel; sleep 2; echo "create menu: removed $ct"; }; done
save
# 4. Configuration › Personas
r=$(pick 'a,[role=tab],button' '(e.innerText||"").trim()=="Configuration"' cfgtab); rclick cfgtab; sleep 4
IFS=',' read -r -a _parts_P <<< "$PERS"; for P in "${_parts_P[@]}"; do
  r=$(pick 'a,button' '/^\+?\s*Add$/.test((e.innerText||"").trim())' addp); [ "$r" = ok ] || { echo "ERR no + Add"; exit 1; }; rclick addp; sleep 3
  "$B" click "a[role=menuitem]:has-text(\"$P\")" >/dev/null 2>&1 || { echo "ERR persona $P not in list"; exit 1; }; sleep 3; done
save
fr; mjs "window.__from='Personas who have access';window.__len=200;1" >/dev/null; echo "PORTAL $NAME :: $("$B" eval "$J"/as_deeptext.js 2>&1 | tail -1 | cut -c1-200)"
