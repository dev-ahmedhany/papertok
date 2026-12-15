"""Interest endpoints, source/paper_url/notice fields, and the CLI. Uses a temp db and a temp interest catalog."""
import json
import sqlite3

import pytest
from fastapi.testclient import TestClient

from backend import interests
from backend.api import app as api_app
from backend.api import interests as cli
from backend.api.app import create_app
from backend.api.tests.test_api import ABSTRACT, data_dir, types  # noqa: F401  (fixtures)

MED = "medrxiv-2026.06.01.26354321"
MED2 = "medrxiv-2026.06.02.26354999"
URL = "https://www.medrxiv.org/content/10.1101/2026.06.01.26354321v1"


def definition(**kw):
    return {"slug": "dentistry", "aliases": ["dentist", "dentists", "dental"], "title": "Dentistry", "audience": "dentists", "health": True,
            "headline": "New dental research", "description": "Dental preprints.", "min_reels": 2,
            "match": {"categories": [], "keywords": ["dental"]}, **kw}


@pytest.fixture
def setup(data_dir, tmp_path, monkeypatch):
    cat = tmp_path / "interests"
    cat.mkdir()
    (cat / "dentistry.json").write_text(json.dumps(definition()))
    (cat / "doctor.json").write_text(json.dumps(definition(slug="doctor", aliases=["doctors"], title="Medicine",
                                                           min_reels=1, health=False, match={"keywords": ["clinic"]})))
    (cat / "retired.json").write_text(json.dumps(definition(slug="retired", aliases=["old"], disabled=True)))
    monkeypatch.setattr(interests, "INTERESTS_DIR", cat)

    real = api_app._load_validator()          # medRxiv ids/links are not arXiv ones: skip the arXiv-only checks for them
    monkeypatch.setattr(api_app, "_load_validator",
                        lambda: (lambda reel: [] if str(reel.get("paper_id")).startswith("medrxiv-") else real(reel)))

    con = sqlite3.connect(data_dir / "papertok.db")
    con.execute("ALTER TABLE papers ADD COLUMN source TEXT NOT NULL DEFAULT 'arxiv'")
    con.execute("ALTER TABLE papers ADD COLUMN paper_url TEXT")
    con.execute("CREATE TABLE paper_interests (paper_id TEXT, slug TEXT, PRIMARY KEY (paper_id, slug))")
    for pid, pub, url in ((MED, "2026-06-01", URL), (MED2, "2026-06-02", "https://www.medrxiv.org/content/x2v1")):
        con.execute("INSERT INTO papers (id,title,authors,abstract,primary_category,categories,track,published,hf_upvotes,fetched_at,"
                    "source,paper_url) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)",
                    (pid, "T " + pid, json.dumps(["Dr Tooth"]), "A dental study of 120 patients. It reports caries rates.",
                     "medrxiv:dentistry and oral medicine", "[]", "science", pub, None, "now", "medrxiv", url))
    for pid, slug in (("1111.00001", "dentistry"), (MED, "dentistry"), (MED2, "dentistry"), ("1111.00003", "dentistry"),   # 00003 has no reel
                      ("1111.00002", "doctor"), ("1111.00001", "retired")):
        con.execute("INSERT INTO paper_interests VALUES (?,?)", (pid, slug))
    con.commit()
    con.close()

    base = json.loads((data_dir / "reels" / "1111.00001.json").read_text())
    for pid, pub in ((MED, "2026-06-01"), (MED2, "2026-06-02")):
        reel = {**base, "paper_id": pid, "track": "science", "published": pub,
                "links": {"arxiv": "x", "pdf": "x", "alphaxiv": "x"}}
        (data_dir / "reels" / f"{pid}.json").write_text(json.dumps(reel))
    return TestClient(create_app(data_dir))


