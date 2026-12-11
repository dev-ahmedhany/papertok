"""API tests: temp db + reels built from fixtures/sample-feed.json. No network."""
import json
import sqlite3
from pathlib import Path

import pytest
from fastapi.testclient import TestClient

from backend.api import chaos
from backend.api.app import create_app

FIXTURE = Path(__file__).resolve().parents[3] / "fixtures" / "sample-feed.json"
ABSTRACT = ("We train small models that practise on their own mistakes. "
            "This reaches 98.5% accuracy on grade-school math, beating models 100 times larger.")

SCHEMA = """
CREATE TABLE papers (id TEXT PRIMARY KEY, title TEXT, authors TEXT, abstract TEXT,
  primary_category TEXT, categories TEXT, track TEXT, published TEXT, hf_upvotes INTEGER, fetched_at TEXT);
CREATE TABLE feed_entries (feed TEXT, paper_id TEXT, rank INTEGER, fetched_at TEXT, PRIMARY KEY (feed, paper_id));
"""


@pytest.fixture
def data_dir(tmp_path):
    base = json.loads(FIXTURE.read_text())["items"][0]
    base.pop("feed_rank", None)
    base.pop("upvotes", None)
    (tmp_path / "reels").mkdir()
    con = sqlite3.connect(tmp_path / "papertok.db")
    con.executescript(SCHEMA)
    # a1 (ai), a2 (security), a3 (ai, NO reel file), a4 (ai, broken reel)
    for pid, track in [("1111.00001", "ai"), ("1111.00002", "security"),
                       ("1111.00003", "ai"), ("1111.00004", "ai")]:
        con.execute("INSERT INTO papers VALUES (?,?,?,?,?,?,?,?,?,?)",
                    (pid, "T " + pid, json.dumps(["Ada Lovelace"]), ABSTRACT, "cs.AI",
                     "[]", track, "2026-12-08", 57 if pid.endswith("1") else None, "now"))
    for feed in ("hot", "trending"):
        for rank, pid in enumerate(["1111.00001", "1111.00002", "1111.00003", "1111.00004"]):
            con.execute("INSERT INTO feed_entries VALUES (?,?,?,?)", (feed, pid, rank, "now"))
    con.commit()
    con.close()
    for pid, track in [("1111.00001", "ai"), ("1111.00002", "security")]:
        links = {"arxiv": f"https://arxiv.org/abs/{pid}", "pdf": f"https://arxiv.org/pdf/{pid}",
                 "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}"}
        reel = {**base, "paper_id": pid, "track": track, "links": links}
        (tmp_path / "reels" / f"{pid}.json").write_text(json.dumps(reel))
    (tmp_path / "reels" / "1111.00004.json").write_text(json.dumps({"schema": 1, "scenes": []}))
    return tmp_path


@pytest.fixture
def client(data_dir):
    return TestClient(create_app(data_dir))


def types(reel):
    return [s["type"] for s in reel["scenes"]]


def test_static_routes(client):
    r = client.get("/v1/feeds")
    assert [f["id"] for f in r.json()] == ["hot", "trending", "new"]
    assert [t["id"] for t in client.get("/v1/tracks").json()] == \
        ["ai", "security", "cloud", "apps", "robotics", "science"]
    assert r.headers["access-control-allow-origin"] == "*"
    assert r.headers["cache-control"] == "public, max-age=60"


def test_healthz(client):
    assert client.get("/v1/healthz").json() == {"ok": True, "papers": 4, "reels": 2, "chaos": False}


def test_feed_only_valid_reels_in_rank_order(client):
    body = client.get("/v1/feed/hot").json()
    assert [i["paper_id"] for i in body["items"]] == ["1111.00001", "1111.00002"]
    assert [i["feed_rank"] for i in body["items"]] == [0, 1]
    assert body["next_cursor"] is None
    assert "upvotes" not in body["items"][0]


def test_trending_has_upvotes(client):
    items = client.get("/v1/feed/trending").json()["items"]
    assert items[0]["upvotes"] == 57


