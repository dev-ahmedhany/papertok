"""medRxiv preprints through the bioRxiv details API: one category and date window at a time.

A paper's id is "medrxiv-" plus the DOI suffix, e.g. medrxiv-2026.06.01.26354321. It never
has a slash, and it is never put in a feed: old apps build an arxiv.org link from the id.
"""

import json
import re

from .config import MEDRXIV_API, MEDRXIV_PAGE

# The abstracts arrive with section headings glued to the text ("ObjectiveTo identify").
HEADINGS = re.compile(
    r"\b(Objective|Background|Methods?|Results?|Conclusions?|Introduction|Purpose|Design|Setting|"
    r"Participants|Interventions|Measurements?|Importance)(?=[A-Z][a-z])")

LICENSES = {
    "cc_by": "CC BY 4.0", "cc_by_sa": "CC BY-SA 4.0", "cc_by_nd": "CC BY-ND 4.0",
    "cc_by_nc": "CC BY-NC 4.0", "cc_by_nc_sa": "CC BY-NC-SA 4.0", "cc_by_nc_nd": "CC BY-NC-ND 4.0",
    "cc0_ng": "CC0 1.0", "cc0": "CC0 1.0", "cc_no": "No CC license",
}


def _squash(text: str | None) -> str:
    return " ".join((text or "").split())


def fetch_window(net, category: str, start: str, end: str) -> list[dict]:
    """Every item the API lists for one category between two dates (YYYY-MM-DD), 30 per request."""
    slug = category.replace(" ", "_")
    items: list[dict] = []
    cursor = 0
    while True:
        data = json.loads(net.get(f"{MEDRXIV_API}/{start}/{end}/{cursor}", params={"category": slug}))
        page = data.get("collection", [])
        items.extend(page)
        total = int((data.get("messages") or [{}])[0].get("total") or 0)
        cursor += MEDRXIV_PAGE
        if not page or cursor >= total:
            return items


def latest_versions(items: list[dict]) -> list[dict]:
    """One item per DOI: the highest version. A DOI can appear on two pages, or twice in one."""
    best: dict[str, dict] = {}
    for item in items:
        doi = item.get("doi", "")
        if not doi:
            continue
        if doi not in best or _version(item) > _version(best[doi]):
            best[doi] = item
    return list(best.values())


def _version(item: dict) -> int:
    try:
        return int(item.get("version") or 1)
    except ValueError:
        return 1


def _authors(text: str) -> list[str]:
    """"Fujita, H.; Takahashi, O." -> ["H. Fujita", "O. Takahashi"]."""
    names = []
    for part in text.split(";"):
        part = _squash(part)
        if not part:
            continue
        if "," in part:
            surname, given = [p.strip() for p in part.split(",", 1)]
            part = f"{given} {surname}".strip()
        names.append(part)
    return names


def _license(code: str | None) -> str | None:
    code = (code or "").strip()
    return LICENSES.get(code, code or None)


def to_record(item: dict) -> dict:
    doi = item["doi"]
    suffix = doi.split("/", 1)[1] if "/" in doi else doi
    category = _squash(item.get("category")).lower()
    primary = f"medrxiv:{category}"
    abstract = HEADINGS.sub(lambda m: f"{m.group(1)}: ", _squash(item.get("abstract")))
    return {
        "id": f"medrxiv-{suffix}",
        "title": _squash(item.get("title")),
        "authors": _authors(item.get("authors", "")),
        "abstract": abstract,
        "primary_category": primary,
        "categories": [primary],
        "track": "science",
        "arxiv_track": None,
        "published": _squash(item.get("date"))[:10],
        "source": "medrxiv",
        "paper_url": f"https://www.medrxiv.org/content/{doi}v{_version(item)}",
        "license": _license(item.get("license")),
    }


def records_for_window(net, category: str, start: str, end: str) -> list[dict]:
    return [to_record(item) for item in latest_versions(fetch_window(net, category, start, end))]
