"""Source `trending`: Hugging Face daily papers (ranked by upvotes that day)."""

import json

from .config import HF_DAILY_URL, HF_LIMIT


def parse_daily(items: list) -> list[tuple[str, int | None]]:
    """Return [(arXiv id, upvotes)] in HF's order (rank 0 first)."""
    out = []
    for item in items:
        paper = item["paper"]
        out.append((paper["id"], paper.get("upvotes")))
    return out[:HF_LIMIT]


def fetch_daily(net) -> list[tuple[str, int | None]]:
    body = net.get(HF_DAILY_URL, params={"limit": HF_LIMIT})
    return parse_daily(json.loads(body))
