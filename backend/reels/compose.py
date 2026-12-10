"""Helpers the reel writer uses to turn a short script into a full reel file.

The WORDS of every reel are written by hand (by the language model); this module only fills the
mechanical fields from the database (authors, track, dates, links) and validates the result.

    from backend.reels.compose import write_reel, H, P, S, C, St, W, O
    write_reel("2612.12474", "violet", "🧠", [H("..."), P("psychology", "Title", "Text"), ..., O()])
"""
import json
import os
import re
import sqlite3

from .validate import validate_reel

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
def O(text="Read the paper", ms=3000): return {"type": "outro", "text": text, "ms": ms}


def _paper(pid):
    con = sqlite3.connect(f"file:{DB}?mode=ro", uri=True)
    try:
        return con.execute("SELECT title, authors, abstract, primary_category, track, published "
                           "FROM papers WHERE id=?", (pid,)).fetchone()
    finally:
        con.close()


def plain_title(t):
    """Titles from arXiv can hold LaTeX ($...$); the reel must be plain text."""
    t = re.sub(r"\\(?:rm|mathrm|mathbb|text|emph|textbf|mathcal)\s*\{([^{}]*)\}", r"\1", t)
    t = t.replace("$", "").replace("\\", "").replace("{", "").replace("}", "")
    return " ".join(t.split())


def write_reel(pid, accent, emoji, scenes):
    """Write backend/data/reels/<pid>.json. Returns the list of validation errors ([] = ok)."""
    row = _paper(pid)
    if row is None:
        return [f"{pid}: not in the database"]
    title, authors, abstract, category, track, published = row
    names = [a.strip() for a in json.loads(authors) if re.search(r"\w", a)]
    reel = {
        "schema": 1, "paper_id": pid, "lang": "en", "title": plain_title(title),
        "authors": names[:3], "more_authors": max(0, len(names) - 3),
        "track": track, "category": category, "published": published[:10],
        "accent": accent, "emoji": emoji, "scenes": scenes,
        "links": {"arxiv": f"https://arxiv.org/abs/{pid}", "pdf": f"https://arxiv.org/pdf/{pid}",
                  "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}"},
    }
    errs = validate_reel(reel, abstract)
    if not errs:
        os.makedirs(OUT, exist_ok=True)
        with open(os.path.join(OUT, f"{pid}.json"), "w", encoding="utf-8") as f:
            json.dump(reel, f, ensure_ascii=False, indent=2)
            f.write("\n")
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
