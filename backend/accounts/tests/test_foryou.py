from datetime import date

import numpy as np

from backend.accounts import foryou
from backend.accounts.embeddings import embed_missing, main as embeddings_main
from backend.accounts.papers import PapersDb
from backend.accounts.tests.conftest import NOW, bearer, email_login

ROBOT = "Robot grasping uses tactile sensors and gripper control for manipulation tasks."
ROBOT2 = "Tactile sensors help a robot gripper with grasping and manipulation of objects."
ROBOT3 = "Gripper control and manipulation planning for a robot arm with tactile feedback."
LLM = "Language models reasoning with tokens and transformers for text generation benchmarks."
LLM2 = "Transformers language models improve reasoning on text benchmarks with better tokens."
SEC = "Malware vulnerability exploits and encryption attacks on authentication protocols."


def ids(r):
    return [i["paper_id"] for i in r.json()["items"]]


def like(c, h, *pids):
    for p in pids:
        assert c.post(f"/v1/me/likes/{p}", headers=h).status_code == 200


# ---- likes CRUD + auth -------------------------------------------------------------------------------
def test_likes_crud_newest_first_and_idempotent(env, session):
    c, h = env.client, bearer(session["token"])
    assert c.get("/v1/me/likes", headers=h).json() == {"paper_ids": []}
    for pid in ("2612.1", "2612.2", "2612.3"):
        env.clock.t += 60
        assert c.post(f"/v1/me/likes/{pid}", headers=h).json() == {"ok": True}
    assert c.get("/v1/me/likes", headers=h).json() == {"paper_ids": ["2612.3", "2612.2", "2612.1"]}
    env.clock.t += 60
    c.post("/v1/me/likes/2612.1", headers=h)                       # liking again: no duplicate, moves to the top
    assert c.get("/v1/me/likes", headers=h).json() == {"paper_ids": ["2612.1", "2612.3", "2612.2"]}
    assert c.delete("/v1/me/likes/2612.3", headers=h).json() == {"ok": True}
    assert c.delete("/v1/me/likes/2612.3", headers=h).status_code == 200      # idempotent
    assert c.get("/v1/me/likes", headers=h).json() == {"paper_ids": ["2612.1", "2612.2"]}


def test_likes_are_per_account_validated_and_deleted_with_account(env, session):
    c, h = env.client, bearer(session["token"])
    other = bearer(email_login(env, "bob@example.com")["token"])
    like(c, h, "2612.1")
    assert c.get("/v1/me/likes", headers=other).json() == {"paper_ids": []}
    assert c.post("/v1/me/likes/bad id!", headers=h).status_code == 400
    assert c.post("/v1/me/likes/-x", headers=h).status_code == 400
    c.put("/v1/me/topics", json={"tracks": ["ai"]}, headers=h)
    c.delete("/v1/me", headers=h)
    import sqlite3
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    assert con.execute("SELECT COUNT(*) FROM likes").fetchone()[0] == 0
    assert con.execute("SELECT COUNT(*) FROM topics").fetchone()[0] == 0


def test_like_limit(env, session, monkeypatch):
    from backend.accounts import app as appmod
    monkeypatch.setattr(appmod, "MAX_LIKES", 2)
    c, h = env.client, bearer(session["token"])
    like(c, h, "a1", "a2")
    assert c.post("/v1/me/likes/a3", headers=h).status_code == 429
    assert c.post("/v1/me/likes/a1", headers=h).status_code == 200     # re-liking a known paper is fine


def test_topics_put_get_validation(env, session):
    c, h = env.client, bearer(session["token"])
    assert c.put("/v1/me/topics", json={"tracks": ["robotics", "ai", "ai"]}, headers=h).json() == {"tracks": ["robotics", "ai"]}
    assert c.get("/v1/me/topics", headers=h).json() == {"tracks": ["robotics", "ai"]}
    for bad in ({"tracks": ["nope"]}, {"tracks": "ai"}, {"tracks": [1]}, {}):
        assert c.put("/v1/me/topics", json=bad, headers=h).status_code == 400
    assert c.put("/v1/me/topics", json={"tracks": []}, headers=h).json() == {"tracks": []}


def test_everything_requires_a_session(env):
    c = env.client
    for r in (c.get("/v1/me/likes"), c.post("/v1/me/likes/x1"), c.delete("/v1/me/likes/x1"),
              c.get("/v1/me/topics"), c.put("/v1/me/topics", json={"tracks": []}), c.get("/v1/me/for-you")):
        assert r.status_code == 401 and r.json() == {"error": "bad_session"}


