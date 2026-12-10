"""Source `hot`: alphaXiv MCP `get_hot_feed` (JSON-RPC over HTTP, answered as SSE)."""

import json
import re

from .config import ALPHAXIV_URL, HOT_LIMIT

ARXIV_ID = re.compile(r"\d{4}\.\d{4,5}")


def hot_request(limit: int = HOT_LIMIT) -> dict:
    return {
        "jsonrpc": "2.0",
        "id": 1,
        "method": "tools/call",
        "params": {"name": "get_hot_feed", "arguments": {"limit": limit}},
    }


def parse_hot(sse_text: str) -> tuple[list[str], int]:
    """Return (arXiv ids in rank order, how many ids were skipped as not arXiv ids)."""
    message = None
    for line in sse_text.splitlines():
        if line.startswith("data:"):
            message = json.loads(line[len("data:"):])
    if message is None:
        raise ValueError("alphaXiv answered without a data line")
    if "error" in message:
        raise RuntimeError(f"alphaXiv error: {message['error'].get('message', 'unknown')}")

    papers = json.loads(message["result"]["content"][0]["text"])["papers"]
    ids: list[str] = []
    skipped = 0
    for paper in papers:
        raw = paper.get("universal_paper_id", "")
        if not ARXIV_ID.fullmatch(raw):
            skipped += 1  # e.g. "2612.integral-diagonal-tensors": alphaXiv slugs, not arXiv ids
            continue
        if raw not in ids:
            ids.append(raw)
    return ids[:HOT_LIMIT], skipped


def fetch_hot(net, api_key: str | None) -> tuple[list[str], int]:
    if not api_key:
        raise RuntimeError("ALPHAXIV_API_KEY is not set")
    body = net.post_json(
        ALPHAXIV_URL,
        hot_request(),
        headers={
            "Authorization": f"Bearer {api_key}",
            "accept": "application/json, text/event-stream",
        },
    )
    return parse_hot(body)
