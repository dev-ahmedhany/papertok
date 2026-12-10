"""The cache must expire before the hourly timer, and arXiv must stay 3 s apart."""

import os
import time

import httpx

from backend.ingest import net as net_module
from backend.ingest.config import ARXIV_API, CACHE_TTL, HF_DAILY_URL, MIN_INTERVAL, track_of
from backend.ingest.net import Net


def test_cache_ttl_is_shorter_than_an_hour():
    assert CACHE_TTL < 3600


def test_cached_answer_is_reused_inside_ttl_and_refetched_after(web, tmp_path):
    client = httpx.Client(transport=httpx.MockTransport(web.handler))
    n = Net(client=client, cache_dir=tmp_path, use_cache=True, min_interval={}, cache_ttl=900)

    n.get(HF_DAILY_URL, params={"limit": 100})
    n.get(HF_DAILY_URL, params={"limit": 100})
    assert web.calls == 1  # second call served from disk

    # Age the cache file past the TTL, as the hourly timer would see it.
    old = time.time() - 901
    for f in tmp_path.glob("*.txt"):
        os.utime(f, (old, old))
    n.get(HF_DAILY_URL, params={"limit": 100})
    assert web.calls == 2  # stale: fetched again


def test_arxiv_requests_wait_three_seconds_between_them(monkeypatch, web, tmp_path):
    assert MIN_INTERVAL["export.arxiv.org"] == 3.0
    clock = {"now": 1000.0}
    sleeps: list[float] = []

    def fake_sleep(seconds):
        sleeps.append(seconds)
        clock["now"] += seconds

    monkeypatch.setattr(net_module.time, "monotonic", lambda: clock["now"])
    monkeypatch.setattr(net_module.time, "sleep", fake_sleep)

    client = httpx.Client(transport=httpx.MockTransport(web.handler))
    n = Net(client=client, cache_dir=tmp_path, use_cache=False)  # real config pacing

    n.get(ARXIV_API, params={"search_query": "cat:cs.AI"})
    n.get(ARXIV_API, params={"search_query": "cat:cs.LG"})  # immediately after: must wait
    assert sleeps == [3.0]

    clock["now"] += 10  # a pause longer than 3 s: no wait
    n.get(ARXIV_API, params={"search_query": "cat:cs.CL"})
    assert sleeps == [3.0]


def test_other_hosts_are_not_paced(monkeypatch, web, tmp_path):
    sleeps: list[float] = []
    monkeypatch.setattr(net_module.time, "sleep", lambda s: sleeps.append(s))
    client = httpx.Client(transport=httpx.MockTransport(web.handler))
    n = Net(client=client, cache_dir=tmp_path, use_cache=False)
    n.get(HF_DAILY_URL, params={"limit": 100})
    n.get(HF_DAILY_URL, params={"limit": 100})
    assert sleeps == []


def test_track_rules_still_hold():
    assert track_of("cs.CR") == "security"


def test_rate_limited_request_waits_and_retries(monkeypatch, tmp_path):
    waits: list[float] = []
    monkeypatch.setattr(net_module.time, "sleep", lambda s: waits.append(s))
    calls = {"n": 0}

    def handler(request):
        calls["n"] += 1
        if calls["n"] == 1:
            return httpx.Response(429, headers={"retry-after": "7"})
        if calls["n"] == 2:
            return httpx.Response(429)  # no Retry-After: exponential backoff
        return httpx.Response(200, text="ok")

    client = httpx.Client(transport=httpx.MockTransport(handler))
    n = Net(client=client, cache_dir=tmp_path, use_cache=False, min_interval={})
    assert n.get(ARXIV_API, params={"search_query": "cat:cs.AI"}) == "ok"
    assert waits == [7.0, 40.0]  # Retry-After first; then backoff 20 * 2**1 (retries are 20, 40, 80 s)


def test_gives_up_after_retry_limit(monkeypatch, tmp_path):
    import pytest
    monkeypatch.setattr(net_module.time, "sleep", lambda s: None)
    client = httpx.Client(transport=httpx.MockTransport(lambda r: httpx.Response(429)))
    n = Net(client=client, cache_dir=tmp_path, use_cache=False, min_interval={})
    with pytest.raises(httpx.HTTPStatusError):
        n.get(ARXIV_API, params={"search_query": "cat:cs.AI"})
