"""The reel-feed step: papers with a valid reel end up in the New feed, and nothing else changes."""

import copy
import json

from backend.ingest import db, reelfeed

ABSTRACT = "We train a model and it reaches 42% accuracy on the test set."


def good_reel(pid):
    return {
        "schema": 1, "paper_id": pid, "lang": "en", "title": "T", "authors": ["A"], "more_authors": 0,
        "track": "science", "category": "physics.optics", "published": "2026-12-08",
        "accent": "teal", "emoji": "🔬",
        "scenes": [
            {"type": "hook", "text": "Hook?", "ms": 3500},
            {"type": "point", "icon": "science", "title": "The idea", "text": "Text.", "ms": 5000},
            {"type": "stat", "value": "42%", "label": "accuracy", "ms": 4000},
            {"type": "point", "icon": "bolt", "title": "Speed", "text": "Fast.", "ms": 5000},
            {"type": "why", "text": "Why it matters.", "ms": 4500},
            {"type": "outro", "text": "Read the paper", "ms": 3000},
        ],
        "links": {"arxiv": f"https://arxiv.org/abs/{pid}", "pdf": f"https://arxiv.org/pdf/{pid}",
                  "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}"},
    }


def add_paper(conn, pid, published="2026-12-08"):
    db.upsert_papers(conn, [{
        "id": pid, "title": f"Paper {pid}", "authors": ["A"], "abstract": ABSTRACT,
        "primary_category": "physics.optics", "categories": ["physics.optics"],
        "track": "science", "arxiv_track": "physics", "published": published,
    }], {}, "2026-12-10T00:00:00+00:00")


def new_ids(conn):
    return [r[0] for r in conn.execute("SELECT paper_id FROM feed_entries WHERE feed = 'new' ORDER BY rank")]


def test_adds_only_valid_reels_after_existing_new_rows(tmp_path):
    conn = db.connect(tmp_path / "papertok.db")
    reels = tmp_path / "reels"
    reels.mkdir()
    add_paper(conn, "2612.00001", "2026-12-08")   # already in New, with a reel
    add_paper(conn, "2612.00002", "2026-12-09")   # valid reel, not in New
    add_paper(conn, "2612.00003", "2026-12-10")   # invalid reel
    add_paper(conn, "2612.00004", "2026-12-07")   # no reel at all
    db.replace_feed(conn, "new", ["2612.00001"], "2026-12-10T00:00:00+00:00")
    (reels / "2612.00001.json").write_text(json.dumps(good_reel("2612.00001")))
    (reels / "2612.00002.json").write_text(json.dumps(good_reel("2612.00002")))
    bad = copy.deepcopy(good_reel("2612.00003"))
    bad["scenes"][1]["text"] = "**Bold** markdown."
    (reels / "2612.00003.json").write_text(json.dumps(bad))

    added = reelfeed.add_reels_to_new(conn, reels, "2026-12-11T00:00:00+00:00")

    assert added == 1
    assert new_ids(conn) == ["2612.00001", "2612.00002"]  # existing rank kept, new one after it


def test_running_twice_adds_nothing_new(tmp_path):
    conn = db.connect(tmp_path / "papertok.db")
    reels = tmp_path / "reels"
    reels.mkdir()
    add_paper(conn, "2612.00005")
    (reels / "2612.00005.json").write_text(json.dumps(good_reel("2612.00005")))
    assert reelfeed.add_reels_to_new(conn, reels, "t") == 1
    assert reelfeed.add_reels_to_new(conn, reels, "t") == 0
    assert new_ids(conn) == ["2612.00005"]


def test_hot_and_trending_are_not_touched(tmp_path):
    conn = db.connect(tmp_path / "papertok.db")
    reels = tmp_path / "reels"
    reels.mkdir()
    add_paper(conn, "2612.00006")
    (reels / "2612.00006.json").write_text(json.dumps(good_reel("2612.00006")))
    reelfeed.add_reels_to_new(conn, reels, "t")
    feeds = {r[0] for r in conn.execute("SELECT feed FROM feed_entries WHERE paper_id = '2612.00006'")}
    assert feeds == {"new"}


def test_missing_reel_folder_is_a_no_op(tmp_path):
    conn = db.connect(tmp_path / "papertok.db")
    add_paper(conn, "2612.00007")
    assert reelfeed.add_reels_to_new(conn, tmp_path / "nope", "t") == 0


def test_physics_taxonomy_includes_math_ph():
    from backend.ingest.config import arxiv_track_of
    assert arxiv_track_of("math-ph") == "physics"
