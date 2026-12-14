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
    h = client.get("/v1/healthz").json()
    langs = h.pop("languages")
    assert h == {"ok": True, "papers": 4, "reels": 2, "voiced_reels": 2, "unvoiced_reels": 0,
                 "last_ingest": "now", "chaos": False}   # no audio index yet: nothing counts as unvoiced
    assert langs["en"] == {"reels": 2, "voiced": 2} and langs["ar"] == {"reels": 0, "voiced": 0} and len(langs) == 10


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
from backend.api import voice  # noqa: E402

ALL = [0, 1, 2, 3, 4, 5, 6]  # every scene of the fixture reel is spoken


def make_audio(data_dir, which=ALL, hashes=False, pid="1111.00001"):
    """Clip files + index entries for the given scenes of `pid` (all of them = a fully voiced reel)."""
    d = data_dir / "audio" / pid
    d.mkdir(parents=True, exist_ok=True)
    reel = json.loads((data_dir / "reels" / f"{pid}.json").read_text())
    for i in which:
        (d / f"{i}.mp3").write_bytes(b"ID3fake-mp3-%d" % i)
    idx = data_dir / "audio" / "index.json"
    index = json.loads(idx.read_text()) if idx.exists() else {}
    index[pid] = {str(i): 3100 + i for i in which}
    idx.write_text(json.dumps(index))
    if hashes:
        (d / "hashes.json").write_text(json.dumps(
            {str(i): voice.text_hash(voice.speakable(reel["scenes"][i])) for i in which}))


def reel_json(client, pid="1111.00001", q=""):
    return client.get(f"/v1/reel/{pid}{q}").json()


def test_no_index_means_no_audio_fields_and_nothing_is_held_back(client):
    scenes = reel_json(client)["scenes"]
    assert all("audio" not in s and "audio_ms" not in s for s in scenes)
    assert [i["paper_id"] for i in client.get("/v1/feed/hot").json()["items"]] == ["1111.00001", "1111.00002"]


def test_audio_fields_on_reel_and_feed(client, data_dir):
    make_audio(data_dir)
    make_audio(data_dir, pid="1111.00002")
    for reel in (reel_json(client), client.get("/v1/feed/hot").json()["items"][0]):
        by_i = dict(enumerate(reel["scenes"]))
        want = voice.text_hash(voice.speakable(by_i[0]))
        assert by_i[0]["audio"] == f"audio/1111.00001/0.mp3?v={want}" and by_i[0]["audio_ms"] == 3100
        assert by_i[5]["audio_ms"] == 3105 and by_i[5]["type"] == "why"
        assert all("audio" in s for s in reel["scenes"])


def test_audio_url_changes_with_the_text(client, data_dir):
    make_audio(data_dir)
    v1 = reel_json(client)["scenes"][1]["audio"].split("?v=")[1]
    path = data_dir / "reels" / "1111.00001.json"
    reel = json.loads(path.read_text())
    reel["scenes"][1]["text"] = reel["scenes"][1]["text"] + " More words."
    path.write_text(json.dumps(reel))
    # the clip file is still the old one (not re-voiced yet): with no hashes it is trusted and gets the new v
    v2 = reel_json(client)["scenes"][1]["audio"].split("?v=")[1]
    assert v1 != v2 and len(v1) == len(v2) == 12


def test_only_clips_whose_file_exists_get_audio(client, data_dir):
    make_audio(data_dir)
    (data_dir / "audio" / "1111.00001" / "3.mp3").unlink()  # index still lists scene 3: a ghost entry
    by_i = dict(enumerate(reel_json(client)["scenes"]))
    assert "audio" not in by_i[3] and "audio_ms" not in by_i[3]
    assert all("audio" in by_i[i] for i in (0, 1, 2, 4, 5, 6))


