import sys, json, collections, re
t = open(sys.argv[1]).read()
toks = [x.strip() for x in t.replace('\t','\n').split('\n')]
toks = [x for x in toks if x]
start = toks.index('Reviewed') + 1
rows, cur, odd = [], [], []
for x in toks[start:]:
    cur.append(x)
    if re.fullmatch(r'\d+\s*\w+ ago', x):
        if len(cur) == 6: rows.append(cur)
        elif len(cur) == 5: rows.append([cur[0], cur[1], '', *cur[2:]])
        else: odd.append(cur)
        cur = []
print("rows parsed:", len(rows), "| odd:", odd[:5], "| trailing:", cur[:15])
json.dump(rows, open(sys.argv[2], 'w'), indent=0)
print("By ruleset:", dict(collections.Counter(r[3] for r in rows)))
print("\nBy type:"); [print(f"  {n:4} {k}") for k, n in collections.Counter(r[1] for r in rows).most_common()]
print("\nBy class:"); [print(f"  {n:4} {k or '(blank)'}") for k, n in sorted(collections.Counter(r[2] for r in rows).items())]
