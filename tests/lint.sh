#!/usr/bin/env bash
set +B
# tests/lint.sh — static checks for the kit. Exit 1 on any failure.
#   bash 3.2 syntax · shellcheck (errors) · "set +B" guard in every shell file · script-to-script references
# Optional: KIT_BLOCKLIST=/path/to/blocklist.txt (regex per line, kept OUTSIDE the repo) to scan for forbidden names.
cd "$(dirname "$0")/.." || exit 1
fail=0
files=$(ls scripts/*.sh scripts/dsf.env bin/js; find tools -name '*.sh')
for f in $files; do /bin/bash -n "$f" || { echo "SYNTAX $f"; fail=1; }; done
for f in $files; do grep -q '^set +B' "$f" || { echo "NO set +B: $f"; fail=1; }; done
# zsh-only expansions fail at runtime under bash ("bad substitution") and bash -n does not see them
for f in $files; do grep -nE '\$\{=|\$\{\(' "$f" | sed "s|^|ZSH-ONLY SYNTAX $f:|" | grep . && fail=1; done
if command -v shellcheck >/dev/null; then
  for f in $files; do shellcheck -s bash -S error "$f" || fail=1; done
else echo "WARN shellcheck not installed (skipped)"; fi
python3 tests/check_refs.py || fail=1
python3 tests/gen_script_index.py --check >/tmp/.kit_idx.$$ 2>&1 || { cat /tmp/.kit_idx.$$; fail=1; }; tail -1 /tmp/.kit_idx.$$; rm -f /tmp/.kit_idx.$$
python3 tests/check_skills.py || fail=1
/bin/bash tests/test_generators.sh >/tmp/.kit_gen.$$ 2>&1 || { grep -v "^ok" /tmp/.kit_gen.$$; fail=1; }; tail -1 /tmp/.kit_gen.$$; rm -f /tmp/.kit_gen.$$
if [ -n "${KIT_BLOCKLIST:-}" ]; then
  python3 - "$KIT_BLOCKLIST" <<'PY' || fail=1
import re, sys, pathlib
pats = [re.compile(l.strip(), re.I) for l in open(sys.argv[1]) if l.strip() and not l.startswith("#")]
hits = []
for f in pathlib.Path(".").rglob("*"):
    if f.is_file() and ".git" not in f.parts:
        try: lines = f.read_text().splitlines()
        except UnicodeDecodeError: continue
        hits += [f"{f}:{i}" for i, l in enumerate(lines, 1) if any(p.search(l) for p in pats)]
print(f"blocklist: {len(hits)} hits"); [print("  " + h) for h in hits[:20]]
sys.exit(1 if hits else 0)
PY
fi
[ $fail = 0 ] && echo "lint OK" || echo "lint FAILED"
exit $fail
