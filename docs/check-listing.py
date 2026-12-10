"""Prints the length of each store-listing field against its limit."""
import re, pathlib
t = pathlib.Path(__file__).with_name('store-listing.md').read_text()
rows = re.findall(r'^\| (.+?) \| (\d+) \| `?(.+?)`? \|$', t, re.M)
bad = 0
for name, lim, text in rows:
    n = len(text); ok = n <= int(lim); bad += not ok
    print(f'{"OK " if ok else "BAD"} {n:4}/{lim:>4}  {name}')
full = re.search(r'full description.*?```\n(.*?)```', t, re.S | re.I).group(1)
ok = len(full) <= 4000; bad += not ok
print(f'{"OK " if ok else "BAD"} {len(full):4}/4000  Play full description')
raise SystemExit(bad)
