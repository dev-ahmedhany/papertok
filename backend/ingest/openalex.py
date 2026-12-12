"""OpenAlex: open-access dental articles (field 35, Dentistry), with a quality gate and a daily cap.

A paper's id is "openalex-" plus the OpenAlex work id, e.g. openalex-W7135200035. Its track is
science, its primary_category is openalex:Dentistry/<topic>, and it enters no feed (interest feeds only).

Two ways in:
- fetch_window: the gate and the daily cap apply (the hourly and backfill runs);
- store_works: the 18 old-project papers are stored whatever the gate says.
"""

import json
import re
from collections import defaultdict

from .config import (
    OPENALEX_API, OPENALEX_DENTISTRY, OPENALEX_MIN_ABSTRACT, OPENALEX_MIN_H_INDEX, OPENALEX_PER_DAY,
    OPENALEX_PER_PAGE,
)
from .licenses import license_name

# Errata, protocols, editorials and letters: skipped even when OpenAlex calls them articles.
NOT_ARTICLES = re.compile(
    r"\b(erratum|corrigendum|correction|retraction|retracted|editorial|protocol|letter to the editor|"
    r"expression of concern|author reply|reply to)\b", re.I)


def abstract_from_index(index: dict | None) -> str:
    """Rebuild the text from OpenAlex's abstract_inverted_index: {word: [positions]}."""
    if not index:
        return ""
    words: dict[int, str] = {}
    for word, positions in index.items():
        for pos in positions:
            words[pos] = word
    return " ".join(words[p] for p in sorted(words))


def work_id(work: dict) -> str:
    return work["id"].rsplit("/", 1)[-1]  # "https://openalex.org/W7135200035" -> "W7135200035"


def venue_of(work: dict) -> str | None:
    source = (work.get("primary_location") or {}).get("source") or {}
    return source.get("id", "").rsplit("/", 1)[-1] or None


def fetch_works(net, field: int, start: str, end: str) -> list[dict]:
    """Open-access dental articles published between start and end (YYYY-MM-DD), newest first."""
    filter_ = (f"primary_topic.field.id:{field},is_oa:true,type:article,has_abstract:true,"
               f"from_publication_date:{start},to_publication_date:{end}")
    works: list[dict] = []
    page = 1
    while True:
        data = json.loads(net.get(f"{OPENALEX_API}/works", params={
            "filter": filter_, "per_page": OPENALEX_PER_PAGE, "page": page,
            "sort": "publication_date:desc"}))
        results = data.get("results", [])
        works.extend(results)
        total = int((data.get("meta") or {}).get("count") or 0)
        if not results or page * OPENALEX_PER_PAGE >= total:
            return works
        page += 1


def venue_h_index(net, source_id: str) -> tuple[int, bool]:
    """(h-index, in DOAJ) of a venue. Cached by Net like every other response."""
    data = json.loads(net.get(f"{OPENALEX_API}/sources/{source_id}"))
    stats = data.get("summary_stats") or {}
    return int(stats.get("h_index") or 0), bool(data.get("is_in_doaj"))


def gate_reason(work: dict, venue: tuple[int, bool] | None) -> str | None:
    """Why a work is dropped, or None if it passes the quality gate."""
    title = " ".join((work.get("title") or "").split())
    abstract = abstract_from_index(work.get("abstract_inverted_index"))
    if work.get("language") != "en":
        return "not English"
    if len(abstract) < OPENALEX_MIN_ABSTRACT:
        return "abstract too short"
    if NOT_ARTICLES.search(title):
        return "erratum, protocol, editorial or letter"
    if venue is None:
        return "no venue"
    h_index, in_doaj = venue
    if not in_doaj and h_index < OPENALEX_MIN_H_INDEX:
        return f"venue not in DOAJ and h-index {h_index} < {OPENALEX_MIN_H_INDEX}"
    return None


def best_per_day(scored: list[tuple[dict, int]], per_day: int = OPENALEX_PER_DAY) -> list[dict]:
    """scored: (work, venue h-index). Keep the best `per_day` works of each publication day."""
    by_day: dict[str, list[tuple[dict, int]]] = defaultdict(list)
    for work, h in scored:
        by_day[work["publication_date"]].append((work, h))
    kept = []
    for day in sorted(by_day, reverse=True):
        ranked = sorted(by_day[day], key=lambda wh: (-wh[1], work_id(wh[0])))
        kept.extend(w for w, _ in ranked[:per_day])
    return kept


def to_record(work: dict) -> dict:
    topic = (work.get("primary_topic") or {}).get("display_name") or "Dentistry"
    primary = f"openalex:Dentistry/{topic}"
    best = work.get("best_oa_location") or {}
    url = work.get("doi") or best.get("landing_page_url") or (work.get("primary_location") or {}).get("landing_page_url")
    authors = []
    for a in work.get("authorships") or []:
        name = ((a.get("author") or {}).get("display_name") or "").strip()
        if name:
            authors.append(name)
    return {
        "id": f"openalex-{work_id(work)}",
        "title": " ".join((work.get("title") or "").split()),
        "authors": authors,
        "abstract": abstract_from_index(work.get("abstract_inverted_index")),
        "primary_category": primary,
        "categories": [primary],
        "track": "science",
        "arxiv_track": None,
        "published": (work.get("publication_date") or "")[:10],
        "source": "openalex",
        "paper_url": url,
        "license": license_name(best.get("license")),
    }


def select(net, works: list[dict]) -> tuple[list[dict], dict[str, int]]:
    """Apply the gate and the daily cap. Returns (kept works, count of drops per reason)."""
    venues: dict[str, tuple[int, bool] | None] = {}
    scored, dropped = [], defaultdict(int)
    for work in works:
        vid = venue_of(work)
        if vid and vid not in venues:
            venues[vid] = venue_h_index(net, vid)
        venue = venues.get(vid) if vid else None
        reason = gate_reason(work, venue)
        if reason:
            dropped[reason] += 1
            continue
        scored.append((work, venue[0]))
    return best_per_day(scored), dict(dropped)


def works_by_id(net, ids: list[str]) -> list[dict]:
    """Fetch works by OpenAlex id (W123) or DOI ("doi:10.x/y"), no gate."""
    out = []
    for key in ids:
        out.append(json.loads(net.get(f"{OPENALEX_API}/works/{key}")))
    return out
