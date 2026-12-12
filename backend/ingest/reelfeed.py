"""Put every paper that has a valid reel into the 'new' feed.

The run rebuilds the New feed from arXiv each time, so papers added any other way (sample picks,
archive backfills) would drop out. This step runs after the feeds, so they stay. Papers already
in the New feed keep their place; the rest are added after them, newest first.

Hot and trending are not touched: they are alphaXiv's and Hugging Face's lists, and a paper
belongs there only if that source ranked it.
"""

import json
from pathlib import Path

from ..reels.validate import validate_reel


def reel_is_valid(path: Path, abstract: str | None) -> bool:
    try:
        reel = json.loads(path.read_text(encoding="utf-8"))
        return not validate_reel(reel, abstract)
    except (OSError, ValueError):
        return False


def add_reels_to_new(conn, reels_dir: Path, fetched_at: str) -> int:
    """Append every paper with a valid reel that is not in the New feed. Returns how many were added."""
    # Only arXiv papers: medRxiv papers stay out of every feed (old apps link them as arxiv.org).
    rows = conn.execute("SELECT id, abstract, published FROM papers WHERE source = 'arxiv'").fetchall()
    in_new = {r["paper_id"] for r in conn.execute("SELECT paper_id FROM feed_entries WHERE feed = 'new'")}
    if not reels_dir.is_dir():
        return 0
    candidates = [r for r in rows
                  if r["id"] not in in_new and (reels_dir / f"{r['id']}.json").is_file()
                  and reel_is_valid(reels_dir / f"{r['id']}.json", r["abstract"])]
    candidates.sort(key=lambda r: (r["published"], r["id"]), reverse=True)

    conn.execute("BEGIN")
    try:
        rank = conn.execute("SELECT COALESCE(MAX(rank), -1) + 1 FROM feed_entries WHERE feed = 'new'").fetchone()[0]
        for r in candidates:
            conn.execute("INSERT INTO feed_entries (feed, paper_id, rank, fetched_at) VALUES ('new', ?, ?, ?)",
                         (r["id"], rank, fetched_at))
            rank += 1
        conn.execute("COMMIT")
    except Exception:
        conn.execute("ROLLBACK")
        raise
    return len(candidates)