def test_stale_clip_is_not_advertised(client, data_dir):
    make_audio(data_dir, hashes=True)
    path = data_dir / "reels" / "1111.00001.json"
    reel = json.loads(path.read_text())
    reel["scenes"][0]["text"] = "A completely different hook."
    path.write_text(json.dumps(reel))
    by_i = dict(enumerate(reel_json(client)["scenes"]))
    assert "audio" not in by_i[0]  # the clip says the old words
    assert "audio" in by_i[1]
    assert client.get("/v1/feed/hot").json()["items"] == []  # not fully voiced: held back


def test_feeds_hold_back_reels_that_are_not_fully_voiced(client, data_dir):
    make_audio(data_dir)                       # 1111.00001 complete
    make_audio(data_dir, which=[0, 1], pid="1111.00002")  # 1111.00002 only partly voiced
    ids = lambda r: [i["paper_id"] for i in r.json()["items"]]
    assert ids(client.get("/v1/feed/hot")) == ["1111.00001"]
    assert ids(client.get("/v1/feed/trending")) == ["1111.00001"]
    assert ids(client.get("/v1/feed/hot?track=security")) == []
    # a single reel by id is still served (a deep link), its gaps simply have no audio
    assert client.get("/v1/reel/1111.00002").status_code == 200
    # a reel the voice job has not touched at all (no entry) is held back too, once an index exists
    (data_dir / "audio" / "index.json").write_text(json.dumps({"1111.00001": {str(i): 1 for i in ALL}}))
    assert ids(client.get("/v1/feed/hot")) == ["1111.00001"]


def test_audio_indices_survive_chaos(client, data_dir):
    make_audio(data_dir)
    chaos.set_chaos(True, data_dir / "chaos.json")
    scenes = reel_json(client, q="?sv=1")["scenes"]
    t = [s["type"] for s in scenes]
    q = t.index("quote")
    assert t[q + 1] == "why" and "audio" not in scenes[q]
    assert scenes[q + 1]["audio"].startswith("audio/1111.00001/5.mp3?v=")  # still the stored index 5, not 6
    assert scenes[0]["audio"].startswith("audio/1111.00001/0.mp3?v=")


def test_index_reloads_on_change_and_survives_garbage(client, data_dir):
    make_audio(data_dir)
    assert reel_json(client)["scenes"][0]["audio_ms"] == 3100
    idx = data_dir / "audio" / "index.json"
    idx.write_text(json.dumps({"1111.00001": {"0": 999}}))
    import os
    os.utime(idx, ns=(1, 2_000_000_000_000))  # force a new mtime
    assert reel_json(client)["scenes"][0]["audio_ms"] == 999
    idx.write_text("{not json")
    os.utime(idx, ns=(1, 3_000_000_000_000))
    assert "audio" not in reel_json(client)["scenes"][0]
    idx.unlink()
    assert client.get("/v1/reel/1111.00001").status_code == 200


def test_audio_url_with_version_still_serves_the_file(client, data_dir):
    make_audio(data_dir)
    url = reel_json(client)["scenes"][0]["audio"]
    r = client.get("/v1/" + url)
    assert r.status_code == 200 and r.content == b"ID3fake-mp3-0"


def test_audio_route(client, data_dir):
    make_audio(data_dir)
    r = client.get("/v1/audio/1111.00001/0.mp3")
    assert r.status_code == 200 and r.content == b"ID3fake-mp3-0"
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


# ---- archives (cs, math, physics ... from papers.arxiv_track) ----
def add_archives(data_dir):
    con = sqlite3.connect(data_dir / "papertok.db")
    con.execute("ALTER TABLE papers ADD COLUMN arxiv_track TEXT")
    con.execute("UPDATE papers SET arxiv_track='cs' WHERE id='1111.00001'")
    con.execute("UPDATE papers SET arxiv_track='math' WHERE id IN ('1111.00002','1111.00003')")
    con.commit()
    con.close()


def test_archives_list_all_with_reel_counts(data_dir):
    add_archives(data_dir)
    c = TestClient(create_app(data_dir))
    r = c.get("/v1/archives")
    assert r.status_code == 200 and r.headers["cache-control"] == "public, max-age=60"
    by = {a["id"]: a for a in r.json()}
    assert list(by) == ["cs", "math", "physics", "q-bio", "q-fin", "stat", "eess", "econ"]
    assert by["cs"] == {"id": "cs", "title": "Computer Science", "reels": 1}
    assert by["math"]["reels"] == 1            # 1111.00003 has no reel file
    assert by["physics"]["reels"] == 0


