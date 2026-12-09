#!/usr/bin/env bash
set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# as_rest_source_fill.sh — App Studio REST data source wizard, connection step (proven on a build instance: MyApp2 reading an Item list from MyApp over DX v2).
# Precondition: the "Configure 'source' options" / Create Data Object connection step is open in the App Studio tab (frame pxExpress).
# Fills: System (existing SYSTEM), Method POST, endpoint URL, header Content-Type: application/json, OAuth 2.0 Custom provider
# (authorize + token endpoints), grant Client credentials, client ID. STOPS before the client secret (the developer types it).
# Usage: bash as_rest_source_fill.sh SYSTEM URL CLIENT_ID HOSTBASE   e.g. MyApp https://.../D_ItemList <client-id> https://${PEGA_HOST:?set PEGA_HOST (config/pega.env)}
# Gotchas: "Add sample request" FIRES A LIVE CALL (no body editor). Mapping an array to a Single data page is refused by the NodeMapper
# ("only fields from array can be mapped to list") – make the data page a List first. Sample response upload must come from /private/tmp.
. "$(cd "$(dirname "$0")" && pwd)/as-lib.sh" >/dev/null 2>&1
SYS="$1"; URL="$2"; CID="$3"; HB="$4"
pega_tab >/dev/null; "$B" frame --name pxExpress >/dev/null 2>&1
fn(){ "$B" js "(()=>{const e=[...document.querySelectorAll('input')].find(x=>x.name.endsWith('$1')&&x.getBoundingClientRect().height>0);if(!e)return 'nf';e.focus();e.select();return document.activeElement===e?'ok':'no'})()" | tail -1; }
fv(){ "$B" js "(()=>{const e=[...document.querySelectorAll('input')].find(x=>x.name.endsWith('$1')&&x.getBoundingClientRect().height>0);e.blur();return e.value})()" | tail -1; }
ftype(){ [ "$(fn "$1")" = ok ] || { echo "FOCUS FAIL $1"; exit 1; }; "$B" type "$2" >/dev/null; sleep 1; echo "$1 = $(fv "$1")"; }
ref(){ "$B" snapshot -i 2>&1 | grep -E "$1" | grep -oE '@e[0-9]+' | ${2:-head} -1; }
"$B" select $(ref 'combobox\] "System"') "$SYS" | tail -1; sleep 5
"$B" select $(ref 'combobox\] "Method"') "POST" | tail -1; sleep 3
ftype 'ppyURIs$l1$ppyValue' "$URL"; sleep 2
for L in Headers Authentication; do "$B" click $(ref "button\] \"$L\"") >/dev/null 2>&1; sleep 3; done
"$B" click $(ref '"Add header"') >/dev/null 2>&1; sleep 3
ftype 'ppyRequestHeaders$l1$ppyName' "Content-Type"; ftype 'ppyRequestHeaders$l1$ppyValue' "application/json"
"$B" select $(ref 'combobox\] "Authentication scheme"') "OAuth 2.0" | tail -1; sleep 5
"$B" js '(()=>{const a=[...document.querySelectorAll("a.iconUpdate")].find(x=>x.getAttribute("aria-label")=="Configure field"&&x.getBoundingClientRect().height>0);a.scrollIntoView({block:"center"});return 1})()' >/dev/null
"$B" click $(ref 'button\] "Configure field"' tail) >/dev/null 2>&1; sleep 5
ftype ppyAuthCodeURL "$HB/prweb/PRRestService/oauth2/v1/authorize"; ftype ppyAccessTokenURL "$HB/prweb/PRRestService/oauth2/v1/token"
"$B" click $(ref 'button\] "Submit"' tail) >/dev/null 2>&1; sleep 5
"$B" select $(ref 'combobox\] "Grant type') "Client credentials" | tail -1; sleep 4
ftype ppyClientID "$CID"
"$B" js '(()=>{const s=[...document.querySelectorAll("input")].find(x=>x.name.endsWith("ppyClientSecret")&&x.getBoundingClientRect().height>0);s&&s.scrollIntoView({block:"center"});return s?"secret field ready (len "+s.value.length+")":"no secret field"})()' | tail -1
