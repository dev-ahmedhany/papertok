"""End-to-end run on the fake web, plus the rules for New and pending."""

import json

import httpx

from backend.ingest import db, pipeline, status


def rec(pid, track="ai", primary="cs.AI", published="2026-12-08"):
    return {"id": pid, "title": f"T {pid}", "authors": ["A"], "abstract": "x",
            "primary_category": primary, "categories": [primary], "track": track,
            "published": published}


def test_run_fills_all_three_feeds(net, web, conn):
    web.primary_of = {"2612.11205": "cs.CR"}  # one hot paper lands in the security track
    results = pipeline.run(net, conn, "test-key", log=lambda _: None)

    assert [r.feed for r in results] == ["hot", "trending", "new"]
    assert all(r.ok for r in results)
    assert results[0].count == 96
    assert results[1].count == 3
    # every category returns 3 papers; each track keeps its newest 15:
    # ai has 5 categories (15 papers, all kept), security 1 (3), cloud 3 (9), apps 3 (9),
    # robotics 1 (3), science the other 11 (33 papers -> 15). Total 54.
    assert results[2].count == 54

    track = conn.execute("SELECT track FROM papers WHERE id = '2612.11205'").fetchone()["track"]
    assert track == "security"
    assert conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'hot'").fetchone()[0] == 96


def test_run_keeps_working_when_one_source_is_down(net, web, conn):
    pipeline.run(net, conn, "test-key", log=lambda _: None)
    before = conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'hot'").fetchone()[0]

    web.failing_hosts = {"api.alphaxiv.org"}
    results = {r.feed: r for r in pipeline.run(net, conn, "test-key", log=lambda _: None)}

    assert not results["hot"].ok
    assert results["trending"].ok and results["new"].ok
    # the failed feed keeps its previous rows
    assert conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'hot'").fetchone()[0] == before


def test_rerun_replaces_feed_rows(net, web, conn):
    pipeline.run(net, conn, "test-key", log=lambda _: None)
    assert conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'trending'").fetchone()[0] == 3
    web.hf = json.dumps(json.loads(web.hf)[:1])  # trending now has one paper
    pipeline.run(net, conn, "test-key", log=lambda _: None)
    assert conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'trending'").fetchone()[0] == 1


def test_newest_per_track_keeps_fifteen_each():
    records = [rec(f"ai-{i:03d}", "ai", published=f"2026-12-{(i % 28) + 1:02d}") for i in range(20)]
    records += [rec("sec-1", "security", "cs.CR", "2026-01-01")]
    kept = pipeline.newest_per_track(records, 15)
    ai = [r for r in kept if r["track"] == "ai"]
    assert len(ai) == 15
    assert len([r for r in kept if r["track"] == "security"]) == 1
    dates = [r["published"] for r in kept]
    assert dates == sorted(dates, reverse=True)


def test_pending_follows_hot_then_trending_then_new(conn, tmp_path):
    db.upsert_papers(conn, [rec("n1"), rec("t1"), rec("h2"), rec("h1"), rec("x")], {"t1": 9}, "now")
    db.replace_feed(conn, "hot", ["h1", "h2"], "now")
    db.replace_feed(conn, "trending", ["t1", "h2"], "now")
    db.replace_feed(conn, "new", ["n1", "x"], "now")
    reels = tmp_path / "reels"
    reels.mkdir()
    (reels / "h2.json").write_text("{}")  # already has a reel: skipped

    assert status.pending(conn, reels_dir=reels) == ["h1", "t1", "n1", "x"]
    assert status.pending(conn, limit=2, reels_dir=reels) == ["h1", "t1"]


def test_feed_stats_counts_reels_per_feed(conn, tmp_path):
    db.upsert_papers(conn, [rec("a1"), rec("a2"), rec("s1", "security", "cs.CR")], {}, "t1")
    db.replace_feed(conn, "hot", ["a1", "a2"], "2026-12-10T02:00:00+00:00")
    db.replace_feed(conn, "new", ["a1", "s1"], "2026-12-10T01:00:00+00:00")
    reels = tmp_path / "reels"
    reels.mkdir()
    (reels / "a1.json").write_text("{}")
    (reels / "stray.json").write_text("{}")  # a reel for a paper no feed holds: ignored

    rows = {r["feed"]: r for r in status.feed_stats(conn, reels_dir=reels)}
    assert rows["hot"] == {"feed": "hot", "entries": 2, "with_reel": 1, "missing_reel": 1,
                           "last_run": "2026-12-10T02:00:00+00:00"}
    assert rows["new"]["entries"] == 2 and rows["new"]["with_reel"] == 1 and rows["new"]["missing_reel"] == 1
    assert rows["trending"] == {"feed": "trending", "entries": 0, "with_reel": 0, "missing_reel": 0,
                                "last_run": None}

    text = status.format_feed_stats(status.feed_stats(conn, reels_dir=reels))
    assert text.splitlines()[1].split()[:4] == ["hot", "2", "1", "1"]
    assert "never" in text  # trending has never run


def test_feed_replace_rolls_back_on_bad_row(conn):
    db.upsert_papers(conn, [rec("keep")], {}, "now")
    db.replace_feed(conn, "new", ["keep"], "now")
    try:
        db.replace_feed(conn, "new", ["keep", "missing-paper"], "later")  # FK violation
    except Exception:
        pass
    rows = [r["paper_id"] for r in conn.execute("SELECT paper_id FROM feed_entries WHERE feed = 'new'")]
    assert rows == ["keep"]


def test_new_feed_is_all_or_nothing(net, web, conn, monkeypatch):
    monkeypatch.setattr("backend.ingest.net.time.sleep", lambda s: None)  # no real backoff in tests
    pipeline.run(net, conn, "test-key", log=lambda _: None)
    before = conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'new'").fetchone()[0]

    real_handler = web.handler

    def one_category_down(request):
        if "cat%3Ahep-th" in str(request.url) or "cat:hep-th" in str(request.url):
            return httpx.Response(429)
        return real_handler(request)

    net.client = httpx.Client(transport=httpx.MockTransport(one_category_down))
    results = {r.feed: r for r in pipeline.run(net, conn, "test-key", log=lambda _: None)}

    assert not results["new"].ok
    assert "1 of 24 categories failed (hep-th)" in results["new"].note
    assert conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'new'").fetchone()[0] == before
    assert results["hot"].ok and results["trending"].ok