def test_archive_counts_follow_the_fully_voiced_rule(data_dir):
    add_archives(data_dir)
    make_audio(data_dir)                       # only 1111.00001 voiced
    c = TestClient(create_app(data_dir))
    by = {a["id"]: a["reels"] for a in c.get("/v1/archives").json()}
    assert by["cs"] == 1 and by["math"] == 0   # math's reel has no clips now that an audio index exists


def test_feed_filters_by_archive(data_dir):
    add_archives(data_dir)
    c = TestClient(create_app(data_dir))
    ids = lambda q: [i["paper_id"] for i in c.get("/v1/feed/hot" + q).json()["items"]]
    assert ids("?archive=cs") == ["1111.00001"]
    assert ids("?archive=math") == ["1111.00002"]
    assert ids("?archive=physics") == []
    assert ids("?archive=math&track=ai") == []          # combines with track
    assert c.get("/v1/feed/hot?archive=nope").status_code == 404
    assert len(ids("")) == 2                             # no archive: unchanged


def test_archives_with_an_old_db_without_the_column(client):
    assert all(a["reels"] == 0 for a in client.get("/v1/archives").json())
    assert client.get("/v1/feed/hot?archive=cs").json() == {"items": [], "next_cursor": None}


def test_healthz_counts_voiced_and_unvoiced_reels(data_dir):
    make_audio(data_dir)                         # 1111.00001 fully voiced, 1111.00002 not
    h = TestClient(create_app(data_dir)).get("/v1/healthz").json()
    assert (h["reels"], h["voiced_reels"], h["unvoiced_reels"]) == (2, 1, 1)


def test_stats_are_cached_and_refreshed_in_the_background(data_dir, monkeypatch):
    import time
    monkeypatch.setenv("PAPERTOK_API_CACHE", "1")
    c = TestClient(create_app(data_dir))
    assert c.get("/v1/healthz").json()["reels"] == 2
    (data_dir / "reels" / "1111.00002.json").unlink()
    assert c.get("/v1/healthz").json()["reels"] == 2          # still the cached answer, no walk over every reel
    stamp, value, busy = c.app.state.store._swr["reel_stats"]
    c.app.state.store._swr["reel_stats"] = (stamp - 100, value, busy)   # make it old
    assert c.get("/v1/healthz").json()["reels"] == 2          # stale answer returned at once ...
    for _ in range(50):                                        # ... while one background thread recomputes
        time.sleep(0.05)
        if c.get("/v1/healthz").json()["reels"] == 1:
            break
    assert c.get("/v1/healthz").json()["reels"] == 1


# ---- client ip: X-Client-IP only with the edge secret -----------------------------------------------------------------
def hits(c, n, **headers):
    return [c.get("/v1/healthz", headers=headers).status_code for _ in range(n)]


def test_x_client_ip_counts_only_with_the_edge_secret(data_dir, monkeypatch):
    monkeypatch.setenv("PAPERTOK_EDGE_SECRET", "edge-s3cret")
    c = TestClient(create_app(data_dir, rate_limit=2), client=("172.64.0.9", 1))      # a Cloudflare egress address
    good = {"X-Edge-Secret": "edge-s3cret"}
    assert hits(c, 3, **good, **{"X-Client-IP": "1.1.1.1"}) == [200, 200, 429]
    assert hits(c, 2, **good, **{"X-Client-IP": "2.2.2.2"}) == [200, 200]              # another visitor, own budget
    # wrong or missing secret: the header is ignored (the peer address is the key) and the call is NOT refused
    assert hits(c, 3, **{"X-Edge-Secret": "nope", "X-Client-IP": "3.3.3.3"}) == [200, 200, 429]
    assert hits(c, 1, **{"X-Client-IP": "4.4.4.4"}) == [429]                           # same peer bucket, spoofing does not help