# ---- /v1/interests, /v1/interest/{slug} -------------------------------------------------------------------------
def test_interests_list_counts_reels_and_ready(setup):
    r = setup.get("/v1/interests")
    assert r.status_code == 200 and r.headers["cache-control"] == "public, max-age=60"
    by = {i["slug"]: i for i in r.json()}
    assert set(by) == {"dentistry", "doctor"}                       # the disabled one is not listed
    assert by["dentistry"] == {"slug": "dentistry", "aliases": ["dentist", "dentists", "dental"], "title": "Dentistry", "audience": "dentists",
                             "headline": "New dental research", "description": "Dental preprints.",
                             "reels": 3, "ready": True}          # 1111.00003 has no reel file
    assert by["doctor"]["reels"] == 1 and by["doctor"]["ready"] is True


def test_not_ready_below_min_reels(setup, tmp_path):
    cat = interests.INTERESTS_DIR
    (cat / "dentistry.json").write_text(json.dumps(definition(min_reels=4)))
    info = setup.get("/v1/interest/dentistry").json()
    assert info["reels"] == 3 and info["ready"] is False


def test_interest_resolves_aliases_to_the_canonical_slug(setup):
    for name in ("dentistry", "dentist", "Dental", "DENTISTS"):
        r = setup.get(f"/v1/interest/{name}")
        assert r.status_code == 200 and r.json()["slug"] == "dentistry"


def test_unknown_and_disabled_interests_are_404(setup):
    for name in ("nobody", "retired", "old", "a/b", "..", "gallery"):
        r = setup.get(f"/v1/interest/{name}")
        assert (r.status_code, r.json()) == (404, {"error": "not_found"}), name
        assert setup.get(f"/v1/interest/{name}/feed").status_code == 404


# ---- feed --------------------------------------------------------------------------------------------------------------
def test_interest_feed_newest_first_from_any_source_with_valid_reels_only(setup):
    r = setup.get("/v1/interest/dental/feed")
    assert r.status_code == 200 and r.headers["x-scene-level"] == "0"
    items = r.json()["items"]
    assert [i["paper_id"] for i in items] == ["1111.00001", MED2, MED]     # published 2026-12-08, 06-02, 06-01
    assert r.json()["next_cursor"] is None


def test_interest_feed_paging_and_sv_downgrade(setup):
    first = setup.get("/v1/interest/dentistry/feed?limit=2&cursor=0").json()
    assert len(first["items"]) == 2 and first["next_cursor"] == 2
    rest = setup.get("/v1/interest/dentistry/feed?limit=2&cursor=2").json()
    assert len(rest["items"]) == 1 and rest["next_cursor"] is None
    assert len(setup.get("/v1/interest/dentistry/feed?limit=0").json()["items"]) == 1       # limit clamps to 1
    r = setup.get("/v1/interest/dentistry/feed?sv=1")
    assert r.headers["x-scene-level"] == "1"
    assert setup.get("/v1/interest/dentistry/feed?limit=x").status_code == 400


def test_feed_with_chaos_follows_the_same_sv_rule(setup, data_dir):
    from backend.api import chaos
    chaos.set_chaos(True, data_dir / "chaos.json")
    old = setup.get("/v1/interest/dentistry/feed").json()["items"][0]
    assert "quote" not in types(old) and "quote" in types(setup.get("/v1/interest/dentistry/feed?sv=1").json()["items"][0])


# ---- source / paper_url / notice ---------------------------------------------------------------------------------------
def test_every_reel_has_source_and_paper_url(setup):
    arx = setup.get("/v1/reel/1111.00001").json()
    assert arx["source"] == "arxiv" and arx["paper_url"] == "https://arxiv.org/abs/1111.00001" and arx["notice"] == "AI summary and voice. Preprint, not peer reviewed."
    med = setup.get(f"/v1/reel/{MED}").json()
    assert med["source"] == "medrxiv" and med["paper_url"] == URL
    assert med["notice"] == "AI summary and voice. Preprint, not peer reviewed. Not medical advice."


