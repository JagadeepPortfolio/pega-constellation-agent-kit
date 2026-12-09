set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# delrule.sh "<pzInsKey>"  — user-approved (option 1) deletion of one Blueprint rule in Dev Studio:
# open rule, click Delete, confirm the in-page modal. Prints DONE/ERR line.
. "$(dirname "$0")/pega-lib.sh"; 
K="$1"
"$B" frame main >/dev/null; _devsub
"$B" js "pega.desktop.openRule('$K');1" >/dev/null; sleep 4
T1=$(echo "$K" | awk '{print $1}')
case "$T1" in RULE-DECLARE-PAGES|RULE-OBJ-CLASS|RULE-CLASSMETADATA|RULE-RULESET-NAME|RULE-DATAOBJECT|RULE-UI-INSIGHT) NAME=$(echo "$K" | awk '{print $2}'); CLS="";;
  *) NAME=$(echo "$K" | awk '{print $3}' | sed 's/!$//'); CLS=$(echo "$K" | awk '{print $2}');; esac
d=""; for i in $(seq 1 12); do
  "$B" frame main >/dev/null; _devsub
  for F in $("$B" eval "$S"/ifn.js | grep -oE 'PegaGadget[0-9]+Ifr' | sort -rV); do
    "$B" frame main >/dev/null; _devsub; "$B" frame --name "$F" >/dev/null 2>&1 || continue
    hit=$("$B" js "(()=>{const t=document.body?document.body.innerText.toUpperCase():'';if(/SNAPSHOT OF/.test(t))return 0;const esc=s=>s.replace(/[.*+?^\${}()|[\\]\\\\]/g,'\\\\$&');const idOk=new RegExp('ID:\\\\s*'+esc('$NAME'.toUpperCase())+'(\\\\s|$)').test(t);const clOk=new RegExp('CL:\\\\s*'+esc('$CLS')+'(\\\\s|$)').test(t);return (idOk&&('$CLS'===''||clOk))?1:0})()" 2>/dev/null | tail -1)
    [ "$hit" = "1" ] || continue
    d=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Delete"' | grep -oE "@e[0-9]+" | head -1); [ -n "$d" ] && break
  done
  [ -n "$d" ] && break; sleep 3; done
[ -z "$d" ] && { echo "ERR nodelete $K :: $("$B" js 'document.body.innerText.slice(0,120)' | tr '\n' ' ')"; exit 1; }
"$B" click "$d" >/dev/null; sleep 3
msg=$("$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();return m?m.innerText.replace(/\s+/g," ").slice(0,200):"nomodal"})()' | tail -1)
REASON="${2:-P2 data model reconciliation: Blueprint rule replaced or not in design}"
if "$B" js 'document.querySelector("[name$=pyDeleteMemo]")&&document.querySelector("[name$=pyDeleteMemo]").offsetParent?1:0' | tail -1 | grep -q 1; then
  "$B" click '[name$="pyDeleteMemo"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$REASON" >/dev/null; "$B" press Tab >/dev/null; sleep 1; fi
ok=$("$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();if(!m)return 0;const b=[...m.querySelectorAll("button")].find(x=>/^(Delete|OK|Yes|Submit)$/i.test((x.innerText||"").trim()));if(b){b.click();return 1}return 0})()' | tail -1)
[ "$ok" = "1" ] || { echo "ERR noconfirm $K :: $msg"; exit 1; }
sleep 5
left=$("$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();return m?m.innerText.replace(/\s+/g," ").slice(0,120):"closed"})()' 2>/dev/null | tail -1)
case "$left" in closed|"") echo "DONE $K";; *) echo "ERR stillopen $K :: $left";; esac
