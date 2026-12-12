"""Papers from the interest sources in catalog/interests/*.json: medRxiv categories and arXiv queries.

Interest papers are stored like any other paper. They enter no feed (see reelfeed.py: only arXiv
papers reach the New feed; hot, trending and the track feeds come from the feed pipeline only).
"""

import json
from datetime import date, timedelta

from . import arxiv, db, medrxiv
from .config import ARXIV_QUERY_HITS, INTEREST_DIR, INTEREST_WINDOW_DAYS
from .config import arxiv_track_of, track_of


def enabled_interests(directory=INTEREST_DIR) -> list[dict]:
    """Interest files that are not retired. A retired slug keeps its file; only "disabled" changes."""
    found = []
    for path in sorted(directory.glob("*.json")):
        data = json.loads(path.read_text(encoding="utf-8"))
        if not data.get("disabled"):
            found.append(data)
    return found


def _arxiv_tracks(records: list[dict]) -> list[dict]:
    for r in records:
        r["track"] = track_of(r["primary_category"])
        r["arxiv_track"] = arxiv_track_of(r["primary_category"])
    return records


def store_medrxiv(net, conn, category: str, start: str, end: str, fetched_at: str) -> int:
    records = medrxiv.records_for_window(net, category, start, end)
    db.upsert_papers(conn, records, {}, fetched_at)
    return len(records)


def store_arxiv_query(net, conn, query: str, fetched_at: str) -> int:
    records = _arxiv_tracks(arxiv.search_query(net, query, ARXIV_QUERY_HITS))
    db.upsert_papers(conn, records, {}, fetched_at)
    return len(records)


def run_all(net, conn, fetched_at: str, log=print, directory=INTEREST_DIR, days=INTEREST_WINDOW_DAYS) -> dict:
    """Hourly: the last `days` days of every enabled medRxiv category, and the newest hits of every arXiv query."""
    today = date.today()
    start = (today - timedelta(days=days)).isoformat()
    end = today.isoformat()
    stored = {"medrxiv": 0, "arxiv_query": 0}
    for interest in enabled_interests(directory):
        slug = interest["slug"]
        for category in interest.get("sources", {}).get("medrxiv", []):
            try:
                n = store_medrxiv(net, conn, category, start, end, fetched_at)
                stored["medrxiv"] += n
                log(f"{slug}: medrxiv '{category}' {start}..{end}: {n} preprints")
            except Exception as exc:  # one source failing must not stop the others
                log(f"{slug}: medrxiv '{category}' FAILED: {type(exc).__name__}: {exc}")
        query = interest.get("sources", {}).get("arxiv_query")
        if query:
            try:
                n = store_arxiv_query(net, conn, query, fetched_at)
                stored["arxiv_query"] += n
                log(f"{slug}: arXiv query: {n} hits")
            except Exception as exc:
                log(f"{slug}: arXiv query FAILED: {type(exc).__name__}: {exc}")
    return stored
