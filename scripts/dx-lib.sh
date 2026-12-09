set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dx-lib.sh — DX API calls from an open Constellation portal tab (same session, PCore handles auth).
export BROWSE_STATE_FILE="${PEGA_BROWSE_STATE:-${BROWSE_STATE_FILE:-$PEGA_STUDIO_BROWSE_STATE}}"; export BROWSE_NO_AUTOSTART=1
B="${PEGA_BROWSE_BIN:-$GSTACK_BROWSE}"
# Select the portal tab: $PEGA_PORTAL_TAB if set, else the first tab whose URL has "portal=".
portaltab(){ local t="${PEGA_PORTAL_TAB:-$("$B" tabs 2>&1 | grep -E 'portal=|\] Home - ' | head -1 | grep -oE '\[[0-9]+\]' | tr -d '[]')}"
  [ -z "$t" ] && { echo "ERR no portal tab: Dev Studio > Launch Portal > Work Portal first" >&2; return 1; }
  "$B" tab "$t" >/dev/null; "$B" js 'typeof PCore' | tail -1 | grep -q object || { echo "ERR tab $t has no PCore (not a Constellation portal)" >&2; return 1; }; }
_poll(){ local i r; for i in $(seq 1 "${1:-10}"); do sleep 2; r=$("$B" js 'window.__r' | tail -1); [ "$r" != pending ] && { echo "$r"; return 0; }; done; echo "TIMEOUT"; return 1; }
_ok='r=>window.__r="OK "+r.status+" "+JSON.stringify(r.data).slice(0,3000)'
_err='e=>window.__r="ERR "+(e.response?e.response.status+" "+(e.response.config?e.response.config.method+" "+e.response.config.url+" ":"")+JSON.stringify(e.response.data):String(e)).slice(0,3000)'
