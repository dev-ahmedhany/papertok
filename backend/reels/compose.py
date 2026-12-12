"""Helpers the reel writer uses to turn a short script into a full reel file.

The WORDS of every reel are written by hand (by the language model); this module only fills the
mechanical fields from the database (authors, track, dates, links) and validates the result.

    from backend.reels.compose import write_reel, H, P, S, C, St, W, O
    write_reel("2612.12474", "violet", "🧠", [H("..."), P("psychology", "Title", "Text"), ..., O()])
"""
import json
import os
import re
import shutil
import sqlite3

from .validate import ID_RE as ID_ARXIV, validate_reel

DATA = os.environ.get("REELS_DATA") or os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data")  # REELS_DATA: use another data folder
DB = os.path.join(DATA, "papertok.db")
OUT = os.path.join(DATA, "reels")

# default durations (ms); each can be overridden with ms=...
def H(text, ms=3500): return {"type": "hook", "text": text, "ms": ms}
def P(icon, title, text, ms=5000): return {"type": "point", "icon": icon, "title": title, "text": text, "ms": ms}
def S(value, label, ms=4000): return {"type": "stat", "value": value, "label": label, "ms": ms}
def C(before, after, before_label="Before", after_label="Now", ms=5000):
    return {"type": "compare", "before_label": before_label, "before": before,
            "after_label": after_label, "after": after, "ms": ms}
def St(title, items, ms=5000): return {"type": "steps", "title": title, "items": items, "ms": ms}
def W(text, ms=4500): return {"type": "why", "text": text, "ms": ms}
def N(type, caption, ms=5000, **fields):
    """A scene from the newer families (explain, story, meta, charts, science...): N("tldr", "Caption", points=[...])."""
    return {"type": type, "ms": ms, **fields, "caption": caption}
def O(text="Read the paper", ms=3000): return {"type": "outro", "text": text, "ms": ms}


def plain_title(t):
    """Titles from arXiv can hold LaTeX ($...$); the reel must be plain text."""
    t = re.sub(r"\\(?:rm|mathrm|mathbb|text|emph|textbf|mathcal)\s*\{([^{}]*)\}", r"\1", t)
    t = t.replace("$", "").replace("\\", "").replace("{", "").replace("}", "")
    return " ".join(t.split())


def _paper(pid):
    """The paper's row as a dict (source and paper_url included when the database has those columns)."""
    if not os.path.exists(DB):
        return None
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    try:
        cols = {r[1] for r in con.execute("PRAGMA table_info(papers)")}
        extra = ", ".join(f"{c} AS {c}" for c in ("source", "paper_url") if c in cols)
        row = con.execute("SELECT title, authors, abstract, primary_category AS category, track, published"
                          + (", " + extra if extra else "") + " FROM papers WHERE id=?", (pid,)).fetchone()
        return dict(row) if row else None
    finally:
        con.close()


def write_reel(pid, accent, emoji, scenes, meta=None, out=None, backup_dir=None):
    """Write <data>/reels/<pid>.json. Returns the list of validation errors ([] = ok).

    The paper comes from the database; `meta` (same keys, authors as a list) is only for a paper that is not
    in the database yet. Papers from other sources (medrxiv-..., openalex-W...) link to their own page."""
    row = _paper(pid)
    if row is None and meta:
        row = {"track": "science", "source": "openalex", **meta, "authors": json.dumps(meta["authors"])}
    if row is None:
        return [f"{pid}: not in the database"]
    names = [a.strip() for a in json.loads(row["authors"]) if re.search(r"\w", a)]
    if ID_ARXIV.match(pid):
        links = {"arxiv": f"https://arxiv.org/abs/{pid}", "pdf": f"https://arxiv.org/pdf/{pid}",
                 "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}"}
    else:
        links = {"paper": row.get("paper_url") or ""}
    reel = {
        "schema": 1, "paper_id": pid, "lang": "en", "title": plain_title(row["title"]),
        "authors": names[:3], "more_authors": max(0, len(names) - 3),
        "track": row["track"], "category": row["category"], "published": row["published"][:10],
        "accent": accent, "emoji": emoji, "scenes": scenes, "links": links,
    }
    errs = validate_reel(reel, row["abstract"])
    if not errs:
        folder = out or OUT
        os.makedirs(folder, exist_ok=True)
        path = os.path.join(folder, f"{pid}.json")
        if backup_dir and os.path.exists(path):  # wave 7 rule: keep the old reel once, before the first overwrite
            os.makedirs(backup_dir, exist_ok=True)
            keep = os.path.join(backup_dir, f"{pid}.json")
            if not os.path.exists(keep):
                shutil.copy2(path, keep)
        tmp = path + ".tmp"  # atomic: readers never see half a file
        with open(tmp, "w", encoding="utf-8") as fh:
            json.dump(reel, fh, ensure_ascii=False, indent=2)
            fh.write("\n")
        os.replace(tmp, path)
    return errs


def run_batch(reels):
    """reels: list of (pid, accent, emoji, scenes). Prints errors and the progress line."""
    ok = 0
    for pid, accent, emoji, scenes in reels:
        errs = write_reel(pid, accent, emoji, scenes)
        if errs:
            print(f"FAIL {pid}")
            for e in errs:
                print("   -", e)
        else:
            ok += 1
    done = len([f for f in os.listdir(OUT) if f.endswith(".json")])
    print(f"batch: {len(reels)} written / {ok} valid  |  total reels on disk: {done}")


def run_wave7(reels, agent="agent2"):
    """Wave 7 rewrite: back up first, write atomically, log the id in ~/coord/wave7/<agent>.done.
    reels: list of (pid, accent, emoji, scenes). Skips a paper another agent already logged."""
    home = os.path.expanduser("~")
    done_dir = os.path.join(home, "coord", "wave7")
    os.makedirs(done_dir, exist_ok=True)
    taken = set()
    for fn in os.listdir(done_dir):
        if fn.endswith(".done") and fn != f"{agent}.done":
            taken |= {l.strip() for l in open(os.path.join(done_dir, fn))}
    mine = os.path.join(done_dir, f"{agent}.done")
    mine_ids = {l.strip() for l in open(mine)} if os.path.exists(mine) else set()
    backup = os.path.join(DATA, "reels-wave7-backup")
    ok = 0
    for pid, accent, emoji, scenes in reels:
        if pid in taken:
            print(f"SKIP {pid}: another agent already rewrote it")
            continue
        errs = write_reel(pid, accent, emoji, scenes, backup_dir=backup)
        if errs:
            print(f"FAIL {pid}")
            for e in errs:
                print("   -", e)
            continue
        ok += 1
        if pid not in mine_ids:
            with open(mine, "a") as fh:
                fh.write(pid + "\n")
            mine_ids.add(pid)
    print(f"wave7: {len(reels)} given / {ok} written")
