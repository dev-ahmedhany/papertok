"""arXiv API: newest papers per category (feed `new`) and metadata lookups by id."""

import re
import xml.etree.ElementTree as ET

from .config import ARXIV_API, ARXIV_BATCH

ATOM = "{http://www.w3.org/2005/Atom}"
ARXIV = "{http://arxiv.org/schemas/atom}"
OPENSEARCH = "{http://a9.com/-/spec/opensearch/1.1/}"


def _squash(text: str | None) -> str:
    return " ".join((text or "").split())


def parse_entries(xml_text: str) -> list[dict]:
    """Turn an Atom feed into paper records (no version suffix in ids)."""
    root = ET.fromstring(xml_text)
    records = []
    for entry in root.findall(ATOM + "entry"):
        raw_id = entry.findtext(ATOM + "id", "")
        if "/abs/" not in raw_id:
            continue  # arXiv reports errors as an entry without an abs link
        paper_id = re.sub(r"v\d+$", "", raw_id.split("/abs/")[-1])
        categories = [c.get("term") for c in entry.findall(ATOM + "category") if c.get("term")]
        primary_el = entry.find(ARXIV + "primary_category")
        primary = primary_el.get("term") if primary_el is not None else (categories[0] if categories else "")
        if not primary:
            continue
        records.append({
            "id": paper_id,
            "title": _squash(entry.findtext(ATOM + "title")),
            "authors": [_squash(a.findtext(ATOM + "name")) for a in entry.findall(ATOM + "author")],
            "abstract": _squash(entry.findtext(ATOM + "summary")),
            "primary_category": primary,
            "categories": categories or [primary],
            "published": (entry.findtext(ATOM + "published") or "")[:10],
            "source": "arxiv",
            "paper_url": f"https://arxiv.org/abs/{paper_id}",
            "license": None,
        })
    return records


def search_category(net, category: str, max_results: int) -> list[dict]:
    body = net.get(ARXIV_API, params={
        "search_query": f"cat:{category}",
        "sortBy": "submittedDate",
        "sortOrder": "descending",
        "max_results": max_results,
    })
    return parse_entries(body)


def search_query(net, query: str, max_results: int) -> list[dict]:
    """Newest papers matching a raw arXiv search (e.g. "abs:dental OR ti:teeth")."""
    body = net.get(ARXIV_API, params={
        "search_query": query,
        "sortBy": "submittedDate",
        "sortOrder": "descending",
        "max_results": max_results,
    })
    return parse_entries(body)


def lookup_batch(net, ids: list[str]) -> list[dict]:
    """Metadata for up to ARXIV_BATCH ids in one request."""
    if len(ids) > ARXIV_BATCH:
        raise ValueError(f"arXiv lookups are limited to {ARXIV_BATCH} ids")
    body = net.get(ARXIV_API, params={"id_list": ",".join(ids), "max_results": len(ids)})
    return parse_entries(body)


def search_categories(net, categories: list[str], max_results: int) -> tuple[list[dict], int]:
    """Newest papers in any of several categories, plus the archive size (opensearch totalResults)."""
    body = net.get(ARXIV_API, params={
        "search_query": " OR ".join(f"cat:{c}" for c in categories),
        "sortBy": "submittedDate",
        "sortOrder": "descending",
        "max_results": max_results,
    })
    return parse_entries(body), parse_total(body)


def parse_total(xml_text: str) -> int:
    """The archive size arXiv reports for a query (opensearch:totalResults)."""
    return int(ET.fromstring(xml_text).findtext(OPENSEARCH + "totalResults", "0"))