# ---- ranking ------------------------------------------------------------------------------------------
def test_taste_ranks_similar_papers_first_and_excludes_liked_and_saved(env, session, papers):
    papers.add("r1", "robotics", ROBOT)
    papers.add("r2", "robotics", ROBOT2)
    papers.add("r3", "robotics", ROBOT3)
    papers.add("l1", "ai", LLM)
    papers.add("l2", "ai", LLM2)
    papers.add("s1", "security", SEC)
    c, h = env.client, bearer(session["token"])
    like(c, h, "r1")
    r = c.get("/v1/me/for-you?limit=20", headers=h)
    got = ids(r)
    assert "r1" not in got                                              # liked: excluded
    assert set(got[:2]) <= {"r2", "r3"} and set(got) == {"r2", "r3", "l1", "l2", "s1"}
    # saving removes a paper from the feed too
    c.put("/v1/me/saved", json={"paper_ids": ["r2"]}, headers=h)
    assert "r2" not in ids(c.get("/v1/me/for-you?limit=20", headers=h))


def test_items_are_the_api_reels_unchanged_with_audio(env, session, papers):
    papers.add("r2", "robotics", ROBOT2)
    r = env.client.get("/v1/me/for-you", headers=bearer(session["token"]))
    assert r.json()["items"] == [env.reels.reels["r2"]]
    assert r.json()["items"][0]["scenes"][0]["audio"] == "audio/r2/0.mp3" and r.json()["next_cursor"] is None


def test_window_and_missing_reel_files(env, session, papers):
    papers.add("new1", "ai", LLM, days_old=2)
    papers.add("edge", "ai", LLM2, days_old=14)
    papers.add("old", "ai", LLM, days_old=15)                       # outside the 14-day window
    papers.add("noreel", "ai", LLM, days_old=1, reel=False)         # no reel file yet
    assert set(ids(env.client.get("/v1/me/for-you", headers=bearer(session["token"])))) == {"new1", "edge"}


def test_recency_weighting_of_likes(env, session, papers):
    papers.add("oldlike", "robotics", ROBOT, days_old=1)
    papers.add("newlike", "ai", LLM, days_old=1)
    papers.add("cand_r", "robotics", ROBOT2)
    papers.add("cand_l", "ai", LLM2)
    c, h = env.client, bearer(session["token"])
    env.clock.t -= 28 * 86400
    like(c, h, "oldlike")                                           # liked 28 days ago: weight 1/16
    env.clock.t += 28 * 86400
    like(c, h, "newlike")                                           # liked now: weight 1
    got = ids(c.get("/v1/me/for-you", headers=h))
    assert got[0] == "cand_l" and got.index("cand_l") < got.index("cand_r")


def test_half_life_is_seven_days():
    a, b = np.array([1.0, 0.0]), np.array([0.0, 1.0])
    t = foryou.taste_vector([(a, 0.0), (b, 7 * 86400.0)], now=7 * 86400.0)      # a is 7 days old -> weight 0.5
    assert np.allclose(t, np.array([0.5, 1.0]) / np.linalg.norm([0.5, 1.0]))
    assert foryou.taste_vector([], now=0.0) is None


def test_freshness_and_hotness_break_ties(env, session, papers):
    for pid, kw in {"a_cold": dict(days_old=10), "b_fresh": dict(days_old=1), "c_hot": dict(days_old=10, hot=0)}.items():
        papers.add(pid, "ai", LLM2, **kw)                           # identical text: cosine ties
    papers.add("liked", "ai", LLM)
    c, h = env.client, bearer(session["token"])
    like(c, h, "liked")
    got = ids(c.get("/v1/me/for-you", headers=h))
    assert got.index("b_fresh") < got.index("a_cold") and got.index("c_hot") < got.index("a_cold")


def test_score_weights():
    today = date(2026, 12, 10)
    taste = np.array([1.0, 0.0])
    near = foryou.Candidate("near", "ai", today, np.array([1.0, 0.0]))
    far = foryou.Candidate("far", "robotics", today, np.array([0.0, 1.0]), hot_rank=0)    # hot but off-topic
    # cosine 0.6 beats hotness 0.2 even when the other paper is rank 0
    assert foryou.rank_for_you([far, near], taste, [], today) == ["near", "far"]
    assert foryou.hotness(far) == 1.0 and foryou.hotness(near) == 0.0
    assert foryou.freshness(today, today) == 1.0 and foryou.freshness(date(2026, 11, 26), today) == 0.0


