#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_rd.sh FRAME|RULEID COMMAND … — Report Definition form helper (opens RULEID via search if not open; create it with ds_rule_create.sh "Reports" "Report Definition" LABEL CLASS).
#   show                          READ-ONLY: columns, filters (+logic), class joins (+conditions), associations, Use-null-if-empty flags
#   NOTE 2026-11-05: col/filter names are AUTOCOMPLETE fields – a value set by name does not fill the heading/resolve; prefer real click+type+Tab
#   (see project $PEGA_KIT_TOOLS/README). Loops now capped at 3 adds (an unsaved new rule resolved by ID looped forever).
#   col N FIELD                   set column N (adds rows as needed), e.g. col 3 .Name  |  col 5 Asset.Status (association → auto-listed under Associations)
#   filter N FIELD OP VALUE       OP = value of the operator select: = != > >= < <= StartsWith NotStartsWith EndsWith Contains "IS NULL" …
#   nullif N on|off               filter N "Use null if empty" (ON: blank param → IS NULL → no rows; OFF: filter dropped → guardrail ParamReferenceInFilter)
#   join N PREFIX CLASS LEFT RIGHT  class join N (inner) with condition LEFT = RIGHT, e.g. join 1 LNK MyOrg-Data-Link LNK.Parent.pyGUID .pyGUID
#   param N NAME [TYPE]           Parameters tab row N (TYPE default Text). Proven for N=1 only.
#   save                          Save + banner
# Proven steps 2026-11-05 (three report definitions on a build instance); assembled into this script afterwards.
. "$(cd "$(dirname "$0")" && pwd)/dsf-lib.sh"
pega_tab >/dev/null || exit 1; F=$(ds_open "$1") || exit 1; CMD="$2"; shift 2
go(){ devframe; "$B" frame --name "$F" >/dev/null; }
tab(){ go; mjs "(()=>{const t=[...document.querySelectorAll('[role=tab]')].find(e=>e.getBoundingClientRect().height>0&&e.innerText.trim()=='$1');t.click();return 1})()" >/dev/null; sleep 3; }
setn(){ bash "$DSF"/ds_setn.sh "$F" "$@"; }
sel(){ go; mjs "(()=>{const s=[...document.querySelectorAll('select')].find(x=>x.name.endsWith('$1'));if(!s)return 'nosel';s.value='$2';s.dispatchEvent(new Event('change',{bubbles:true}));return s.value})()"; sleep 2; }
addlink(){ go; mjs "(()=>{const b=[...document.querySelectorAll('a')].filter(e=>e.getBoundingClientRect().height>0&&e.innerText.trim()=='$1');if(!b.length)return 0;b[0].click();return 1})()" >/dev/null; sleep 3; }
count(){ go; mjs "[...document.querySelectorAll('input')].filter(e=>new RegExp($(python3 -c 'import json,sys;print(json.dumps(sys.argv[1]))' "$1")).test(e.name)).length"; }   # 2026-11-13: JSON-quote the pattern ('\\d' was lost in a JS string literal → count 0 → blank rows added)
case "$CMD" in
show) tab Query; go
  mjs '"COLUMNS: "+[...document.querySelectorAll("input")].filter(e=>/pyUIFields\$l\d+\$ppyFieldName$/.test(e.name)).map(e=>e.value).join(" | ")'
  mjs '"FILTERS: "+[...document.querySelectorAll("input,select")].filter(e=>/pyUIFilters\$ppyFilterLogic$|pyFilter\$l\d+\$ppy(FilterName|FilterOperation|FilterValue|UseNullIfEmpty)$/.test(e.name)).map(e=>e.name.replace(/^.*pyFilter(\$l\d+\$ppy|s\$ppy)?/,"")+"="+(e.type=="checkbox"?e.checked:e.value)).join(" ; ")'
  tab "Data Access"; go
  mjs '"JOINS: "+[...document.querySelectorAll("input,select")].filter(e=>/pyJoinInfo\$l\d+\$ppy(Prefix|JoinClassName|JoinType)$|pyJoinInfo\$l\d+\$ppyFilters\$ppyFilter\$l\d+\$ppyFilter(Name|Value)$/.test(e.name)).map(e=>e.name.replace(/^.*pyJoinInfo/,"")+"="+e.value).join(" ; ")'
  mjs '(()=>{const t=document.body.innerText.replace(/\s+/g," ");const i=t.indexOf("Associations");return "ASSOCIATIONS: "+t.slice(i+12,t.indexOf("Sub-reports",i)).trim()})()'
  tab Query ;;