def test_track_filter_and_paging(client):
    assert [i["paper_id"] for i in client.get("/v1/feed/hot?track=security").json()["items"]] == ["1111.00002"]
    page = client.get("/v1/feed/hot?limit=1").json()
    assert len(page["items"]) == 1 and page["next_cursor"] == 1
    last = client.get("/v1/feed/hot?limit=1&cursor=1").json()
    assert last["items"][0]["paper_id"] == "1111.00002" and last["next_cursor"] is None


def test_bad_params(client):
    assert client.get("/v1/feed/hot?cursor=abc").status_code == 400
    assert len(client.get("/v1/feed/hot?limit=999").json()["items"]) == 2  # clamped to 20
    assert client.get("/v1/feed/nope").status_code == 404


def test_reel_and_404(client):
    assert client.get("/v1/reel/1111.00001").json()["paper_id"] == "1111.00001"
    for path in ("/v1/reel/1111.00003", "/v1/reel/1111.00004", "/v1/reel/..%2Fx", "/v1/nothing"):
        r = client.get(path)
        assert r.status_code == 404 and r.json() == {"error": "not_found"}


def test_chaos_on_off(client, data_dir):
    base = types(client.get("/v1/reel/1111.00001").json())
    assert "quote" not in base

    chaos.set_chaos(True, data_dir / "chaos.json")
    assert client.get("/v1/healthz").json()["chaos"] is True
    reel = client.get("/v1/reel/1111.00001?sv=1").json()      # quote is scene level 1
    t = types(reel)
    assert t.count("quote") == 1 and t[t.index("quote") + 1] == "why"
    quote = reel["scenes"][t.index("quote")]
    assert quote["by"] == "Sample Author" and quote["ms"] == 4000
    assert len(quote["text"]) <= 120 and quote["text"] in ABSTRACT
    assert "quote" in types(client.get("/v1/feed/hot?sv=1").json()["items"][0])

    chaos.set_chaos(False, data_dir / "chaos.json")
    assert types(client.get("/v1/reel/1111.00001").json()) == base


def test_pick_sentence_long_abstract_is_cut():
    s = chaos.pick_sentence("word " * 60 + "end.")
    assert len(s) <= 120 and s.endswith("…")


def test_rate_limit(data_dir):
    c = TestClient(create_app(data_dir, rate_limit=5))
    codes = [c.get("/v1/healthz").status_code for _ in range(7)]
    assert codes == [200] * 5 + [429] * 2
    r = c.get("/v1/healthz")
    assert r.json() == {"error": "rate_limited"} and r.headers["access-control-allow-origin"] == "*"


def test_rate_limiter_is_per_ip_and_expires(tmp_path):
    from backend.api.app import RateLimiter
    rl = RateLimiter(tmp_path / "rl.db", limit=1, window=60)
    assert rl.allow("a", now=0) and not rl.allow("a", now=1)
    assert rl.allow("b", now=1)          # another IP has its own budget
    assert rl.allow("a", now=61)         # window slid past the first hit


def test_reel_cache_is_one_hour(client):
    assert client.get("/v1/reel/1111.00001").headers["cache-control"] == "public, max-age=3600"
    assert client.get("/v1/feed/hot").headers["cache-control"] == "public, max-age=60"
    assert client.get("/v1/reel/nope").headers["cache-control"] == "no-store"


def test_global_cap(data_dir):
    c = TestClient(create_app(data_dir, rate_limit=100, global_limit=3))
    assert [c.get("/v1/healthz").status_code for _ in range(4)] == [200, 200, 200, 429]


def test_default_limits_are_venue_sized():
    from backend.api import app as a
    assert a.RATE_LIMIT == 3000 and a.GLOBAL_LIMIT > a.RATE_LIMIT


def test_pick_sentence_does_not_split_on_abbreviations():
    text = ("Scores improve (41.73 vs. 39.92) on the benchmark and the code is open. "
            "We also release the data for everyone to use.")
    assert chaos.pick_sentence(text).startswith("Scores improve (41.73 vs. 39.92)") or \
        chaos.pick_sentence(text) == "We also release the data for everyone to use."
    assert not chaos.pick_sentence(text).startswith("39.92")


