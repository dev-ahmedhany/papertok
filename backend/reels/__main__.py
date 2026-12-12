"""CLI:  python -m backend.reels validate <files...>   |   python -m backend.reels todo [N]"""
import json
import os
import re
import sqlite3
import subprocess
import sys

from .validate import validate_file

HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.environ.get("REELS_DATA") or os.path.join(os.path.dirname(HERE), "data")  # REELS_DATA: use another data folder
DB = os.path.join(DATA, "papertok.db")
REELS = os.path.join(DATA, "reels")
ID_RE = re.compile(r"\b\d{4}\.\d{4,5}\b")


def load_abstract(paper_id):
    if not os.path.exists(DB):
        return None
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    try:
        row = con.execute("SELECT abstract FROM papers WHERE id=?", (paper_id,)).fetchone()
    finally:
        con.close()
    return row[0] if row else None


def cmd_validate(files):
    if not files:
        print("usage: validate <files...>")
        return 2
    bad = 0
    for path in files:
        pid = os.path.basename(path)[:-5]
        errs = validate_file(path, load_abstract(pid))
        if errs:
            bad += 1
            print(f"FAIL {path}")
            for e in errs:
                print(f"   - {e}")
        else:
            print(f"ok   {path}")
    print(f"{len(files) - bad}/{len(files)} valid")
    return 1 if bad else 0


def priority_ids():
    """Papers in writing order: hot top 40, trending top 40, new, then everything else."""
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    try:
        ids = []
        def add(sql):
            for (pid,) in con.execute(sql):
                if pid not in ids:
                    ids.append(pid)
        add("SELECT paper_id FROM feed_entries WHERE feed='hot' AND rank<40 ORDER BY rank")
        add("SELECT paper_id FROM feed_entries WHERE feed='trending' AND rank<40 ORDER BY rank")
        add("SELECT paper_id FROM feed_entries WHERE feed='new' ORDER BY rank, paper_id")
        add("SELECT paper_id FROM feed_entries ORDER BY feed, rank")
        return ids
    finally:
        con.close()


def pending_from_ingest():
    """agent 1's `python -m backend.ingest pending`, if it exists and prints ids."""
    root = os.path.dirname(os.path.dirname(HERE))
    if not os.path.exists(os.path.join(root, "backend", "ingest", "__main__.py")):
        return None
    try:
        out = subprocess.run([sys.executable, "-m", "backend.ingest", "pending"], cwd=root,
                             capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.TimeoutExpired):
        return None
    ids = ID_RE.findall(out.stdout) if out.returncode == 0 else []
    return ids or None


def cmd_todo(limit):
    if not os.path.exists(DB):
        return 0  # nothing ingested yet
    ids = None if os.environ.get("REELS_DATA") else pending_from_ingest()  # ingest knows only the default data folder
    if ids is None:
        have = {f[:-5] for f in os.listdir(REELS)} if os.path.isdir(REELS) else set()
        ids = [i for i in priority_ids() if i not in have]
    for pid in ids[:limit]:
        print(pid)
    return 0


def main(argv):
    if argv[:1] == ["validate"]:
        return cmd_validate(argv[1:])
    if argv[:1] == ["todo"]:
        return cmd_todo(int(argv[1]) if len(argv) > 1 else 10**9)
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
