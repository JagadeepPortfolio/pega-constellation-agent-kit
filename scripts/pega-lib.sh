set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# pega-lib.sh — shared helpers for the Pega gstack-browse scripts. Source it: . "$(dirname "${BASH_SOURCE[0]:-$0}")/pega-lib.sh"
# Override per machine: PEGA_BROWSE_STATE (gstack state file), PEGA_BROWSE_BIN.
export BROWSE_STATE_FILE="${PEGA_BROWSE_STATE:-${BROWSE_STATE_FILE:-${PEGA_STUDIO_BROWSE_STATE:-${PEGA_STUDIO_DIR:+$PEGA_STUDIO_DIR/.gstack/browse.json}}}}"
export BROWSE_NO_AUTOSTART=1
B="${PEGA_BROWSE_BIN:-$GSTACK_BROWSE}"
PEGA_TOOLS="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")" && pwd)"
S="$PEGA_TOOLS"
# browse `eval` only runs files under /private/tmp or the gstack project dir: mirror the .js probes (and the .sh helpers that use $S) there.
case "$S" in /private/tmp/*|$PEGA_STUDIO_DIR/*) ;; *) mkdir -p /private/tmp/pega-browse-js && cp "$PEGA_TOOLS"/*.js "$PEGA_TOOLS"/*.sh /private/tmp/pega-browse-js/ 2>/dev/null; S=/private/tmp/pega-browse-js;; esac

# Enter the Dev Studio frame when Dev Studio is wrapped in iframe "Developer"; stay put when it is top-level.
# Call after `"$B" frame main`. Always returns 0 unless an existing frame cannot be entered.
_devsub(){ if "$B" js '!!document.querySelector("iframe[name=Developer]")' 2>/dev/null | tail -1 | grep -q true; then "$B" frame --name Developer >/dev/null; fi; return 0; }
devframe(){ "$B" frame main >/dev/null; _devsub; }
# App Studio lives in iframe "pxExpress".
asframe(){ "$B" frame main >/dev/null; if "$B" js '!!document.querySelector("iframe[name=pxExpress]")' 2>/dev/null | tail -1 | grep -q true; then "$B" frame --name pxExpress >/dev/null; fi; return 0; }
# Enter the visible rule-form gadget frame (PegaGadgetNIfr) whose text contains $1.
gadget(){ devframe; local f; for f in $("$B" js '[...document.querySelectorAll("iframe")].filter(f=>/PegaGadget\d+Ifr/.test(f.name)).map(f=>f.name).join(" ")' | tail -1); do
  devframe; "$B" frame --name "$f" >/dev/null 2>&1 || continue
  "$B" js "document.body&&document.body.innerText.includes($(printf %s "$1" | python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))'))" | tail -1 | grep -q true && { echo "$f"; return 0; }; done; return 1; }
# Run async JS (an expression returning a Promise) and print its resolved value; browse js does not await.
jsawait(){ "$B" js "(()=>{window.__r='pending';Promise.resolve($1).then(v=>window.__r=String(v)).catch(e=>window.__r='ERR '+(e&&e.message||e));return 1})()" >/dev/null
  local i r; for i in $(seq 1 "${2:-15}"); do sleep 2; r=$("$B" js 'window.__r' | tail -1); [ "$r" != pending ] && { echo "$r"; return 0; }; done; echo "TIMEOUT"; return 1; }
# Switch studio via the header switcher (works in Dev Studio or App Studio frame): studio "APP STUDIO" | "DEV STUDIO"
studio(){ local fr; for fr in main pxExpress; do "$B" frame main >/dev/null; [ $fr = pxExpress ] && { "$B" frame --name pxExpress >/dev/null 2>&1 || continue; }
  "$B" js "(()=>{const a=document.querySelector('a.Application_name');if(!a||!a.offsetParent)return 'no';a.click();setTimeout(()=>{const e=[...document.querySelectorAll('a.menu-item-anchor')].find(x=>x.innerText.trim().toUpperCase()=='$1');e&&e.click()},1500);return 'ok'})()" | tail -1 | grep -q ok && { sleep 15; return 0; }; done; return 1; }
