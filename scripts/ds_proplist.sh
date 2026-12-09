set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# ds_proplist.sh CLASS PROP — Dev Studio: open property PROP of class CLASS from the header search and print its
# picklist (local list) values. Read-only.  Example: bash $PEGA_KIT_TOOLS/ds_proplist.sh MyOrg-MyApp-Data-Asset Category
# The search popup groups results in nested tables: the class name is in the enclosing row, not in the link's row.
. "${PEGA_KIT_TOOLS:?source config/pega.env}"/as-lib.sh
C="$1"; P="$2"; pega_tab || exit 1
"$B" frame main >/dev/null; ds_search "$P" >/dev/null
devframe
r=$(mjs "(()=>{const a=[...document.querySelectorAll('a')].filter(x=>x.offsetParent&&x.innerText.trim()=='$P');const s=a.find(x=>{const t=x.closest('tr').closest('table').closest('tr');return t&&new RegExp('$C\\\\b').test(t.innerText)&&!new RegExp('$C-').test(t.innerText.replace(/\s+/g,' '))});if(!s)return 'nolink';s.click();return 'ok'})()")
[ "$r" = ok ] || { echo "ERR $C.$P not in search results ($r)"; exit 1; }
sleep 10; devframe
g=$(mjs '[...document.querySelectorAll("iframe")].filter(x=>x.offsetParent).map(x=>x.name).pop()'); "$B" frame --name "$g" >/dev/null
mjs "(()=>{const t=document.body.innerText.replace(/\s+/g,' ');const i=t.indexOf('Edit Property');return t.slice(i,i+120)})()"
echo "VALUES: $(mjs '[...document.querySelectorAll("input,textarea")].filter(x=>/pyPromptTableList\$l[0-9]+\$ppyLocalizedValue/.test(x.name||"")).map(x=>x.value).join(" | ")')"
