#!/usr/bin/env python3
"""Fill the scripts block of every skills/<skill>/SKILL.md from scripts/INDEX.tsv and the scripts' header comments.

  python3 tests/gen_script_index.py          rewrite the blocks
  python3 tests/gen_script_index.py --check  exit 1 if a script has no owner skill, INDEX names a missing
                                             script or skill, or a block is out of date (used by tests/lint.sh)
INDEX.tsv: <script name> TAB <owner skill>. Block markers in SKILL.md:
  <!-- scripts:start -->  ...generated...  <!-- scripts:end -->
"""
import re, sys
from pathlib import Path

KIT = Path(__file__).resolve().parents[1]
START, END = "<!-- scripts:start -->", "<!-- scripts:end -->"
SNIPPET_NOTE = "browser JS snippet, injected by pega-lib.sh"


def header(f):
    for line in f.read_text(errors="replace").splitlines()[:10]:
        if line.startswith("#!") or line.startswith("set +B"):
            continue
        m = re.match(r"\s*(?:#|//|\"\"\"|\*)\s*(.*)", line)
        if m and m.group(1).strip():
            h = m.group(1).strip()
            h = re.sub(r"^" + re.escape(f.name) + r"\s*", "", h)  # drop a repeated file name
            return h.replace("|", "\\|")[:180]
    return SNIPPET_NOTE if f.suffix == ".js" else ""


def main():
    check = "--check" in sys.argv
    idx = {}
    problems = []
    for n, line in enumerate((KIT / "scripts/INDEX.tsv").read_text().splitlines(), 1):
        if not line.strip() or line.startswith("#"):
            continue
        name, skill = line.split("\t")[:2]
        idx[name] = skill
        if not (KIT / "scripts" / name).exists():
            problems.append(f"INDEX.tsv:{n}: no such script {name}")
        if not (KIT / "skills" / skill / "SKILL.md").exists():
            problems.append(f"INDEX.tsv:{n}: no such skill {skill}")
    for f in sorted((KIT / "scripts").iterdir()):
        if f.is_file() and f.name != "INDEX.tsv" and f.name not in idx:
            problems.append(f"scripts/{f.name}: no owner skill in INDEX.tsv")
    by_skill = {}
    for name, skill in sorted(idx.items()):
        by_skill.setdefault(skill, []).append(name)
    for sk in sorted((KIT / "skills").iterdir()):
        md = sk / "SKILL.md"
        if not md.exists():
            continue
        t = md.read_text()
        if START not in t:
            if sk.name in by_skill:
                problems.append(f"{md.relative_to(KIT)}: owns scripts but has no {START} block")
            continue
        names = by_skill.get(sk.name, [])
        rows = [f"| `scripts/{n}` | {header(KIT / 'scripts' / n)} |" for n in names if (KIT / "scripts" / n).exists()]
        block = START + "\n" + (f"Scripts owned by this skill ({len(rows)}), all in `$KIT_ROOT/scripts/`. "
                                "Generated from the script headers by `tests/gen_script_index.py`: edit the header, not this table.\n\n"
                                "| Script | What it does (header) |\n|---|---|\n" + "\n".join(rows) if rows else "This skill owns no scripts.") + "\n" + END
        new = re.sub(re.escape(START) + r".*?" + re.escape(END), lambda m: block, t, flags=re.S)
        if new != t:
            if check:
                problems.append(f"{md.relative_to(KIT)}: scripts block out of date (run tests/gen_script_index.py)")
            else:
                md.write_text(new)
    for p in problems:
        print(p)
    print(f"index: {len(idx)} scripts, {len(by_skill)} skills, {len(problems)} problems")
    sys.exit(1 if (problems and check) or any("no such" in p or "no owner" in p for p in problems) else 0)


if __name__ == "__main__":
    main()