# ---- diversity ----------------------------------------------------------------------------------------
def test_never_more_than_three_same_track_in_a_row():
    today = date(2026, 12, 10)
    taste = np.array([1.0, 0.0])
    cands = [foryou.Candidate(f"ai{i}", "ai", today, np.array([1.0, 0.0])) for i in range(8)]
    cands += [foryou.Candidate(f"sec{i}", "security", today, np.array([0.0, 1.0])) for i in range(3)]
    order = foryou.rank_for_you(cands, taste, [], today)
    tracks = [("ai" if i.startswith("ai") else "security") for i in order]
    assert len(order) == 11 and tracks[:3] == ["ai"] * 3 and tracks[3] == "security"
    runs = max(len(list(g)) for _, g in __import__("itertools").groupby(tracks))
    assert runs <= 3                                        # 8 ai + 3 security can be arranged so no run exceeds 3
    assert all(len(set(tracks[i:i + 4])) > 1 for i in range(len(tracks) - 3))


def test_single_track_still_returns_everything():
    today = date(2026, 12, 10)
    cands = [foryou.Candidate(f"a{i}", "ai", today, np.array([1.0, 0.0])) for i in range(6)]
    assert sorted(foryou.rank_for_you(cands, np.array([1.0, 0.0]), [], today)) == [f"a{i}" for i in range(6)]


# ---- cold start ----------------------------------------------------------------------------------------
def test_cold_start_topics_then_trending(env, session, papers):
    papers.add("t_ai_1", "ai", LLM, trending=0)
    papers.add("t_sec_5", "security", SEC, trending=5)
    papers.add("t_rob_2", "robotics", ROBOT, trending=2)
    papers.add("t_sec_9", "security", SEC, trending=9)
    papers.add("untrended", "science", "Galaxies and telescopes. stars dust")
    c, h = env.client, bearer(session["token"])
    assert ids(c.get("/v1/me/for-you?limit=20", headers=h)) == ["t_ai_1", "t_rob_2", "t_sec_5", "t_sec_9", "untrended"]
    c.put("/v1/me/topics", json={"tracks": ["security", "robotics"]}, headers=h)
    got = ids(c.get("/v1/me/for-you?limit=20", headers=h))
    assert got[:3] == ["t_rob_2", "t_sec_5", "t_sec_9"] and got[3:] == ["t_ai_1", "untrended"]   # topics first, each by trending rank


def test_after_first_like_taste_takes_over_from_topics(env, session, papers):
    papers.add("liked", "robotics", ROBOT)
    papers.add("rob", "robotics", ROBOT2, trending=9)
    papers.add("sec", "security", SEC, trending=0)
    c, h = env.client, bearer(session["token"])
    c.put("/v1/me/topics", json={"tracks": ["security"]}, headers=h)
    assert ids(c.get("/v1/me/for-you", headers=h))[0] == "sec"          # cold start: topic first
    like(c, h, "liked")
    assert ids(c.get("/v1/me/for-you", headers=h))[0] == "rob"          # taste now wins


def test_likes_without_vectors_fall_back_to_cold_start(env, session, papers):
    papers.add("cand", "ai", LLM, trending=0)
    like(env.client, bearer(session["token"]), "unknown-paper")            # liked something not in the papers db
    assert ids(env.client.get("/v1/me/for-you", headers=bearer(session["token"]))) == ["cand"]


# ---- paging -------------------------------------------------------------------------------------------
def test_paging_covers_everything_once(env, session, papers):
    for i in range(7):
        papers.add(f"p{i}", ["ai", "security", "robotics"][i % 3], LLM + f" word{i}", trending=i)
    c, h = env.client, bearer(session["token"])
    seen, cursor = [], ""
    while cursor is not None:
        body = c.get(f"/v1/me/for-you?limit=3&cursor={cursor}", headers=h).json()
        seen += [i["paper_id"] for i in body["items"]]
        cursor = body["next_cursor"]
    assert sorted(seen) == sorted(f"p{i}" for i in range(7)) and len(seen) == 7
    assert c.get("/v1/me/for-you?limit=abc", headers=h).status_code == 400
    assert c.get("/v1/me/for-you?cursor=99", headers=h).json() == {"items": [], "next_cursor": None}
    assert len(c.get("/v1/me/for-you?limit=500", headers=h).json()["items"]) == 7        # clamped to 20


def test_unservable_reels_are_skipped_and_page_is_filled(env, session, papers):
    for i in range(5):
        papers.add(f"p{i}", "ai", LLM + f" w{i}", trending=i)
    del env.reels.reels["p0"], env.reels.reels["p1"]                                      # API says 404 for these
    body = env.client.get("/v1/me/for-you?limit=2", headers=bearer(session["token"])).json()
    assert [i["paper_id"] for i in body["items"]] == ["p2", "p3"] and body["next_cursor"] == 4


# ---- embeddings -----------------------------------------------------------------------------------------
def test_vectors_are_stored_and_reused_and_new_papers_are_incremental(env, session, papers):
    papers.add("a", "ai", LLM)
    papers.add("b", "ai", LLM2)
    c, h = env.client, bearer(session["token"])
    c.get("/v1/me/for-you", headers=h)
    assert env.embedder.calls == 2
    c.get("/v1/me/for-you", headers=h)
    assert env.embedder.calls == 2                                    # reused from SQLite
    papers.add("c", "ai", SEC)
    c.get("/v1/me/for-you", headers=h)
    assert env.embedder.calls == 3                                    # only the new paper


