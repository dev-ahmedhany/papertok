"""List the interests and say whether each one has enough reels to be shown.

  python -m backend.api.interests list
  python -m backend.api.interests show <slug-or-alias>
"""
import sys
from pathlib import Path

from backend import interests

from .app import DATA_DIR, Store


def main(argv: list, data_dir=None) -> int:
    store = Store(Path(data_dir or DATA_DIR))
    cmd = argv[0] if argv else "list"
    if cmd == "list":
        print(f"{'slug':<16}{'reels':>6}{'min':>5}  ready  title")
        for d in interests.enabled():
            info = store.interest_info(d)
            print(f"{d['slug']:<16}{info['reels']:>6}{d.get('min_reels', 10):>5}  {'yes' if info['ready'] else 'NO':<5}  {d['title']}")
        return 0
    if cmd == "show" and len(argv) == 2:
        d = interests.definition(argv[1])
        if not d:
            print(f"unknown or disabled interest: {argv[1]}", file=sys.stderr)
            return 1
        rows = store.interest_rows(d["slug"])
        info = store.interest_info(d)
        by_source = {}
        for r in rows:
            src = r["source"] if "source" in r.keys() and r["source"] else "arxiv"
            by_source[src] = by_source.get(src, 0) + 1
        print(f"{d['slug']}  ({d['title']}; aliases: {', '.join(d.get('aliases', [])) or '-'})")
        print(f"  link:    https://paperreels.zadcode.com/{d['slug']}")
        print(f"  papers:  {len(rows)} tagged " + ", ".join(f"{n} {s}" for s, n in sorted(by_source.items())))
        print(f"  reels:   {info['reels']} (needs {d.get('min_reels', 10)})  ready: {'yes' if info['ready'] else 'NO'}")
        return 0
    print("usage: python -m backend.api.interests list | show <slug>", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