col) N=$1; tab Query; k=0; while [ "$(count 'pyUIFields\$l\d+\$ppyFieldName$')" -lt "$N" ]; do k=$((k+1)); [ $k -gt 3 ] && { echo "ERR col: rows not found (wrong frame? pass the FRAME of an unsaved rule)"; exit 1; }; addlink "Add column"; done; setn "pyUIFields\$l$N\$ppyFieldName" "$2" ;;
filter) N=$1; tab Query; k=0; while [ "$(count 'pyFilter\$l\d+\$ppyFilterName$')" -lt "$N" ]; do k=$((k+1)); [ $k -gt 3 ] && { echo "ERR filter: rows not found"; exit 1; }; addlink "Add filter"; done
  setn "pyFilter\$l$N\$ppyFilterName" "$2"; sel "pyFilter\$l$N\$ppyFilterOperation" "$3"; setn "pyFilter\$l$N\$ppyFilterValue" "$4" ;;
nullif) N=$1; tab Query; nc=$(count 'pyUIFields\$l\d+\$ppyFieldName$'); go   # Options links: one per column, then one per filter
  r=$(mjs "(()=>{const o=[...document.querySelectorAll('a')].filter(x=>x.getBoundingClientRect().height>0&&/Options/.test((x.title||'')+(x.getAttribute('aria-label')||'')+(x.textContent||'')));const k=$nc+$N-1;if(!o[k])return 'nolink '+o.length;o[k].click();return 'ok'})()"); [ "$r" = ok ] || { echo "ERR $r"; exit 1; }; sleep 4
  want=$([ "$2" = on ] && echo true || echo false); go
  mjs "(()=>{const c=[...document.querySelectorAll('input[type=checkbox]')].find(x=>x.getBoundingClientRect().height>0&&/pyUseNullIfEmpty$/.test(x.name));if(!c)return 'nocb';if(c.checked!==$want)c.click();return c.name.replace(/^.*pyFilter/,'')+'='+c.checked})()"
  mjs '(()=>{const b=[...document.querySelectorAll("button")].filter(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=="Submit");b[b.length-1].click();return "submitted"})()'; sleep 3 ;;
join) N=$1; tab "Data Access"; go
  # Capped (2026-11-06): on an Association's advanced form the row inputs are named differently, the count stayed 0 and the
  # uncapped loop added ~10 blank class-join rows. Never loop on a count you haven't seen match on this form.
  k=0; while [ "$(count 'pyJoinInfo\$l\d+\$ppyPrefix$')" -lt "$N" ]; do k=$((k+1)); [ $k -gt 2 ] && { echo "ERR join: row inputs not found after 2 adds (not a Report Definition form?) – stop and inspect"; exit 1; }; r=$("$B" snapshot -i 2>&1 | grep 'link\] "Add class join"' | grep -oE "@e[0-9]+" | head -1); "$B" click "$r" >/dev/null; sleep 4; done   # real click needed
  setn "pyJoinInfo\$l$N\$ppyPrefix" "$2"; setn "pyJoinInfo\$l$N\$ppyJoinClassName" "$3"; go
  r=$("$B" snapshot -i 2>&1 | grep '\[button\] "Edit conditions"' | awk 'NR%2==1' | sed -n "${N}p" | grep -oE "@e[0-9]+"); "$B" click "$r" >/dev/null; sleep 5   # NEVER press Escape here (closes the dialog)
  setn "pyJoinInfo\$l$N\$ppyFilters\$ppyFilter\$l1\$ppyFilterName" "$4"; setn "pyJoinInfo\$l$N\$ppyFilters\$ppyFilter\$l1\$ppyFilterValue" "$5"
  go; mjs '(()=>{const b=[...document.querySelectorAll("button")].find(x=>x.getBoundingClientRect().height>0&&x.innerText.trim()=="Submit");if(!b)return "nosubmit";b.click();return "submitted"})()'; sleep 3 ;;
param) N=$1; tab Parameters; go
  [ "$N" -gt 1 ] && { addlink "Add item"; }
  S=$("$B" snapshot -i 2>&1); a=$(echo "$S" | grep 'textbox\]' | grep -oE "@e[0-9]+" | sed -n "$((3*N-2))p")
  "$B" click "$a" >/dev/null && "$B" type "$2" >/dev/null; sel "pyParameters\$l$N\$ppyParametersParamType" "${3:-Text}" >/dev/null
  go; mjs "[...document.querySelectorAll('input,select')].filter(e=>/pyParameters\\\$l$N/.test(e.name)&&e.value).map(e=>e.name.replace(/^.*\\\$p(?=py)/,'')+'='+e.value).join(' ; ')"
  echo "check the row: the name textbox has no name attribute, read it on screen if the line above lacks ParamName" ;;
save) ds_btn "$F" Save >/dev/null; sleep 8; ds_banner "$F" ;;
*) sed -n 2,12p "$0"; exit 2 ;;
esac
