#!/usr/bin/env bash
set +B  # no brace expansion (bash 3.2 bug with nested "$(cmd "...")" args)
# Generator tests (no Pega instance): every spec/examples/*.yaml validates and generates plans, tasks, design doc and
# test plan; every plan passes bash -n + shellcheck and runs against a fake as-lib.sh (checks the calls and that its
# .expect file is found); invalid specs are refused with the expected message.
KIT="$(cd "$(dirname "$0")/.." && pwd)"; G="$KIT/generators"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT
fail=0; ok(){ echo "ok   $*"; }; bad(){ echo "FAIL $*"; fail=1; }
mkdir -p "$TMP/fake"; cat > "$TMP/fake/as-lib.sh" <<'LIB'
for fn in pega_tab require_app start_class start_case close_dialog; do eval "$fn(){ echo \"$fn \$#\"; }"; done
af(){ [ $# -ge 3 ] || { echo "BADAF $*"; return 1; }; echo "af $2"; }
verify_expect(){ [ -s "$1" ] || [ -f "$1" ] && echo "expect-ok" || echo "expect-missing $1"; }
LIB
for spec in "$KIT"/spec/examples/*.yaml; do n=$(basename "$spec" .yaml); O="$TMP/$n"
  python3 "$G/spec_lib.py" "$spec" >/dev/null && ok "$n validates" || bad "$n validates"
  python3 "$G/gen_build_plans.py" "$spec" --out "$O/plan" >/dev/null && ok "$n plans" || bad "$n plans"
  for p in "$O"/plan/*/[DC]*.sh; do
    /bin/bash -n "$p" || bad "bash -n $p"
    if command -v shellcheck >/dev/null; then shellcheck -s bash -S warning "$p" >/dev/null || bad "shellcheck $(basename "$p")"; fi
    r=$(PEGA_KIT_TOOLS="$TMP/fake" /bin/bash "$p" 2>&1)
    na=$(grep -c '^af ' "$p"); nr=$(printf '%s\n' "$r" | grep -c '^af ')
    { printf '%s\n' "$r" | grep -q '^expect-ok' && [ "$na" = "$nr" ] && ! printf '%s\n' "$r" | grep -q BADAF; } || bad "fake run $(basename "$p"): $r"
    [ "$(wc -l < "${p%.sh}.expect" | tr -d ' ')" = "$na" ] || bad "$(basename "$p"): expect lines != af lines"
  done; ok "$n plans run on the fake library ($(ls "$O"/plan/*/[DC]*.sh | wc -l | tr -d ' ') data model plans)"
  # script-step plans (W/S/K): every called kit script exists; gate refuses without APPROVED; all steps run on stubs; FROM resumes
  mkdir -p "$TMP/stubs"
  for p in "$O"/plan/*/[WSK]*.sh; do [ -f "$p" ] || continue
    for sc in $(grep -oE '\$T/[A-Za-z0-9_.-]+\.sh' "$p" | sed 's|\$T/||' | sort -u); do
      [ -f "$KIT/scripts/$sc" ] || bad "$(basename "$p") calls missing scripts/$sc"
      cat > "$TMP/stubs/$sc" <<STUB
#!/bin/bash
# argument contract of scripts/$sc (min max; rows = Row={json} args from the 3rd on)
case "$sc" in mk_persona.sh) lo=3 hi=3;; mkop.sh) lo=5 hi=6;; mkwq.sh) lo=2 hi=3;; ds_appsetting.sh) lo=2 hi=3;; as_cfg_add.sh) lo=5 hi=6;; as_persona_access.sh) lo=3 hi=99;; *) lo=0 hi=99;; esac
[ \$# -ge \$lo ] && [ \$# -le \$hi ] || echo "BADARGS $sc \$#"
if [ "$sc" = as_persona_access.sh ]; then shift 2; for r in "\$@"; do printf '%s' "\$r" | grep -qE '^[^=]+=[{].*[}]\$' || echo "BADROW \$r"; done; fi
echo "STUB $sc \$#"
STUB
    done
    /bin/bash -n "$p" || bad "bash -n $p"
    if command -v shellcheck >/dev/null; then shellcheck -s bash -S warning "$p" >/dev/null || bad "shellcheck $(basename "$p")"; fi
    nsteps=$(grep -c '^s [0-9]* &&' "$p")
    if grep -q 'APPROVED' "$p"; then PEGA_KIT_TOOLS="$TMP/stubs" /bin/bash "$p" >/dev/null 2>&1; [ $? = 2 ] || bad "$(basename "$p"): runs without APPROVED=yes"; fi
    r=$(APPROVED=yes PEGA_UNIT=U PEGA_SETTINGS_CATEGORY=C PEGA_KIT_TOOLS="$TMP/stubs" /bin/bash "$p" 2>&1)
    [ "$(printf '%s\n' "$r" | grep -c '^STUB ')" = "$nsteps" ] || bad "$(basename "$p"): $nsteps steps, stub calls: $r"
    printf '%s\n' "$r" | grep -E '^BAD(ARGS|ROW)' && bad "$(basename "$p"): argument contract"
    if [ "$nsteps" -gt 1 ]; then r=$(FROM=2 APPROVED=yes PEGA_UNIT=U PEGA_SETTINGS_CATEGORY=C PEGA_KIT_TOOLS="$TMP/stubs" /bin/bash "$p" 2>&1)
      [ "$(printf '%s\n' "$r" | grep -c '^STUB ')" = "$((nsteps-1))" ] || bad "$(basename "$p"): FROM=2 did not skip step 1"; fi
  done; ok "$n script-step plans: scripts exist, approval gate, steps run, FROM resumes ($(ls "$O"/plan/*/[WSK]*.sh 2>/dev/null | wc -l | tr -d ' ') plans)"
  if python3 -c 'import openpyxl' 2>/dev/null; then
    python3 "$G/gen_tasks.py" "$spec" --out "$O/BT.xlsx" >/dev/null && ok "$n tasks" || bad "$n tasks"
    python3 -I "$KIT/tools/build-tracker/set_status.py" AP."$(python3 -c 'import sys,yaml;print(yaml.safe_load(open(sys.argv[1]))["applications"][0]["id"])' "$spec")" "Done – verified" "test" --file "$O/BT.xlsx" >/dev/null || bad "$n set_status"
    python3 "$G/gen_tasks.py" "$spec" --out "$O/BT.xlsx" | grep -q 'kept user entries for 1 task' && ok "$n status kept on regenerate" || bad "$n status kept on regenerate"
  else echo "skip $n tasks (no openpyxl)"; fi
  python3 "$G/gen_design_docs.py" "$spec" --out "$O/DESIGN.md" >/dev/null && grep -q '```mermaid' "$O/DESIGN.md" && ok "$n design doc" || bad "$n design doc"
  python3 "$G/gen_test_plan.py" "$spec" --out "$O/tests" >/dev/null && python3 -c 'import json,sys;json.load(open(sys.argv[1]))' "$O/tests/scenarios.json" && ok "$n test plan" || bad "$n test plan"
