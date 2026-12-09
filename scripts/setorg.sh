set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# usage: setorg.sh APPID UNIT APPLAYER   (organization from PEGA_ORG, division from PEGA_DIVISION, default Administration)
. "$(dirname "$0")/pega-lib.sh"; 
"$B" frame main >/dev/null
P='$PD_pzAdvancedApplicationSettings$p'
setf(){ "$B" click "[name=\"${P}$1\"]" >/dev/null 2>&1; "$B" press "Meta+a" >/dev/null; "$B" type "$2" >/dev/null; sleep 1.5; "$B" press Escape >/dev/null; "$B" press Tab >/dev/null; sleep 1.5; }
setf pyApplicationName "$1"
setf pyOrganizationName "${PEGA_ORG:?set PEGA_ORG}"
setf pyDivisionName "${PEGA_DIVISION:-Administration}"
setf pyUnitName "$2"
setf pyOrgClassLayer "$PEGA_ORG"
setf pyApplicationClassLayer "$3"
setf pyClassGroupName Work
"$B" eval "$S"/inputs.js | python3 -c "import json,sys; [print(d['name'].split('\$p')[-1],'=',repr(d['v'])) for d in json.load(sys.stdin)]"
