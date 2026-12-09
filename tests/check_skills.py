#!/usr/bin/env python3
"""Every skills/<dir>/SKILL.md has Agent Skills frontmatter: name == dir (lowercase-hyphen, <=64), description 1..1024 chars."""
import re, sys
from pathlib import Path
KIT = Path(__file__).resolve().parents[1]
bad = []
for d in sorted((KIT / "skills").iterdir()):
    md = d / "SKILL.md"
    if not md.exists():
        bad.append(f"{d.name}: no SKILL.md"); continue
    m = re.match(r"---\n(.*?)\n---\n", md.read_text(), re.S)
    if not m:
        bad.append(f"{d.name}: no frontmatter"); continue
    fm = m.group(1)
    name = (re.search(r"^name:\s*(\S+)", fm, re.M) or [None, ""])[1]
    dm = re.search(r"^description:\s*(>-?\n)?(.*?)(?=^\w+:|\Z)", fm, re.M | re.S)
    desc = " ".join(dm.group(2).split()) if dm else ""
    if name != d.name or not re.fullmatch(r"[a-z0-9-]{1,64}", name): bad.append(f"{d.name}: bad name {name!r}")
    if not 1 <= len(desc) <= 1024: bad.append(f"{d.name}: description length {len(desc)}")
print(f"skills: {len(list((KIT / 'skills').iterdir()))} checked, {len(bad)} problems"); [print("  " + b) for b in bad]
sys.exit(1 if bad else 0)
