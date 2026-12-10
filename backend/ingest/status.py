"""Read-only views of the database: the `pending` list and the `stats` summary."""

from collections import defaultdict

from .config import REELS_DIR, TRACKS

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


def stats(conn, reels_dir=REELS_DIR) -> dict:
    papers = conn.execute("SELECT COUNT(*) FROM papers").fetchone()[0]
    by_track = {row["track"]: row["n"] for row in conn.execute(
        "SELECT track, COUNT(*) AS n FROM papers GROUP BY track")}
    feeds = {row["feed"]: {"entries": row["n"], "fetched_at": row["last"]} for row in conn.execute(
        "SELECT feed, COUNT(*) AS n, MAX(fetched_at) AS last FROM feed_entries GROUP BY feed")}
    in_feeds = conn.execute("SELECT COUNT(DISTINCT paper_id) FROM feed_entries").fetchone()[0]
    reels = len(list(reels_dir.glob("*.json"))) if reels_dir.exists() else 0
    return {
        "papers": papers,
        "by_track": {t: by_track.get(t, 0) for t, _ in TRACKS},
        "feeds": feeds,
        "papers_in_feeds": in_feeds,
        "pending": len(pending(conn, reels_dir=reels_dir)),
        "reels": reels,
    }


def format_stats(s: dict) -> str:
    tracks = " · ".join(f"{t} {n}" for t, n in s["by_track"].items())
    lines = [
        f"papers    {s['papers']:>5}   {tracks}",
    ]
    for feed in ("hot", "trending", "new"):
        info = s["feeds"].get(feed)
        if info:
            lines.append(f"feed {feed:<9}{info['entries']:>4} entries   last run {info['fetched_at']}")
        else:
            lines.append(f"feed {feed:<9}   0 entries   never run")
    lines.append(f"reels     {s['reels']:>5} on disk   {s['pending']} of {s['papers_in_feeds']} feed papers pending")
    return "\n".join(lines)
