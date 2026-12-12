"""Interest links in the accounts service: /v1/me/interests, medRxiv/OpenAlex only for sv >= 2, interest seeding."""
import sqlite3

from backend.accounts.embeddings import embed_missing
from backend.accounts.papers import PapersDb
from backend.accounts.tests.conftest import bearer
from backend.accounts.tests.test_foryou import LLM, LLM2, ROBOT, ROBOT2, SEC, ids

DENT = "Dental caries and tooth enamel in children: a clinical study of dental sealants."
DENT2 = "Dentists compare dental implant coatings and gingival healing in teeth."


def migrate(papers):
    """What the ingest agent does to the real db: source/paper_url columns and the paper_interests table."""
    con = sqlite3.connect(papers.path)
    con.execute("ALTER TABLE papers ADD COLUMN source TEXT NOT NULL DEFAULT 'arxiv'")
    con.execute("ALTER TABLE papers ADD COLUMN paper_url TEXT")
    con.execute("CREATE TABLE paper_interests (paper_id TEXT, slug TEXT, PRIMARY KEY (paper_id, slug))")
    con.commit()
    con.close()


def tag(papers, pid, source=None, slug=None):
    con = sqlite3.connect(papers.path)
    if source:
        con.execute("UPDATE papers SET source=? WHERE id=?", (source, pid))
    if slug:
        con.execute("INSERT INTO paper_interests VALUES (?,?)", (pid, slug))
    con.commit()
    con.close()


# ---- /v1/me/interests ----------------------------------------------------------------------------------------
def test_interests_crud_canonical_slugs_and_validation(env, session):
    c, h = env.client, bearer(session["token"])
    assert c.get("/v1/me/interests", headers=h).json() == {"interests": []}
    assert c.put("/v1/me/interests", json={"interests": ["Dental", "dentists", "dentist", "dentistry"]}, headers=h).json() == {"interests": ["dentistry"]}
    assert c.get("/v1/me/interests", headers=h).json() == {"interests": ["dentistry"]}
    r = c.put("/v1/me/interests", json={"interests": ["dentistry", "wizard"]}, headers=h)
    assert (r.status_code, r.json()) == (400, {"error": "unknown_interest", "unknown": ["wizard"]})
    assert c.get("/v1/me/interests", headers=h).json() == {"interests": ["dentistry"]}          # unchanged by the bad put
    for bad in ({}, {"interests": "dentistry"}, {"interests": [1]}, {"interests": ["dentistry"] * 11}):
        assert c.put("/v1/me/interests", json=bad, headers=h).status_code == 400, bad
    assert c.put("/v1/me/interests", json={"interests": []}, headers=h).json() == {"interests": []}


def test_interests_need_a_session_and_are_per_account_and_deleted_with_it(env, session):
    c, h = env.client, bearer(session["token"])
    assert c.get("/v1/me/interests").status_code == 401 and c.put("/v1/me/interests", json={"interests": []}).status_code == 401
    c.put("/v1/me/interests", json={"interests": ["dentistry"]}, headers=h)
    from backend.accounts.tests.conftest import email_login
    other = bearer(email_login(env, "bob@example.com")["token"])
    assert c.get("/v1/me/interests", headers=other).json() == {"interests": []}
    assert c.delete("/v1/me", headers=h).status_code == 200
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    assert con.execute("SELECT COUNT(*) FROM interests").fetchone()[0] == 0


# ---- medRxiv / OpenAlex only for sv >= 2 -------------------------------------------------------------------------
def seed_sources(papers):
    papers.add("2612.1", "ai", LLM, trending=0)
    papers.add("medrxiv-2026.06.01.1", "science", DENT, trending=1)
    papers.add("openalex-W7", "science", DENT2, trending=2)
    migrate(papers)                                   # the fixture inserts old-style rows, so migrate after adding
    tag(papers, "medrxiv-2026.06.01.1", "medrxiv", "dentistry")
    tag(papers, "openalex-W7", "openalex", "dentistry")


def test_recommend_hides_other_sources_from_old_clients(env, papers):
    seed_sources(papers)
    c = env.client
    for body in ({}, {"sv": 0}, {"sv": 1}):
        assert ids(c.post("/v1/recommend", json=body)) == ["2612.1"], body
    # sv 2 shows other sources, but dentistry papers only to someone who chose dentistry (wave 8: no leaking)
    assert set(ids(c.post("/v1/recommend", json={"sv": 2}))) == {"2612.1"}
    assert set(ids(c.post("/v1/recommend", json={"sv": 2, "interests": ["dentistry"]}))) == {"2612.1", "medrxiv-2026.06.01.1", "openalex-W7"}
    assert c.post("/v1/recommend", json={"sv": "2"}).status_code == 400


def test_for_you_honours_sv_and_asks_the_api_for_that_level(env, papers, session):
    seed_sources(papers)
    h = bearer(session["token"])
    assert ids(env.client.get("/v1/me/for-you", headers=h)) == ["2612.1"]
    assert env.reels.svs and set(env.reels.svs) == {0}
    env.reels.svs.clear()
    assert len(ids(env.client.get("/v1/me/for-you?sv=2", headers=h))) == 1             # dental papers need the interest
    env.client.put("/v1/me/interests", json={"interests": ["dentistry"]}, headers=h)
    assert len(ids(env.client.get("/v1/me/for-you?sv=2", headers=h))) == 3
    assert set(env.reels.svs) == {2}                       # reels are fetched with the client's scene level
    assert len(ids(env.client.get("/v1/me/for-you?sv=abc", headers=h))) == 1


