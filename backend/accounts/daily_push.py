"""Daily push: "Today's #1: <title>" for the #1 Hot reel, to every device, at most once per device per day.

    python -m backend.accounts.daily_push [--dry-run] [--hour 9] [--api-base URL]

"Day" = the device's own local date (from its tz). With --hour H a device is only pushed when its local
clock says hour H, so an hourly timer delivers at H o'clock everywhere; without --hour any run may push.
Without FCM_SERVICE_ACCOUNT (or with --dry-run) it only logs, and records nothing.
"""
import argparse
import logging
import os
import sys
from datetime import datetime, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

import httpx

from .db import Db
from .push import ERROR, OK, UNREGISTERED, DryRunSender, PushSender, mask, sender_from_env

log = logging.getLogger("accounts.daily_push")
DEFAULT_API = "http://127.0.0.1:8787/v1"


def fetch_top_hot(api_base: str) -> dict:
    """{'paper_id', 'title'} of the #1 Hot reel, or None."""
    r = httpx.get(f"{api_base.rstrip('/')}/feed/hot", params={"limit": 1}, timeout=15,
                  headers={"User-Agent": "PaperReels-accounts/0.1"})
    r.raise_for_status()
    items = r.json().get("items") or []
    if not items:
        return None
    return {"paper_id": items[0]["paper_id"], "title": items[0]["title"]}


def local_time(tz: str, now: datetime):
    try:
        local = now.astimezone(ZoneInfo(tz))
    except Exception:
        local = now.astimezone(timezone.utc)
    return local.strftime("%Y-%m-%d"), local.hour


def message_for(top: dict):
    title = " ".join(top["title"].split())
    if len(title) > 120:
        title = title[:119].rstrip() + "…"
    return "PaperReels", f"Today's #1: {title}", {"paper_id": top["paper_id"]}


def run(db: Db, sender: PushSender, top: dict, now: datetime = None, hour: int = None) -> dict:
    now = now or datetime.now(timezone.utc)
    summary = {"sent": 0, "dropped": 0, "already_today": 0, "not_this_hour": 0, "failed": 0}
    if top is None:
        return {**summary, "no_reel": 1}
    title, body, data = message_for(top)
    for dev in db.all_devices():
        day, local_hour = local_time(dev["tz"], now)
        if dev["last_push_day"] == day:
            summary["already_today"] += 1
            continue
        if hour is not None and local_hour != hour:
            summary["not_this_hour"] += 1
            continue
        result = sender.send(dev["fcm_token"], title, body, data)
        if result == OK:
            summary["sent"] += 1
            if not sender.dry_run:
                db.mark_pushed(dev["fcm_token"], day)
        elif result == UNREGISTERED:
            summary["dropped"] += 1
            db.drop_device_token(dev["fcm_token"])
            log.info("dropped unregistered token %s", mask(dev["fcm_token"]))
        else:
            summary["failed"] += 1
    return summary


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--dry-run", action="store_true", help="only log, even if credentials exist")
    ap.add_argument("--hour", type=int, choices=range(24), help="push only devices whose local hour is this")
    ap.add_argument("--api-base", default=os.environ.get("PAPERTOK_API_BASE", DEFAULT_API))
    ap.add_argument("--data-dir", default=os.environ.get("ACCOUNTS_DATA_DIR"))
    args = ap.parse_args(argv)
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(name)s %(message)s")

    data_dir = Path(args.data_dir) if args.data_dir else Path(__file__).resolve().parents[1] / "data"
    db = Db(data_dir / "accounts.db")
    sender = DryRunSender() if args.dry_run else sender_from_env()
    try:
        top = fetch_top_hot(args.api_base)
    except (httpx.HTTPError, ValueError, KeyError) as e:
        log.error("could not read the Hot feed: %s", type(e).__name__)
        return 1
    mode = "DRY RUN" if sender.dry_run else "live"
    print(f"[{mode}] {run(db, sender, top, hour=args.hour)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
