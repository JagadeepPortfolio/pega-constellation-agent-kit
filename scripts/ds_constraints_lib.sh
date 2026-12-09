set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_constraints_lib.sh — helpers for a Dev Studio Constraints rule form (2026-11-07, MyApp2 ScoreRanges). Source after as-lib.sh; set CF=<gadget frame>.
# Row N: When <WL> <WOP> <WR>  ·  Require that <RL> <ROP> <RR>  ·  Else add message <MSG> to <TARGET>.  The When row is mandatory on the '25 form
# (When .X != "" → Require …). Operators are set via JS on the select (or typed if it is an input). Runtime-verified on a data object.
cn_go(){ devframe; "$B" frame --name "$CF" >/dev/null; }
cn_set(){ # NAME-SUFFIX VALUE : set an input/select whose name ends with SUFFIX (visible), focus-checked typing for inputs
  cn_go; local r; r=$("$B" js "(()=>{document.querySelectorAll('[data-pick=cn]').forEach(e=>e.removeAttribute('data-pick'));const e=[...document.querySelectorAll('input,select,textarea')].find(x=>x.offsetParent&&x.name&&x.name.endsWith('$1'));if(!e)return 'none';if(e.tagName=='SELECT'){const o=[...e.options].find(o=>o.text.trim()==='$2'||o.value==='$2');if(!o)return 'noopt';e.value=o.value;e.dispatchEvent(new Event('change',{bubbles:true}));return 'sel'}e.setAttribute('data-pick','cn');e.scrollIntoView({block:'center'});return 'inp'})()")
  case $r in sel) return 0;; inp) ;; *) echo "ERR $1: $r"; return 1;; esac
  "$B" click '[data-pick=cn]' >/dev/null 2>&1; [ "$("$B" js "document.activeElement&&document.activeElement.getAttribute('data-pick')")" = cn ] || { echo "ERR focus $1"; return 1; }
  "$B" press Meta+A >/dev/null; "$B" type "$2" >/dev/null; sleep 1; "$B" press Tab >/dev/null; sleep 1; }
cn_row(){ local N=$1 P='$ppyConstraintList$l'$1'$'
  cn_set "${P}ppyFunctionData\$ppyParameters\$l1\$ppyParametersParamValue" "$2" && cn_set "${P}ppyFunctionData\$ppyParameters\$l2\$ppyParametersParamValue" "$3" && cn_set "${P}ppyFunctionData\$ppyParameters\$l3\$ppyParametersParamValue" "$4" \
  && cn_set "${P}ppyRequiredConditionFunctionData\$ppyParameters\$l1\$ppyParametersParamValue" "$5" && cn_set "${P}ppyRequiredConditionFunctionData\$ppyParameters\$l2\$ppyParametersParamValue" "$6" && cn_set "${P}ppyRequiredConditionFunctionData\$ppyParameters\$l3\$ppyParametersParamValue" "$7" \
  && cn_set "${P}ppyMessage" "$8" && cn_set "${P}ppyTargetProperty" "$9" && echo "ROW $N set"; }
cn_addrow(){ cn_go; "$B" js '(()=>{const a=[...document.querySelectorAll("a,button")].filter(x=>x.offsetParent&&(x.title||x.innerText||"").trim()=="Add a row");if(!a.length)return "none";a[a.length-1].click();return "ok"})()' | grep -q ok || { echo "ERR addrow"; return 1; }; sleep 4; }
cn_dump(){ cn_go; "$B" js '(()=>{const v=[...document.querySelectorAll("input,select")].filter(x=>x.offsetParent&&/ppyConstraintList\$l\d+\$/.test(x.name||""));const rows={};v.forEach(x=>{const n=x.name.match(/ppyConstraintList\$l(\d+)\$/)[1];(rows[n]=rows[n]||[]).push(x.tagName=="SELECT"?x.options[x.selectedIndex].text:x.value)});return Object.entries(rows).map(([n,a])=>"row "+n+": When "+a.slice(0,3).join(" ")+" | Require "+a.slice(3,6).join(" ")+" | msg "+a[6]+" → "+a[7]).join("\n")})()'; }
cn_save(){ cn_go; "$B" js '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.offsetParent&&x.innerText.trim()=="Save");b.setAttribute("data-pick","save");return 1})()' >/dev/null; "$B" click '[data-pick=save]' >/dev/null 2>&1; sleep 8
  cn_go; "$B" js '(()=>{const t=document.body.innerText.replace(/\s+/g," ");return ((t.match(/RS: \S+/)||[""])[0])+" | "+((t.match(/This record has[^(]*/)||["saved, no message"])[0])+" | dirty="+pega.u.d.isFormDirty(false)})()'; }
