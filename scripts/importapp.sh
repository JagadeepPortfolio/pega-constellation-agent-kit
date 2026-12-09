set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# usage: importapp.sh FILE APPID UNIT   (stops on the review screen, does not submit)
# Needs PEGA_TAB (own Dev Studio tab) and PEGA_LAUNCHER_APP = exact label of the app in the launcher menu, e.g. "MyOrg Enterprise".
. "$(dirname "$0")/pega-lib.sh"; 
btn(){ "$B" snapshot -i 2>&1 | grep -E "\[button\] \"$1\"" | grep -oE "@e[0-9]+" | head -1; }
jsclick(){ "$B" js "(()=>{const e=[...document.querySelectorAll('button')].find(x=>(x.innerText||'').trim()==='$1');if(!e)return 'missing';e.click();return 'ok'})()" | tail -1; }
waitfor(){ for i in $(seq 1 "${2:-12}"); do sleep 4; "$B" snapshot -i 2>&1 | grep -qE "$1" && return 0; done; echo "TIMEOUT waiting for $1"; return 1; }
"$B" tab "${PEGA_TAB:?set PEGA_TAB=<your own Dev Studio tab id>}" >/dev/null; "$B" frame main >/dev/null
if [ -z "$(btn "Build from a Blueprint")" ]; then
  "$B" js '(()=>{const e=[...document.querySelectorAll("a")].find(x=>(x.innerText||"").trim()==="'"${PEGA_LAUNCHER_APP:?set PEGA_LAUNCHER_APP}"'");if(!e)return 0;e.click();return 1})()' | tail -1 | grep -q 1 || { echo "ERR launcher app not found: $PEGA_LAUNCHER_APP"; exit 1; }; sleep 2
  "$B" js '(()=>{const e=[...document.querySelectorAll("[role=menuitem]")].find(x=>(x.innerText||"").trim()==="New Application");if(!e)return "none";e.click();return "ok"})()' | tail -1
  waitfor 'button\] "Build from a Blueprint"' || exit 1
fi
echo "build-from: $(jsclick 'Build from a Blueprint')"
for i in $(seq 1 10); do sleep 3; [ "$("$B" js 'document.querySelectorAll("input[type=file]").length' | tail -1)" != "0" ] && break; done
"$B" upload 'input[type=file]' "$1" | tail -1
waitfor '"Built-on application"' 15 || exit 1
F='[name="$PD_pzBuildApplication$ppySelectedApplicationTemplateLabel"]'
"$B" js "(()=>{const i=document.querySelector('$F');i.scrollIntoView();i.focus();i.select();return 1})()" >/dev/null; "$B" press Backspace >/dev/null; sleep 1.5; "$B" press Escape >/dev/null; sleep 1
echo "builton='$("$B" js "document.querySelector('$F').value" | tail -1)'"
echo "customize: $(jsclick 'Customize build')"
waitfor 'combobox\] "Build' 10 || exit 1
echo "CT: $("$B" eval "$S"/sels.js | tr -d '\n ')"
jsclick Next >/dev/null; sleep 7; echo "DATA: $("$B" eval "$S"/sels.js | tr -d '\n ')"
jsclick Next >/dev/null; sleep 7; echo "PERSONAS: $("$B" eval "$S"/sels.js | tr -d '\n ')"
jsclick Next >/dev/null
waitfor 'textbox\] "Application ID' 10 || exit 1
bash "$S"/setorg.sh "$2" "$3" "$2"
