"""Command line.

python -m backend.ingest [--db PATH] run [--no-cache]
                                         pending [--limit N]
                                         stats
                                         reel-feed
                                         medrxiv --category C --from D [--to D]
                                         interest-sources [--days N]
                                         tag-interests
                                         openalex [--field N] [--from D] [--to D]
                                         tracks
                                         sample [--count N] [--dry-run]

--db (or the PAPERTOK_DB environment variable) picks the database. Its folder also holds
the cache and the reels, so a copy of the database runs in its own folder.
"""

import argparse
import os
import sys
from datetime import datetime, timezone
from pathlib import Path

from . import db, interest_sources, medrxiv, pipeline, reelfeed, sample, status, tagging
from .config import (
    ARXIV_TRACKS, DB_PATH, INTEREST_WINDOW_DAYS, MEDRXIV_BACKFILL_FROM, OPENALEX_BACKFILL_DAYS,
    OPENALEX_DENTISTRY, SAMPLE_TOTAL, alphaxiv_key,
)
from .net import Net


def _log(message: str) -> None:
    print(message, file=sys.stderr)  # stdout is reserved for `pending` ids and listings


def _db_path(flag: Path | None) -> Path:
    if flag is not None:
        return flag
    if os.environ.get("PAPERTOK_DB"):
        return Path(os.environ["PAPERTOK_DB"])
    return DB_PATH


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="python -m backend.ingest")
    parser.add_argument("--db", type=Path, default=None,
                        help="database file (default: $PAPERTOK_DB or backend/data/papertok.db)")
    sub = parser.add_subparsers(dest="command", required=True)

    run_cmd = sub.add_parser("run", help="fetch all feeds and store them")
    run_cmd.add_argument("--no-cache", action="store_true", help="ignore cached responses")

    pending_cmd = sub.add_parser("pending", help="paper ids without a reel, in priority order")
    pending_cmd.add_argument("--limit", type=int, default=None)

    sub.add_parser("stats", help="counts per track and feed")
    sub.add_parser("reel-feed", help="add every paper with a valid reel to the new feed")
    medrxiv_cmd = sub.add_parser("medrxiv", help="backfill medRxiv preprints for one category and date window")
    medrxiv_cmd.add_argument("--category", required=True, help='e.g. "dentistry and oral medicine"')
    medrxiv_cmd.add_argument("--from", dest="start", default=MEDRXIV_BACKFILL_FROM)
    medrxiv_cmd.add_argument("--to", dest="end", default=None, help="default: today")

    sources_cmd = sub.add_parser("interest-sources", help="medRxiv window and arXiv queries of every interest, then tag")
    sources_cmd.add_argument("--days", type=int, default=INTEREST_WINDOW_DAYS)

    openalex_cmd = sub.add_parser("openalex", help="backfill OpenAlex articles for one field (gate and daily cap)")
    openalex_cmd.add_argument("--field", type=int, default=OPENALEX_DENTISTRY)
    openalex_cmd.add_argument("--from", dest="start", default=None, help="default: 60 days ago")
    openalex_cmd.add_argument("--to", dest="end", default=None, help="default: today")

    sub.add_parser("tag-interests", help="retag every paper with the interests it matches")
    sub.add_parser("tracks", help="the arXiv archive tracks and their categories")

    sample_cmd = sub.add_parser("sample", help="about 100 recent papers across all arXiv archives")
    sample_cmd.add_argument("--count", type=int, default=SAMPLE_TOTAL)
    sample_cmd.add_argument("--dry-run", action="store_true",
                            help="print the picks; write nothing (no database, no cache)")

    args = parser.parse_args(argv)
    db_path = _db_path(args.db)
    data_dir = db_path.parent
    reels_dir = data_dir / "reels"

    if args.command == "tracks":
        for track_id, title, categories in ARXIV_TRACKS:
            print(f"{track_id:<8} {title} ({len(categories)} categories)")
            print(f"         {', '.join(categories)}")
        return 0

    if args.command == "sample":
        if args.dry_run:
            # Nothing is written: no database file, and no cache entries.
            picks, alloc, _ = sample.build_sample(Net(use_cache=False), args.count, log=_log)
            print(sample.format_picks(picks))
            print(_summary(alloc, len(picks)))
            return 0
        conn = db.connect(db_path)
        picks, alloc, _ = sample.build_sample(Net(cache_dir=data_dir / "cache"), args.count, log=_log)
        fetched_at = _now()
        db.upsert_papers(conn, picks, {}, fetched_at)
        db.replace_feed(conn, "sample", [r["id"] for r in picks], fetched_at)
        print(f"wrote {len(picks)} papers to the 'sample' feed in {db_path}")
        print(_summary(alloc, len(picks)))
        return 0

    conn = db.connect(db_path)

    if args.command == "run":
        net = Net(cache_dir=data_dir / "cache", use_cache=not args.no_cache)
        results = pipeline.run(net, conn, alphaxiv_key(), log=_log, reels_dir=reels_dir)
        for r in results:
            if r.ok:
                suffix = f"  ({r.note})" if r.note else ""
                print(f"{r.feed:<9} ok      {r.count:>4} entries{suffix}")
            else:
                print(f"{r.feed:<9} FAILED  {r.note}; previous rows kept")
        try:  # interest sources never change the feeds; a failure here is reported and nothing else
            interest_sources.run_all(net, conn, _now(), log=_log)
            counts = tagging.retag(conn)
            print("interests: " + (", ".join(f"{s} {n}" for s, n in sorted(counts.items())) or "no tags"))
        except Exception as exc:
            _log(f"interests: {type(exc).__name__}: {exc}")
        return 0 if any(r.ok for r in results) else 1

    if args.command == "medrxiv":
        net = Net(cache_dir=data_dir / "cache", use_cache=True)
        end = args.end or datetime.now(timezone.utc).date().isoformat()
        n = interest_sources.store_medrxiv(net, conn, args.category, args.start, end, _now())
        print(f"stored {n} medRxiv preprints ('{args.category}', {args.start}..{end}); no feeds changed")
        return 0

    if args.command == "openalex":
        from datetime import date, timedelta
        net = Net(cache_dir=data_dir / "cache")
        end = args.end or date.today().isoformat()
        start = args.start or (date.today() - timedelta(days=OPENALEX_BACKFILL_DAYS)).isoformat()
        n = interest_sources.store_openalex(net, conn, args.field, start, end, _now(), log=_log)
        print(f"stored {n} OpenAlex articles (field {args.field}, {start}..{end}); no feeds changed")
        return 0

    if args.command == "interest-sources":
        net = Net(cache_dir=data_dir / "cache")
        stored = interest_sources.run_all(net, conn, _now(), log=_log, days=args.days)
        print(f"medRxiv: {stored['medrxiv']}; OpenAlex: {stored['openalex']}; arXiv query hits: {stored['arxiv_query']}")
        counts = tagging.retag(conn)
        print("interest tags: " + (", ".join(f"{s} {n}" for s, n in sorted(counts.items())) or "none"))
        return 0

    if args.command == "tag-interests":
        counts = tagging.retag(conn)
        print("interest tags: " + (", ".join(f"{s} {n}" for s, n in sorted(counts.items())) or "none"))
        return 0

    if args.command == "reel-feed":
        added = reelfeed.add_reels_to_new(conn, reels_dir, _now())
        total = conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'new'").fetchone()[0]
        print(f"{added} papers with a reel added to the new feed; new feed now has {total} entries")
        return 0

    if args.command == "pending":
        for paper_id in status.pending(conn, limit=args.limit, reels_dir=reels_dir):
            print(paper_id)
        return 0

    if args.command == "stats":
        print(status.format_feed_stats(status.feed_stats(conn, reels_dir=reels_dir)))
        return 0

    return 2


def _summary(alloc: dict[str, int], total: int) -> str:
    parts = ", ".join(f"{track_id} {alloc[track_id]}" for track_id, _, _ in ARXIV_TRACKS)
    return f"{total} papers: {parts}"


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


if __name__ == "__main__":
    sys.exit(main())