def test_backfill_command_and_stats(env, papers, capsys):
    papers.add("a", "ai", LLM, hot=0)
    papers.add("b", "ai", LLM2, days_old=60, trending=1)               # old, but in a feed
    papers.add("c", "ai", SEC, days_old=60)                            # old and in no feed: not worth a vector
    args = ["backfill", "--data-dir", str(env.cfg.data_dir)]
    import os
    os.environ["PAPERTOK_DB"] = str(env.cfg.papers_db)
    try:
        assert embeddings_main(args, embedder=env.embedder) == 0
        assert "embedded 2 new papers" in capsys.readouterr().out
        assert embeddings_main(args, embedder=env.embedder) == 0       # incremental: nothing new
        assert "embedded 0 new papers" in capsys.readouterr().out
        embeddings_main(["stats", "--data-dir", str(env.cfg.data_dir)], embedder=env.embedder)
        assert "vectors: 2" in capsys.readouterr().out
    finally:
        del os.environ["PAPERTOK_DB"]


def test_embed_missing_respects_cap_and_unknown_ids(env, papers):
    from backend.accounts.db import Db
    for i in range(5):
        papers.add(f"p{i}", "ai", LLM + f" x{i}")
    db = Db(env.cfg.data_dir / "accounts.db")
    assert embed_missing(db, PapersDb(env.cfg.papers_db), env.embedder, ["p0", "p1", "p2", "ghost", "p3"], cap=2, batch=1) == 2
    assert embed_missing(db, PapersDb(env.cfg.papers_db), env.embedder, ["p0", "p1", "ghost"]) == 0


# ---- wave 8: multi-interest, MMR, gating -------------------------------------------------------------------
def _unit(*xs):
    v = np.array(xs, dtype=float)
    return v / np.linalg.norm(v)


def test_two_interests_both_appear_not_their_average():
    today = date(2026, 12, 10)
    a, b = _unit(1, 0, 0), _unit(0, 1, 0)
    cands = [foryou.Candidate(f"a{i}", "robotics", today, _unit(1, 0.05 * i, 0)) for i in range(10)]
    cands += [foryou.Candidate(f"b{i}", "science", today, _unit(0.05 * i, 1, 0)) for i in range(10)]
    likes = [a, a, a, b]                                           # 3 likes of A, 1 of B
    taste = foryou.taste_vector([(v, 0.0) for v in likes], now=0.0)
    top = foryou.rank_for_you(cands, taste, [], today, likes)[:8]
    assert sum(i.startswith("a") for i in top) >= 5 and sum(i.startswith("b") for i in top) >= 2   # share ~ 3:1, B not lost


def test_hot_but_irrelevant_paper_does_not_crowd_the_page():
    today = date(2026, 12, 10)
    taste = _unit(1, 0)
    cands = [foryou.Candidate(f"on{i}", "ai", today, _unit(1, 0.1 * i)) for i in range(5)]
    cands.append(foryou.Candidate("hot_off", "ai", today, _unit(0, 1), hot_rank=0))
    assert foryou.rank_for_you(cands, taste, [], today, [taste, taste])[-1] == "hot_off"


def test_mmr_spreads_near_duplicates():
    vecs = {"t0": _unit(1, 0.01, 0), "t1": _unit(1, 0.02, 0), "t2": _unit(1, 0.03, 0), "other": _unit(1, 1, 0)}
    scores = {"t0": 1.0, "t1": 0.99, "t2": 0.98, "other": 0.9}
    order = foryou.mmr_order(["t0", "t1", "t2", "other"], scores, vecs)
    assert order[0] == "t0" and order.index("other") == 1          # the different paper comes before the second twin


def test_cluster_likes_separates_topics():
    a, b = _unit(1, 0.1, 0), _unit(1, -0.1, 0)
    c = _unit(0, 0, 1)
    cl = foryou.cluster_likes([a, b, c])
    assert sorted(n for _, n in cl) == [1, 2]
    assert len(foryou.cluster_likes([a, b])) == 1


def test_dentistry_papers_are_not_shown_to_users_without_the_interest(env, papers):
    from backend.accounts.tests.test_interests import seed_sources
    seed_sources(papers)
    c = env.client
    assert not [i for i in ids(c.post("/v1/recommend", json={"sv": 2})) if i.startswith(("openalex", "medrxiv"))]
    got = ids(c.post("/v1/recommend", json={"sv": 2, "interests": ["dentistry"]}))
    assert "openalex-W7" in got
