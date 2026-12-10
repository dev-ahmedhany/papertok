"""Command line: python -m backend.ingest run | pending [--limit N] | stats"""

import argparse
import sys

from . import db, pipeline, status
from .config import alphaxiv_key
from .net import Net


def _log(message: str) -> None:
    print(message, file=sys.stderr)  # stdout is reserved for `pending` ids


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="python -m backend.ingest")
    sub = parser.add_subparsers(dest="command", required=True)

    run_cmd = sub.add_parser("run", help="fetch all feeds and store them")
    run_cmd.add_argument("--no-cache", action="store_true", help="ignore cached responses")

    pending_cmd = sub.add_parser("pending", help="paper ids without a reel, in priority order")
    pending_cmd.add_argument("--limit", type=int, default=None)

    sub.add_parser("stats", help="counts per track and feed")

    args = parser.parse_args(argv)
    conn = db.connect()

    if args.command == "run":
        results = pipeline.run(Net(use_cache=not args.no_cache), conn, alphaxiv_key(), log=_log)
        for r in results:
            if r.ok:
                suffix = f"  ({r.note})" if r.note else ""
                print(f"{r.feed:<9} ok      {r.count:>4} entries{suffix}")
            else:
                print(f"{r.feed:<9} FAILED  {r.note}; previous rows kept")
        return 0 if any(r.ok for r in results) else 1

    if args.command == "pending":
        for paper_id in status.pending(conn, limit=args.limit):
            print(paper_id)
        return 0

    if args.command == "stats":
        print(status.format_feed_stats(status.feed_stats(conn)))
        return 0

    return 2
