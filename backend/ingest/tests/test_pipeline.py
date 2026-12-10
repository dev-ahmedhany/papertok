"""End-to-end run on the fake web, plus the rules for New and pending."""

import json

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


def test_stats_summary(conn, tmp_path):
    db.upsert_papers(conn, [rec("a1"), rec("s1", "security", "cs.CR")], {}, "now")
    db.replace_feed(conn, "new", ["a1", "s1"], "now")
    s = status.stats(conn, reels_dir=tmp_path / "none")
    assert s["papers"] == 2
    assert s["by_track"]["ai"] == 1 and s["by_track"]["security"] == 1
    assert s["pending"] == 2 and s["reels"] == 0
    assert "feed new" in status.format_stats(s)


def test_feed_replace_rolls_back_on_bad_row(conn):
    db.upsert_papers(conn, [rec("keep")], {}, "now")
    db.replace_feed(conn, "new", ["keep"], "now")
    try:
        db.replace_feed(conn, "new", ["keep", "missing-paper"], "later")  # FK violation
    except Exception:
        pass
    rows = [r["paper_id"] for r in conn.execute("SELECT paper_id FROM feed_entries WHERE feed = 'new'")]
    assert rows == ["keep"]
