"""One ingest run: fetch the three feeds, fill metadata, store, and replace each feed.

Each source is independent: if one fails it is logged and the others still run.
A failed feed keeps its previous rows.
"""

from dataclasses import dataclass
from datetime import datetime, timezone
from typing import Callable

from . import alphaxiv, arxiv, db, huggingface, reelfeed
from .config import (
    ARXIV_BATCH, NEW_CATEGORIES, NEW_FETCH_PER_CATEGORY, NEW_PER_TRACK, arxiv_track_of, track_of,
)

FEEDS = ("hot", "trending", "new")


@dataclass
class FeedResult:
    feed: str
    ok: bool
    count: int = 0
    note: str = ""


def newest_per_track(records: list[dict], per_track: int) -> list[dict]:
    """Keep the newest `per_track` papers of each track; newest overall first."""
    by_track: dict[str, list[dict]] = {}
    for r in sorted(records, key=lambda r: (r["published"], r["id"]), reverse=True):
        by_track.setdefault(r["track"], []).append(r)
    kept = [r for group in by_track.values() for r in group[:per_track]]
    return sorted(kept, key=lambda r: (r["published"], r["id"]), reverse=True)


def run(net, conn, api_key: str | None, log: Callable[[str], None] = print,
        reels_dir=None) -> list[FeedResult]:
    fetched_at = datetime.now(timezone.utc).isoformat(timespec="seconds")
    results: dict[str, FeedResult] = {}

    # 1. Hot on alphaXiv (ids only; metadata comes from arXiv below).
    hot_ids: list[str] = []
    try:
        hot_ids, skipped = alphaxiv.fetch_hot(net, api_key)
        results["hot"] = FeedResult("hot", True, note=f"{skipped} non-arXiv ids skipped")
    except Exception as exc:
        log(f"hot: {type(exc).__name__}: {exc}")
        results["hot"] = FeedResult("hot", False, note=f"{type(exc).__name__}: {exc}")

    # 2. Trending on Hugging Face: ids and upvotes; metadata from arXiv below.
    trending: list[tuple[str, int | None]] = []
    try:
        trending = huggingface.fetch_daily(net)
        results["trending"] = FeedResult("trending", True)
    except Exception as exc:
        log(f"trending: {type(exc).__name__}: {exc}")
        results["trending"] = FeedResult("trending", False, note=f"{type(exc).__name__}: {exc}")
    upvotes = {paper_id: votes for paper_id, votes in trending}

    # 3. New: newest per arXiv category, with full metadata.
    candidates: dict[str, dict] = {}
    failed_categories: list[str] = []
    for category in NEW_CATEGORIES:
        try:
            for record in arxiv.search_category(net, category, NEW_FETCH_PER_CATEGORY):
                candidates.setdefault(record["id"], record)
        except Exception as exc:
            failed_categories.append(category)
            log(f"new ({category}): {type(exc).__name__}: {exc}")
    for record in candidates.values():
        _set_tracks(record)
    new_selected = newest_per_track(list(candidates.values()), NEW_PER_TRACK)
    # A partial New feed would silently drop whole tracks, so it is all or nothing.
    if failed_categories:
        names = ", ".join(failed_categories[:3]) + (" …" if len(failed_categories) > 3 else "")
        results["new"] = FeedResult(
            "new", False,
            note=f"{len(failed_categories)} of {len(NEW_CATEGORIES)} categories failed ({names})")
    else:
        results["new"] = FeedResult("new", True, note=f"{len(NEW_CATEGORIES)}/{len(NEW_CATEGORIES)} categories answered")

    # 4. Metadata for alphaXiv and Hugging Face ids we have not stored yet.
    known = db.known_paper_ids(conn)
    new_ids = {r["id"] for r in new_selected}
    wanted = [i for i in dict.fromkeys(hot_ids + [p for p, _ in trending])
              if i not in known and i not in new_ids]
    looked_up: list[dict] = []
    lookup_failed = 0
    for start in range(0, len(wanted), ARXIV_BATCH):
        batch = wanted[start:start + ARXIV_BATCH]
        try:
            looked_up.extend(arxiv.lookup_batch(net, batch))
        except Exception as exc:
            lookup_failed += len(batch)
            log(f"arXiv lookup ({len(batch)} ids): {type(exc).__name__}: {exc}")
    for record in looked_up:
        _set_tracks(record)

    # 5. Store papers (new + looked up), then replace each feed.
    records = new_selected + [r for r in looked_up if r["id"] not in new_ids]
    db.upsert_papers(conn, records, upvotes, fetched_at)
    stored = db.known_paper_ids(conn)

    if results["hot"].ok:
        ids = [i for i in hot_ids if i in stored]
        db.replace_feed(conn, "hot", ids, fetched_at)
        results["hot"].count = len(ids)
        results["hot"].note += _dropped_note(len(hot_ids) - len(ids))
    if results["trending"].ok:
        ids = [i for i, _ in trending if i in stored]
        db.replace_feed(conn, "trending", ids, fetched_at)
        results["trending"].count = len(ids)
        results["trending"].note += _dropped_note(len(trending) - len(ids))
    if results["new"].ok:
        ids = [r["id"] for r in new_selected]
        db.replace_feed(conn, "new", ids, fetched_at)
        results["new"].count = len(ids)
    if lookup_failed:
        log(f"{lookup_failed} ids had no arXiv metadata this run")
    if reels_dir is not None:
        added = reelfeed.add_reels_to_new(conn, reels_dir, fetched_at)
        if added:
            log(f"{added} papers with a reel added to the new feed")

    return [results[f] for f in FEEDS]


def _set_tracks(record: dict) -> None:
    """Both tracks come from the primary category: the app's six tracks and the arXiv archive track."""
    record["track"] = track_of(record["primary_category"])
    record["arxiv_track"] = arxiv_track_of(record["primary_category"])


def _dropped_note(dropped: int) -> str:
    return f"; {dropped} dropped (no arXiv metadata)" if dropped else ""
