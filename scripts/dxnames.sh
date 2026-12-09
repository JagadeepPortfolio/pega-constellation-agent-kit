set +B  # no brace expansion: bash 3.2 brace-expands {..,..} inside nested "$(cmd "...")" args (breaks the JS strings)
# dxnames.sh name1 name2 ...  — which PCore REST API names exist (doesRestApiExist)
. "$(dirname "$0")/dx-lib.sh"; portaltab || exit 1
for n in "$@"; do printf "%s=" "$n"; "$B" js "PCore.getRestClient().doesRestApiExist('$n')" | tail -1; done
