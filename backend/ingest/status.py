"""Read-only views of the database: the `pending` list and the per-feed `stats` table."""

from collections import defaultdict

from .config import REELS_DIR

FEEDS = ("hot", "trending", "new")
INF = float("inf")


def pending(conn, limit: int | None = None, reels_dir=REELS_DIR) -> list[str]:
    """Paper ids in any feed with no reel file yet. Order: hot rank, then trending rank, then new rank."""
    ranks: dict[str, dict[str, int]] = defaultdict(dict)
    for row in conn.execute("SELECT feed, paper_id, rank FROM feed_entries"):
        ranks[row["paper_id"]][row["feed"]] = row["rank"]

    todo = [pid for pid in ranks if not (reels_dir / f"{pid}.json").exists()]
    todo.sort(key=lambda pid: (
        ranks[pid].get("hot", INF),
        ranks[pid].get("trending", INF),
        ranks[pid].get("new", INF),
        pid,
    ))
    return todo[:limit] if limit else todo


def feed_stats(conn, reels_dir=REELS_DIR) -> list[dict]:
    """Per feed: entries, how many have a reel file, how many are missing one, last run."""
    have_reel = {p.stem for p in reels_dir.glob("*.json")} if reels_dir.exists() else set()
    stats = {f: {"feed": f, "entries": 0, "with_reel": 0, "missing_reel": 0, "last_run": None}
             for f in FEEDS}
    for row in conn.execute("SELECT feed, paper_id, fetched_at FROM feed_entries"):
        s = stats.get(row["feed"])
        if s is None:
            continue  # other feeds (e.g. the arXiv `sample` feed) have no row in this table
        s["entries"] += 1
        if row["paper_id"] in have_reel:
            s["with_reel"] += 1
        else:
            s["missing_reel"] += 1
        if s["last_run"] is None or row["fetched_at"] > s["last_run"]:
            s["last_run"] = row["fetched_at"]
    return [stats[f] for f in FEEDS]


def format_feed_stats(rows: list[dict]) -> str:
    lines = [f"{'feed':<10}{'entries':>8}{'with reel':>11}{'missing reel':>14}   last run (UTC)"]
    for r in rows:
        last = r["last_run"] or "never"
        lines.append(f"{r['feed']:<10}{r['entries']:>8}{r['with_reel']:>11}{r['missing_reel']:>14}   {last}")
    return "\n".join(lines)