done
# test evidence doc (needs python-docx: python3, $DOCX_PY or tools/.venv-doc)
DPY=""; for c in "${DOCX_PY:-}" python3 "$KIT/tools/.venv-doc/bin/python"; do [ -n "$c" ] && "$c" -c 'import docx' 2>/dev/null && { DPY=$c; break; }; done
if [ -n "$DPY" ]; then R="$TMP/run"; mkdir -p "$R/runs" "$R/img/T01"
  printf '{"result":"Passed","cases":"L-1","note":""}' > "$R/runs/T01.json"; printf '01.png\tfirst\n02.png\tmissing\n' > "$R/runs/T01.shots.tsv"
  printf '| # | Scenario | Step | Persona | Issue | Severity | Expected | Actual |\n|---|---|---|---|---|---|---|---|\n| 1 | T02 | 1 | Employee | x | Low | a | b |\n' > "$R/ISSUES.md"
  python3 -c 'import zlib,struct,sys
c=lambda t,x:struct.pack(">I",len(x))+t+x+struct.pack(">I",zlib.crc32(t+x)&0xffffffff)
open(sys.argv[1],"wb").write(b"\x89PNG\r\n\x1a\n"+c(b"IHDR",struct.pack(">IIBBBBB",4,4,8,2,0,0,0))+c(b"IDAT",zlib.compress(b"".join(b"\x00"+b"\x80"*12 for _ in range(4))))+c(b"IEND",b""))' "$R/img/T01/01.png"
  r=$("$DPY" "$KIT/tools/testdoc/build_evidence.py" --run "$R" --scenarios "$TMP/simple/tests/scenarios.json" 2>&1)
  case "$r" in *"2 scenarios (Passed 1, Not run 1), 1 issues, 1 screenshots"*) ok "test evidence doc";; *) bad "test evidence doc: $r";; esac
  nh=$(grep -c '^#' "$TMP/large/DESIGN.md"); nt=$(grep -c '^|---' "$TMP/large/DESIGN.md")
  r=$("$DPY" "$KIT/tools/soldoc/md_to_docx.py" "$TMP/large/DESIGN.md" "$TMP/D.docx" 2>&1)
  case "$r" in *": $nh headings, $nt tables"*) ok "design doc to Word ($nh headings, $nt tables)";; *) bad "md_to_docx: $r (want $nh/$nt)";; esac
else echo "skip test evidence doc (no python-docx)"; fi
# negative cases: each line = expected message fragment <TAB> python edit applied to the simple example
neg(){ python3 - "$KIT/spec/examples/${3:-simple}.yaml" "$TMP/neg.json" "$2" <<'PY'
import json, sys, yaml
d = yaml.safe_load(open(sys.argv[1])); exec(sys.argv[3]); json.dump(d, open(sys.argv[2], "w"))
PY
  r=$(python3 "$G/spec_lib.py" "$TMP/neg.json" 2>&1); case "$r" in *"$1"*) ok "refuses: $1";; *) bad "should refuse ($1): $r";; esac; }
neg "needs target = a data object id" 'd["data_objects"][1]["fields"][4]["target"]="Nope"'
neg "unknown persona" 'd["tests"][0]["steps"][0]["as"]="Ghost"'
neg "duplicate field" 'd["case_types"][0]["fields"].append(dict(d["case_types"][0]["fields"][0]))'
neg "unknown key '5 days'" 'd["tests"][0]["steps"][0]["5 days"]=None'
neg "which Loans is not built on" 'd["applications"].append({"id":"Other","name":"O","layer":"implementation","class_prefix":"MyOrg-O"}); d["data_objects"][0]["app"]="Other"'
neg "which Book is not built on" 'd["case_types"][2]["fields"].append({"id":"Job","label":"Job","type":"data-ref","target":"Contractor"})' large
neg "configuration MaxQuoteWithoutApproval: unknown app" 'd["configuration"]["settings"][1]["app"]="Nope"' large
printf 'spec_version: "0.1"\nx: [a {b}]\n' > "$TMP/bad.yaml"; r=$(python3 "$G/spec_lib.py" "$TMP/bad.yaml" 2>&1); case "$r" in *"YAML syntax error at line 2"*) ok "refuses: YAML syntax error (one line, no traceback)";; *) bad "YAML error message: $r";; esac
[ $fail = 0 ] && echo "generators OK" || { echo "generators FAILED"; exit 1; }
