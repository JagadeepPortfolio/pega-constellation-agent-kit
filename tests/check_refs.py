#!/usr/bin/env python3
"""Fail if a script refers to another kit file that does not exist.
Resolves $PEGA_KIT_TOOLS / $DSF_SKILL / $PEGA_TOOLS / $DSF / $T / $S / dirname-of-$0 -> scripts/,
$HERE / __file__ dir -> the file's own dir, $KIT_ROOT and python ROOT -> kit root.  Usage: python3 tests/check_refs.py"""
import re, sys
from pathlib import Path
KIT = Path(__file__).resolve().parents[1]
NAME = r"([A-Za-z0-9_.-]+\.(?:sh|js|py|env|json))"
PAT = [
    (re.compile(r"\$(?:\{(?:PEGA_KIT_TOOLS|DSF_SKILL|PEGA_TOOLS|DSF|T|S)(?::\?[^}]*)?\}|(?:PEGA_KIT_TOOLS|DSF_SKILL|PEGA_TOOLS|DSF|T|S)\b)\"?/" + NAME), "scripts"),
    (re.compile(r"\$\(cd \"\$\(dirname \"\$0\"\)\" && pwd\)/" + NAME), "self"),
    (re.compile(r"\$\{?HERE\}?/" + NAME), "self"),
    (re.compile(r"\$\{?KIT_ROOT\}?/([A-Za-z0-9_./-]+\.(?:sh|js|py|env|json|md))"), "root"),
    (re.compile(r"\bROOT / '([A-Za-z0-9_./-]+\.(?:sh|js|py))'"), "root"),
]
bad, n = [], 0
for f in sorted(KIT.rglob("*")):
    if not f.is_file() or ".git" in f.parts or f.suffix not in (".sh", ".py", ".js", ".env", ""):
        continue
    try:
        text = f.read_text()
    except UnicodeDecodeError:
        continue
    for i, line in enumerate(text.splitlines(), 1):
        for rx, base in PAT:
            for m in rx.finditer(line):
                n += 1
                tgt = {"scripts": KIT / "scripts" / m.group(1), "self": f.parent / m.group(1), "root": KIT / m.group(1)}[base]
                if not tgt.exists() and tgt != KIT / "config/pega.env":  # user file, gitignored
                    bad.append(f"{f.relative_to(KIT)}:{i}: missing {tgt.relative_to(KIT)}")
print(f"{n} references checked, {len(bad)} missing")
for b in bad: print("  " + b)
sys.exit(1 if bad else 0)
