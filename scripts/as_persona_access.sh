#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_persona_access.sh "<Persona>" "Data Objects|Case Types" '<Row>=<json set>' ['<Row>=<json set>' ...]
# App Studio › Users › User management › <Persona> › Access › <tab>: for each row open the gear ("Configure access"),
# set checkboxes from the JSON ({"Modify":true,"Delete":false}), Submit; then Save once and print the row texts.
# Writes AROs into the persona's managed role MyApp:<Persona>Managed (proven 2026-11-06: Reviewer › Asset › Modify →
# ARO MyOrg-MyApp-Data-Asset Write instances 5). Read back in Dev Studio on the role's Access Class grid.
# Needs PEGA_TAB=<own tab>. Proven App Studio '25 (25.1.4).
cd "${PEGA_WORKDIR:?source config/pega.env}"; . "$PEGA_KIT_TOOLS"/as-lib.sh >/dev/null 2>&1
P="$1"; TABN="$2"; shift 2
pega_tab >/dev/null 2>&1; to_appstudio || exit 1
D=$KIT_ROOT/scripts/deep.sh
txt(){ "$B" frame main >/dev/null; mjs "window.__from='$1';window.__len=${2:-3000};1" >/dev/null; "$B" eval "$J"/as_deeptext.js 2>&1 | tail -1; }
# Users flyout (JS click) › "User management" needs a REAL click (a JS click does nothing, also from a persona page).
asframe; mjs '(()=>{const a=[...document.querySelectorAll("a")].find(x=>x.offsetParent&&x.innerText.trim()=="Users");a.click();return 1})()' >/dev/null; sleep 3
"$B" click 'a:visible:text-is("User management")' >/dev/null 2>&1 || { echo "ERR User management link"; exit 1; }; sleep 9
asframe; r=$(mjs "(()=>{const a=[...document.querySelectorAll('a')].filter(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=='$P');if(!a.length)return 'nopersona';a[0].click();return 'ok'})()")
[ "$r" = ok ] || { echo "ERR persona $P: $r"; exit 1; }; sleep 8
txt "" 400 | grep -q "Persona" || true
"$B" frame main >/dev/null; "$B" click "a.menu-item-anchor[role=menuitem]:has-text(\"$TABN\")" >/dev/null 2>&1 || { echo "ERR tab $TABN"; exit 1; }; sleep 5
txt "Manage access" 120 | grep -q "for '$P' persona" || { echo "ERR not on $P / $TABN: $(txt 'Manage access' 120)"; exit 1; }
for spec in "$@"; do ROW="${spec%%=*}"; SET="${spec#*=}"
  "$B" frame main >/dev/null; mjs "window.__row='$ROW';1" >/dev/null; for k in 1 2 3 4 5 6; do g=$("$B" eval "$J"/as_accgear.js 2>&1 | tail -1); case "$g" in norow*) sleep 2;; *) break;; esac; done
  case "$g" in ok*) ;; *) echo "ERR gear $ROW: $g"; exit 1;; esac; sleep 3
  txt "Configure access to" 60 | grep -q "Configure access to '$ROW'" || { echo "ERR dialog for $ROW not open"; exit 1; }
  mjs "window.__set=$SET;1" >/dev/null; c=$("$B" eval "$J"/as_acccb.js 2>&1 | tail -1); echo "$ROW: $c"
  bash "$D" "$PEGA_TAB" click "Submit" >/dev/null; sleep 3
done
bash "$D" "$PEGA_TAB" click "Save" >/dev/null; sleep 7
T=$(txt "Manage access" 8000)
for spec in "$@"; do ROW="${spec%%=*}"; printf '%s' "$T" | python3 -I -c '
import sys; row=sys.argv[1]; t=[x.strip() for x in sys.stdin.read().split("|")]
ACC={"Open","Run reports","Modify","Delete","View audit history",","}
i=t.index(row) if row in t else -1
if i<0: print("AFTER", row, "= row not found")
else:
  a=[];j=i+1
  while j<len(t) and t[j] in ACC: a.append(t[j]) if t[j]!="," else None; j+=1
  print("AFTER", row, "=", ", ".join(a) or "(none)")' "$ROW"; done
