#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_delete_checked.sh MODE KEY ID CLASSRE [REASON] — USER-APPROVED deletes only (2026-11-07, MyApp2 wizard orphans).
# Opens ONE rule/data instance, asserts the form header shows "ID: <ID>" and matches CLASSRE (regex on the header text), then
# clicks Delete and confirms the in-page modal (fills pyDeleteMemo if shown). Prints DONE / ERR. Close All runs first (forms must not be dirty).
#   MODE search : KEY = Dev Studio search text; opens the first result link whose text == $LINK (env, default = ID)
#   MODE data   : KEY = data class (e.g. Data-Admin-Security-AuthenticationProfile); opens instance ID via openRuleByClassAndName
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh" >/dev/null 2>&1; DSF_SKILL="${DSF_SKILL:-$(cd "$(dirname "$0")" && pwd)}"
MODE="$1"; KEY="$2"; ID="$3"; CLRE="$4"; REASON="${5:-Approved cleanup (user said yes to this item)}"
closeall(){ pega_tab >/dev/null; devframe; "$B" js '(()=>{const a=document.querySelector("a[title=\"Currently open\"]");if(a)a.click();return 1})()' >/dev/null; sleep 2; "$B" js '(()=>{const m=[...document.querySelectorAll("[role=menuitem],a,span")].find(x=>x.getBoundingClientRect().height>0&&x.innerText&&x.innerText.trim()=="Close All");if(m)m.click();return 1})()' >/dev/null; sleep 3; }
pega_tab >/dev/null || exit 1; devframe
dirty=$("$B" js '(()=>{const o=[];document.querySelectorAll("iframe").forEach(f=>{try{if(f.contentWindow.pega.u.d.isFormDirty(true))o.push(f.name)}catch(e){}});return o.join(",")})()' | tail -1)
[ -n "$dirty" ] && { echo "ERR dirty forms open ($dirty) – not closing them"; exit 1; }
closeall
case "$MODE" in
  search) bash "$DSF_SKILL/ds_search_list.sh" "$KEY" >/dev/null 2>&1; devframe; L="${LINK:-$ID}"
          r=$("$B" js "(()=>{const a=[...document.querySelectorAll('tr a')].filter(a=>a.offsetParent&&a.innerText.trim()=='$L');if(!a.length)return 'nf';a[${IDX:-0}].click();return 'ok'})()" | tail -1);;
  data)   r=$("$B" js "(()=>{pega.desktop.openRuleByClassAndName('$ID','$KEY');return 'ok'})()" | tail -1);;
esac
[ "$r" = ok ] || { echo "ERR open $ID ($r)"; exit 1; }; sleep 9; devframe
F=$("$B" js "(()=>{const f=[...document.querySelectorAll('iframe')].filter(f=>/PegaGadget\\d+Ifr/.test(f.name)).find(f=>{try{const t=f.contentDocument.body.innerText.replace(/\\s+/g,' ');return new RegExp('ID: ?(\\\\S+ • )?$ID( |\$)').test(t)&&new RegExp('$CLRE').test(t)}catch(e){return false}});return f?f.name:'nf'})()" | tail -1)
[ "$F" = nf ] && { echo "ERR header check failed for $ID / $CLRE – nothing deleted"; exit 1; }
"$B" frame --name "$F" >/dev/null
H=$("$B" js '(()=>{const m=document.body.innerText.replace(/\s+/g," ").match(/Edit\s*[^:]{3,40}: ?\S+.{0,90}?RS: ?\S+/);return m?m[0]:"?"})()' | tail -1)
d=$("$B" snapshot -i 2>&1 | grep -E '\[button\] "Delete"' | grep -oE "@e[0-9]+" | head -1); [ -z "$d" ] && { echo "ERR no Delete button :: $H"; exit 1; }
"$B" click "$d" >/dev/null; sleep 3
if "$B" js 'document.querySelector("[name$=pyDeleteMemo]")&&document.querySelector("[name$=pyDeleteMemo]").offsetParent?1:0' | tail -1 | grep -q 1; then
  "$B" click '[name$="pyDeleteMemo"]' >/dev/null; "$B" press "Meta+a" >/dev/null; "$B" type "$REASON" >/dev/null; "$B" press Tab >/dev/null; sleep 1; fi
ok=$("$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();if(!m)return "nomodal";const b=[...m.querySelectorAll("button")].find(x=>/^(Delete|OK|Yes|Submit)$/i.test((x.innerText||"").trim()));if(b){b.click();return 1}return "nobutton:"+m.innerText.replace(/\s+/g," ").slice(0,120)})()' | tail -1)
[ "$ok" = "1" ] || { devframe; ok=$("$B" js '(()=>{const m=[...document.querySelectorAll("[role=dialog]")].filter(x=>x.offsetParent).pop();if(!m)return "nomodal";const b=[...m.querySelectorAll("button")].find(x=>/^(Delete|OK|Yes|Submit)$/i.test((x.innerText||"").trim()));if(b){b.click();return 1}return "nobutton"})()' | tail -1); }
[ "$ok" = "1" ] || { echo "ERR noconfirm ($ok) :: $H"; exit 1; }
sleep 6; echo "DONE $H"