def test_openalex_reels_say_only_not_medical_advice(setup, data_dir):
    con = sqlite3.connect(data_dir / "papertok.db")
    con.execute("UPDATE papers SET source='openalex', paper_url='https://doi.org/10.1/x' WHERE id=?", (MED2,))
    con.commit()
    con.close()
    r = setup.get(f"/v1/reel/{MED2}").json()
    assert (r["source"], r["paper_url"], r["notice"]) == ("openalex", "https://doi.org/10.1/x",
                                                       "AI summary and voice. Not medical advice.")
    assert setup.get(f"/v1/reel/{MED}").json()["notice"].startswith("AI summary and voice. Preprint, not peer reviewed")


def test_openalex_outside_a_health_interest_says_only_that_it_is_ai_made(setup, data_dir):
    con = sqlite3.connect(data_dir / "papertok.db")
    con.execute("UPDATE papers SET source='openalex', paper_url='https://doi.org/10.1/y' WHERE id=?", ("1111.00002",))
    con.commit()
    con.close()
    r = setup.get("/v1/reel/1111.00002").json()
    assert r["source"] == "openalex" and r["notice"] == "AI summary and voice."


def test_feed_items_carry_the_fields_too(setup):
    for item in setup.get("/v1/feed/hot").json()["items"]:
        assert item["source"] == "arxiv" and item["paper_url"].startswith("https://arxiv.org/abs/")
    for item in setup.get("/v1/interest/dentistry/feed").json()["items"]:
        assert item["source"] in ("arxiv", "medrxiv") and item["paper_url"]
        assert item["notice"].startswith("AI summary and voice. Preprint, not peer reviewed")
        assert item["notice"].endswith("Not medical advice.") == (item["source"] == "medrxiv")


def test_old_db_without_the_new_columns_still_serves(data_dir):
    """Before the ingest migration: no source/paper_url columns and no paper_interests table."""
    c = TestClient(create_app(data_dir))
    r = c.get("/v1/reel/1111.00001").json()
    assert r["source"] == "arxiv" and r["paper_url"] == "https://arxiv.org/abs/1111.00001"
    assert c.get("/v1/feed/hot").status_code == 200
    assert c.get("/v1/interest/dentistry/feed").json() == {"items": [], "next_cursor": None}
    assert c.get("/v1/interests").json()[0]["reels"] == 0


# ---- CLI --------------------------------------------------------------------------------------------------------------
def test_cli_list_and_show(setup, data_dir, capsys):
    assert cli.main(["list"], data_dir) == 0
    out = capsys.readouterr().out
    assert "dentistry" in out and "doctor" in out and "retired" not in out
    assert cli.main(["show", "dentist"], data_dir) == 0
    out = capsys.readouterr().out
    assert "papers:  4 tagged 2 arxiv, 2 medrxiv" in out
    assert "reels:   3 (needs 2)  ready: yes" in out and "https://paperreels.zadcode.com/dentistry" in out
    assert cli.main(["show", "retired"], data_dir) == 1 and cli.main(["show"], data_dir) == 2


def test_interest_feed_and_ready_count_need_fully_voiced_reels(setup, data_dir):
    from backend.api.tests.test_api import make_audio
    for pid in ("1111.00001", MED, MED2):
        make_audio(data_dir, pid=pid)
    info = lambda: setup.get("/v1/interest/dentistry").json()
    assert info()["reels"] == 3 and info()["ready"] is True
    (data_dir / "audio" / MED / "2.mp3").unlink()               # one clip missing: MED is held back
    ids = [i["paper_id"] for i in setup.get("/v1/interest/dentistry/feed").json()["items"]]
    assert MED not in ids and set(ids) == {"1111.00001", MED2}
    assert info()["reels"] == 2 and info()["ready"] is True     # min_reels is 2
    (data_dir / "audio" / MED2 / "4.mp3").unlink()
    assert info()["reels"] == 1 and info()["ready"] is False     # the count follows the same rule as the feed
