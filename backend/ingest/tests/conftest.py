"""Shared test setup: recorded responses served by httpx.MockTransport. No test touches the network."""

from pathlib import Path

import httpx
import pytest

from backend.ingest import db
from backend.ingest.config import NEW_CATEGORIES
from backend.ingest.net import Net

FIXTURES = Path(__file__).parent / "fixtures"
ATOM_HEAD = '<?xml version="1.0" encoding="UTF-8"?><feed xmlns="http://www.w3.org/2005/Atom" xmlns:arxiv="http://arxiv.org/schemas/atom">'


def read_fixture(name: str) -> str:
    return (FIXTURES / name).read_text(encoding="utf-8")


def atom_entry(paper_id: str, primary: str, published: str = "2026-12-08") -> str:
    return (
        f"<entry><id>http://arxiv.org/abs/{paper_id}v2</id>"
        f"<title>  Paper   {paper_id} </title><summary>Abstract of {paper_id}.</summary>"
        f"<published>{published}T10:00:00Z</published>"
        "<author><name>Ada Example</name></author>"
        f'<arxiv:primary_category term="{primary}"/><category term="{primary}"/></entry>'
    )


class FakeWeb:
    """Answers like the three real sources, from recorded fixtures plus generated arXiv entries."""

    def __init__(self):
        self.hot = read_fixture("alphaxiv_hot.sse")
        self.hf = read_fixture("hf_daily.json")
        self.failing_hosts: set[str] = set()
        self.primary_of: dict[str, str] = {}  # arXiv id -> primary category for lookups (default cs.AI)
        self.calls = 0  # real requests that reached the fake web

    def handler(self, request: httpx.Request) -> httpx.Response:
        self.calls += 1
        host = request.url.host
        if host in self.failing_hosts:
            return httpx.Response(500, text="boom")
        if host == "api.alphaxiv.org":
            return httpx.Response(200, text=self.hot, headers={"content-type": "text/event-stream"})
        if host == "huggingface.co":
            return httpx.Response(200, text=self.hf)
        if host == "export.arxiv.org":
            if "id_list" in request.url.params:
                ids = request.url.params["id_list"].split(",")
                body = "".join(atom_entry(i, self.primary_of.get(i, "cs.AI")) for i in ids)
                return httpx.Response(200, text=ATOM_HEAD + body + "</feed>")
            category = request.url.params["search_query"].removeprefix("cat:")
            idx = NEW_CATEGORIES.index(category)
            body = "".join(
                atom_entry(f"2611.{10000 + idx * 10 + k:05d}", category, f"2026-12-{k + 1:02d}")
                for k in range(3)
            )
            return httpx.Response(200, text=ATOM_HEAD + body + "</feed>")
        return httpx.Response(404, text="unknown host")


@pytest.fixture
def web() -> FakeWeb:
    return FakeWeb()


@pytest.fixture
def net(web, tmp_path) -> Net:
    client = httpx.Client(transport=httpx.MockTransport(web.handler))
    return Net(client=client, cache_dir=tmp_path / "cache", use_cache=False, min_interval={})


@pytest.fixture
def conn(tmp_path):
    connection = db.connect(tmp_path / "papertok.db")
    yield connection
    connection.close()
