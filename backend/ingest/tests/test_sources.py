"""Parsers for the three sources, on recorded responses."""

import json

import pytest

from backend.ingest import alphaxiv, arxiv, huggingface
from backend.ingest.config import track_of
from backend.ingest.tests.conftest import ATOM_HEAD, read_fixture


def test_hot_feed_parses_recorded_sse_and_skips_slugs():
    ids, skipped = alphaxiv.parse_hot(read_fixture("alphaxiv_hot.sse"))
    assert len(ids) == 96
    assert skipped == 5  # the recorded answer has 101 papers, 5 of them alphaXiv slugs
    assert ids[0] == "2612.12474"  # rank 0 stays rank 0
    assert len(set(ids)) == len(ids)
    assert all(alphaxiv.ARXIV_ID.fullmatch(i) for i in ids)


def test_hot_feed_reports_jsonrpc_error():
    sse = 'event: message\ndata: {"jsonrpc":"2.0","id":1,"error":{"code":-32000,"message":"quota"}}\n'
    with pytest.raises(RuntimeError, match="quota"):
        alphaxiv.parse_hot(sse)


def test_hot_feed_needs_a_key(net):
    with pytest.raises(RuntimeError, match="ALPHAXIV_API_KEY"):
        alphaxiv.fetch_hot(net, None)


def test_trending_parses_recorded_daily_papers():
    items = json.loads(read_fixture("hf_daily.json"))
    parsed = huggingface.parse_daily(items)
    assert [pid for pid, _ in parsed] == [item["paper"]["id"] for item in items]
    assert all(isinstance(votes, int) for _, votes in parsed)


def test_arxiv_search_parses_recorded_atom():
    records = arxiv.parse_entries(read_fixture("arxiv_search_cs_ai.xml"))
    assert len(records) == 3
    first = records[0]
    assert first["id"] == "2612.13684"  # version suffix removed
    assert first["primary_category"] == "cs.CL"  # the recorded paper's real primary
    assert first["primary_category"] in first["categories"]
    assert len(first["published"]) == 10
    assert "\n" not in first["abstract"] and first["abstract"]


def test_arxiv_error_entries_are_ignored():
    xml = ATOM_HEAD + (
        "<entry><id>http://arxiv.org/api/errors#bad_id</id><title>Error</title></entry></feed>"
    )
    assert arxiv.parse_entries(xml) == []


@pytest.mark.parametrize("primary, track", [
    ("cs.CL", "ai"), ("stat.ML", "ai"), ("cs.CR", "security"), ("cs.PF", "cloud"),
    ("cs.HC", "apps"), ("cs.RO", "robotics"), ("hep-th", "science"), ("cs.DS", "science"),
])
def test_track_comes_from_primary_category(primary, track):
    assert track_of(primary) == track
