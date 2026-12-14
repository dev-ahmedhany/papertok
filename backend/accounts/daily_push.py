"""Daily push: one reel title per device, at most once per device per day.

What each device gets (wave 8), worded in the device's app language (devices.lang; the lead-in is translated,
the paper title stays in its own language, as everywhere in the app):
  - no likes and no interest        -> "Today's #1: <title>"   the #1 Hot reel for that language (its voiced
                                       reels come first, so the reel opens in the device's language when it can)
  - likes and/or a chosen interest  -> "For you: <title>" / "<Interest> today: <title>"   the top of that person's
                                       For you ranking (never something they already liked or saved)
Only the paper's own title is used: no verbs added, no advice, no teaser. Max 90 characters of title.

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

from backend import i18n, interests

from .db import Db
from .push import ERROR, OK, UNREGISTERED, DryRunSender, PushSender, mask, sender_from_env

log = logging.getLogger("accounts.daily_push")
DEFAULT_API = "http://127.0.0.1:8787/v1"


def fetch_top_hot(api_base: str, lang: str = "en") -> dict:
    """{'paper_id', 'title'} of the #1 Hot reel for that language, or None."""
    params = {"limit": 1} if lang == "en" else {"limit": 1, "lang": lang}
    r = httpx.get(f"{api_base.rstrip('/')}/feed/hot", params=params, timeout=15,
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


# The lead-in per language: (Hot #1, For you, "<interest> today"). "For you" is the app's own tab name.
LEADS = {
    "en": ("Today's #1", "For you", "{name} today"),
    "es": ("El n.º 1 de hoy", "Para ti", "{name} hoy"),
    "fr": ("Le n° 1 du jour", "Pour vous", "{name} aujourd'hui"),
    "pt": ("O nº 1 de hoje", "Para você", "{name} hoje"),
    "it": ("Il n. 1 di oggi", "Per te", "{name} oggi"),
    "de": ("Heute auf Platz 1", "Für dich", "{name} heute"),
    "hi": ("आज का नंबर 1", "आपके लिए", "{name} आज"),
    "ja": ("今日の1位", "おすすめ", "今日の{name}"),
    "zh": ("今日第1名", "推荐", "今日{name}"),
    "ar": ("الأول اليوم", "لك", "{name} اليوم"),
}
LABELS = {"dentistry"}      # interests with their own lead-in ("Dentistry today"); any other interest: "For you"


def lead_for(kind: str, lang: str = "en", interest: str = None) -> str:
    """kind = "top" | "for_you" | "interest" (then `interest` is the slug, named in the catalog's language)."""
    top, for_you, named = LEADS.get(lang, LEADS["en"])
    if kind == "top":
        return top
    if kind == "interest" and interest in LABELS:
        d = interests.definition(interest) or {}
        name = ((d.get("i18n") or {}).get(lang) or {}).get("title") or d.get("title")
        if name:
            return named.format(name=name)
    return for_you


def message_for(top: dict, lead: str = "Today's #1", lang: str = "en"):
    title = " ".join(top["title"].split()).rstrip(":;,. ")
    if len(title) > 90:
        cut = title[:89].rsplit(" ", 1)[0] if " " in title[:89] else title[:89]
        title = cut.rstrip(":;,. -") + "…"
    sep = "：" if lang in ("ja", "zh") else ": "
    return "PaperReels", f"{lead}{sep}{title}", {"paper_id": top["paper_id"]}


def personal_top(db: Db, dev, recommend) -> tuple:
    """(top, lead) for a device: its owner's For you #1 when they have likes or interests, else (None, None).
    recommend(liked, seen, interests) -> first reel dict {'paper_id','title'} or None (HTTP in production)."""
    acc, lang = dev["account_id"], dev_lang(dev)
    liked = [p for p, _ in db.get_likes(acc)]
    chosen = db.get_interests(acc)
    if not liked and not chosen:
        return None, None
    top = recommend(liked[:100], liked + list(db.get_saved(acc)), chosen, lang)
    if not top:
        return None, None
    lead = lead_for("interest", lang, chosen[0]) if chosen and not liked else lead_for("for_you", lang)
    return top, lead


def dev_lang(dev) -> str:
    try:
        return i18n.parse_lang(dev["lang"])
    except (IndexError, KeyError):
        return i18n.SOURCE


def make_recommender(accounts_base: str):
    def recommend(liked, seen, interests, lang="en"):
        try:
            r = httpx.post(f"{accounts_base.rstrip('/')}/v1/recommend", timeout=30,
                           json={"liked": liked, "seen": seen[:500], "interests": interests, "limit": 1,
                                 "sv": 2 if interests else 0, "lang": lang},
                           headers={"User-Agent": "PaperReels-accounts/0.1"})
            r.raise_for_status()
            items = r.json().get("items") or []
        except (httpx.HTTPError, ValueError):
            return None
        return {"paper_id": items[0]["paper_id"], "title": items[0]["title"]} if items else None
    return recommend


def run(db: Db, sender: PushSender, top, now: datetime = None, hour: int = None, recommend=None) -> dict:
    """top = the Hot #1 {'paper_id','title'} for everybody, or a function lang -> that language's Hot #1."""
    now = now or datetime.now(timezone.utc)
    summary = {"sent": 0, "dropped": 0, "already_today": 0, "not_this_hour": 0, "failed": 0}
    top_for = top if callable(top) else (lambda lang: top)
    tops = {}

    def hot(lang):
        if lang not in tops:
            tops[lang] = top_for(lang) or (hot(i18n.SOURCE) if lang != i18n.SOURCE else None)
        return tops[lang]

    if hot(i18n.SOURCE) is None:
        return {**summary, "no_reel": 1}
    for dev in db.all_devices():
        day, local_hour = local_time(dev["tz"], now)
        if dev["last_push_day"] == day:
            summary["already_today"] += 1
            continue
        if hour is not None and local_hour != hour:
            summary["not_this_hour"] += 1
            continue
        lang = dev_lang(dev)
        t, b, d = message_for(hot(lang), lead_for("top", lang), lang)
        if recommend is not None:
            mine, lead = personal_top(db, dev, recommend)
            if mine:
                _, b, d = message_for(mine, lead, lang)
        result = sender.send(dev["fcm_token"], t, b, d)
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
    ap.add_argument("--accounts-base", default=os.environ.get("PAPERTOK_ACCOUNTS_BASE", "http://127.0.0.1:8791"))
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

    def top_for(lang):
        if lang == i18n.SOURCE:
            return top
        try:
            return fetch_top_hot(args.api_base, lang)
        except (httpx.HTTPError, ValueError, KeyError):
            return None                         # that language falls back to the English Hot #1
    mode = "DRY RUN" if sender.dry_run else "live"
    recommend = make_recommender(args.accounts_base)
    print(f"[{mode}] {run(db, sender, top_for if top else None, hour=args.hour, recommend=recommend)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