def test_db_without_the_new_columns_keeps_working(env, papers):
    papers.add("2612.1", "ai", LLM, trending=0)
    assert ids(env.client.post("/v1/recommend", json={"sv": 2})) == ["2612.1"]
    assert ids(env.client.post("/v1/recommend", json={"interests": ["dentistry"]})) == ["2612.1"]


# ---- interest seeding -----------------------------------------------------------------------------------------------
def dental_world(papers):
    papers.add("2612.2", "ai", LLM2, trending=3)
    papers.add("2612.3", "robotics", ROBOT, trending=4)
    papers.add("2612.4", "security", SEC, trending=5)
    papers.add("openalex-W8", "science", DENT, trending=9)      # untagged but dental: the seed should pull it up
    # an OLD tagged paper (outside the 14-day window) still feeds the centroid
    papers.add("openalex-W1", "science", "Dentists treat dental caries with sealants on teeth.", days_old=40)
    seed_sources(papers)
    tag(papers, "openalex-W8", "openalex")
    tag(papers, "openalex-W1", "openalex", "dentistry")


def test_interest_seeds_a_new_account_without_likes(env, papers, session):
    dental_world(papers)
    h, c = bearer(session["token"]), env.client
    cold = ids(c.get("/v1/me/for-you?sv=2&limit=20", headers=h))
    c.put("/v1/me/interests", json={"interests": ["dentistry"]}, headers=h)
    seeded = ids(c.get("/v1/me/for-you?sv=2&limit=20", headers=h))
    assert cold != seeded and seeded[0] in ("medrxiv-2026.06.01.1", "openalex-W7", "openalex-W8")
    assert set(seeded[:3]) == {"medrxiv-2026.06.01.1", "openalex-W7", "openalex-W8"}      # dental first, then the rest
    dental = {"medrxiv-2026.06.01.1", "openalex-W7"}                           # the TAGGED ones; W8 is untagged
    assert not (set(cold) & dental) and set(seeded) == set(cold) | dental | {"openalex-W1"}      # no interest: no dental papers; with it the window is 45 days (W1 is 40 days old)


def test_seed_fades_with_likes_and_stops_at_three(env, papers, session):
    dental_world(papers)
    h, c = bearer(session["token"]), env.client
    c.put("/v1/me/interests", json={"interests": ["dentistry"]}, headers=h)
    for p in ("2612.3",):                                              # one robotics like: the seed still weighs 2 likes
        c.post(f"/v1/me/likes/{p}", headers=h)
    assert ids(c.get("/v1/me/for-you?sv=2&limit=20", headers=h))[0] in ("medrxiv-2026.06.01.1", "openalex-W7", "openalex-W8")
    c.post("/v1/me/likes/2612.2", headers=h)
    c.post("/v1/me/likes/2612.4", headers=h)                            # three likes: no seed any more
    with_seed = ids(c.get("/v1/me/for-you?sv=2&limit=20", headers=h))
    c.put("/v1/me/interests", json={"interests": []}, headers=h)
    without = ids(c.get("/v1/me/for-you?sv=2&limit=20", headers=h))
    assert [i for i in with_seed if i in without] == without       # same order for the non-dental part: the seed is off


def test_anonymous_recommend_takes_interests(env, papers):
    dental_world(papers)
    c = env.client
    got = ids(c.post("/v1/recommend", json={"sv": 2, "interests": ["Dental"], "limit": 20}))
    assert set(got[:3]) == {"medrxiv-2026.06.01.1", "openalex-W7", "openalex-W8"}
    assert c.post("/v1/recommend", json={"interests": ["wizard"]}).status_code == 400
    assert c.post("/v1/recommend", json={"interests": "dentistry"}).status_code == 400
    assert c.post("/v1/recommend", json={"interests": ["dentistry"] * 11}).status_code == 400
    # likes come first: three likes turn the seed off
    three = ids(c.post("/v1/recommend", json={"sv": 2, "liked": ["2612.1", "2612.2", "2612.3"], "interests": ["dentistry"], "limit": 20}))
    plain = ids(c.post("/v1/recommend", json={"sv": 2, "liked": ["2612.1", "2612.2", "2612.3"], "limit": 20}))
    assert [i for i in three if i in plain] == plain


# ---- embeddings job ---------------------------------------------------------------------------------------------------
def test_backfill_embeds_other_sources_and_old_tagged_papers(env, papers):
    dental_world(papers)
    wanted = PapersDb(papers.path).backfill_ids("2026-01-01")
    assert {"medrxiv-2026.06.01.1", "openalex-W7", "openalex-W1"} <= set(wanted)
    old_cutoff = PapersDb(papers.path).backfill_ids("2099-01-01")          # nothing is "recent": feed papers + tagged ones remain
    assert "openalex-W1" in old_cutoff and "medrxiv-2026.06.01.1" in old_cutoff
    from backend.accounts.db import Db
    db = Db(env.cfg.data_dir / "accounts.db")
    assert embed_missing(db, PapersDb(papers.path), env.embedder, wanted) == len(set(wanted))