def test_without_the_env_secret_nothing_changes(data_dir, monkeypatch):
    monkeypatch.delenv("PAPERTOK_EDGE_SECRET", raising=False)
    c = TestClient(create_app(data_dir, rate_limit=2), client=("172.64.0.9", 1))
    assert hits(c, 3, **{"X-Edge-Secret": "", "X-Client-IP": "1.1.1.1"}) == [200, 200, 429]
    assert hits(c, 1, **{"X-Edge-Secret": "x", "X-Client-IP": "9.9.9.9"}) == [429]
    # behind Caddy (loopback peer) the first X-Forwarded-For entry is still the visitor
    d = TestClient(create_app(data_dir, rate_limit=1), client=("127.0.0.1", 1))
    assert hits(d, 2, **{"X-Forwarded-For": "5.5.5.5, 10.0.0.1"}) == [200, 429]
    assert hits(d, 1, **{"X-Forwarded-For": "6.6.6.6"}) == [200]


# ---- English numbers are read as words (2026-12-14) ------------------------------------------------------------
@pytest.mark.parametrize("text,spoken", [
    ("3.4%. best of 8", "3 point 4%. best of 8"),                 # was "three. four percent"
    ("AUC 0.74 across 1,204 patients", "AUC 0 point 7 4 across 1204 patients"),
    ("p<0.05", "p less than 0 point 0 5"),                        # espeak says nothing for "<"
    (">83%. success", "more than 83%. success"),
    ("1,204.5 ms", "1204 point 5 ms"),
    ("A 3x faster model, ~40% less", "A 3 times faster model, about 40% less"),   # no number to fix: unchanged
    ("x -> 2 and a<b", "x -> 2 and a<b"),
])
def test_english_numbers_read_as_words(text, spoken):
    assert voice.for_tts(text) == spoken


def test_only_a_text_with_such_a_number_gets_a_new_hash():
    plain = "Can AI agents build the next AI? Not yet."
    assert voice.older_hashes(plain) == ()
    assert voice.text_hash(plain, "af_heart") == "21a8b105bd5f"                  # live hash, unchanged
    stat = "3.4%. best of 8 frontier models reaching the expert bar (pass@1)"
    assert voice.older_hashes(stat, "af_heart") == ("21f1d80e6ea5",)            # the live clip's hash
    assert voice.text_hash(stat, "af_heart") != "21f1d80e6ea5"
    assert voice.older_hashes(stat, "ef_dora", "es") == ()                      # translations: not affected


def test_a_clip_with_the_old_reading_plays_until_it_is_revoiced(client, data_dir):
    """The fixture's stat scene says "98.5%". Its clip was made before the number fix: the reel stays in the
    feeds with that clip (same URL as before), and the re-voiced clip gets a new URL."""
    make_audio(data_dir, hashes=True)
    make_audio(data_dir, pid="1111.00002", hashes=True)
    reel = json.loads((data_dir / "reels" / "1111.00001.json").read_text())
    stat = voice.speakable(reel["scenes"][2])
    assert "98.5" in stat
    (old,) = voice.older_hashes(stat)
    path = data_dir / "audio" / "1111.00001" / "hashes.json"
    hashes = json.loads(path.read_text())
    path.write_text(json.dumps({**hashes, "2": old}))
    assert reel_json(client)["scenes"][2]["audio"] == f"audio/1111.00001/2.mp3?v={old}"
    assert "1111.00001" in [i["paper_id"] for i in client.get("/v1/feed/hot").json()["items"]]
    path.write_text(json.dumps({**hashes, "2": voice.text_hash(stat)}))        # the job re-voiced it
    assert reel_json(client)["scenes"][2]["audio"] == f"audio/1111.00001/2.mp3?v={voice.text_hash(stat)}"
    path.write_text(json.dumps({**hashes, "2": "0123456789ab"}))              # made from other text: no clip
    assert "audio" not in reel_json(client)["scenes"][2]