# ---- audio (Kokoro MP3s per scene) ----
def make_audio(data_dir, index=True):
    d = data_dir / "audio" / "1111.00001"
    d.mkdir(parents=True)
    (d / "0.mp3").write_bytes(b"ID3fake-mp3")
    (d / "5.mp3").write_bytes(b"ID3fake-mp3-why")
    if index:
        (data_dir / "audio" / "index.json").write_text(
            json.dumps({"1111.00001": {"0": 3100, "5": 4200}}))


def test_no_index_means_no_audio_fields(client):
    scenes = client.get("/v1/reel/1111.00001").json()["scenes"]
    assert all("audio" not in s and "audio_ms" not in s for s in scenes)


def test_audio_fields_on_reel_and_feed(client, data_dir):
    make_audio(data_dir)
    for reel in (client.get("/v1/reel/1111.00001").json(),
                 client.get("/v1/feed/hot").json()["items"][0]):
        by_i = dict(enumerate(reel["scenes"]))
        assert by_i[0]["audio"] == "audio/1111.00001/0.mp3" and by_i[0]["audio_ms"] == 3100
        assert by_i[5]["audio_ms"] == 4200 and by_i[5]["type"] == "why"
        assert "audio" not in by_i[1]
    other = client.get("/v1/reel/1111.00002").json()  # not in the index
    assert all("audio" not in s for s in other["scenes"])


def test_audio_indices_survive_chaos(client, data_dir):
    make_audio(data_dir)
    chaos.set_chaos(True, data_dir / "chaos.json")
    scenes = client.get("/v1/reel/1111.00001?sv=1").json()["scenes"]
    t = [s["type"] for s in scenes]
    q = t.index("quote")
    assert t[q + 1] == "why" and "audio" not in scenes[q]
    assert scenes[q + 1]["audio"] == "audio/1111.00001/5.mp3"  # still the stored index 5, not 6
    assert scenes[0]["audio"] == "audio/1111.00001/0.mp3"


def test_index_reloads_on_change_and_survives_garbage(client, data_dir):
    make_audio(data_dir)
    assert client.get("/v1/reel/1111.00001").json()["scenes"][0]["audio_ms"] == 3100
    idx = data_dir / "audio" / "index.json"
    idx.write_text(json.dumps({"1111.00001": {"0": 999}}))
    import os
    os.utime(idx, ns=(1, 2_000_000_000_000))  # force a new mtime
    assert client.get("/v1/reel/1111.00001").json()["scenes"][0]["audio_ms"] == 999
    idx.write_text("{not json")
    os.utime(idx, ns=(1, 3_000_000_000_000))
    assert "audio" not in client.get("/v1/reel/1111.00001").json()["scenes"][0]
    idx.unlink()
    assert client.get("/v1/reel/1111.00001").status_code == 200


def test_audio_route(client, data_dir):
    make_audio(data_dir)
    r = client.get("/v1/audio/1111.00001/0.mp3")
    assert r.status_code == 200 and r.content == b"ID3fake-mp3"
    assert r.headers["content-type"] == "audio/mpeg"
    assert r.headers["cache-control"] == "public, max-age=31536000, immutable"
    assert r.headers["access-control-allow-origin"] == "*"


def test_audio_404_and_no_escape(client, data_dir):
    make_audio(data_dir)
    (data_dir / "secret.mp3").write_bytes(b"secret")
    (data_dir / "audio" / "index.json").write_text("{}")
    for path in ("/v1/audio/1111.00001/9.mp3", "/v1/audio/9999.99999/0.mp3",
                 "/v1/audio/1111.00001/00.mp3", "/v1/audio/1111.00001/0.wav",
                 "/v1/audio/1111.00001/..%2F..%2Fsecret.mp3", "/v1/audio/..%2F/0.mp3",
                 "/v1/audio/../secret.mp3", "/v1/audio/1111.00001/index.json",
                 "/v1/audio/..%2Fx/0.mp3"):
        r = client.get(path)
        assert r.status_code == 404 and r.json() == {"error": "not_found"}, path
