"""Papers from new sources: medRxiv, the arXiv query, the schema migration, feeds and tagging.

No test touches the network: responses come from fixtures through httpx.MockTransport.
"""

import json
import sqlite3
import sys
import types
from pathlib import Path

import httpx

from backend.ingest import db, interest_sources, medrxiv, reelfeed
from backend.ingest.net import Net
from backend.ingest import tagging

def read_fixture(name):
    return (Path(__file__).parent / "fixtures" / name).read_text(encoding="utf-8")

FIXTURE = Path(__file__).parent / "fixtures" / "medrxiv_dentistry_page.json"


def offline_net(handler, cache_dir):
    client = httpx.Client(transport=httpx.MockTransport(handler))
    return Net(client=client, cache_dir=cache_dir, use_cache=False, min_interval={})


def fixture_items():
    return json.loads(FIXTURE.read_text(encoding="utf-8"))["collection"]


# --- parsing -------------------------------------------------------------------------------------

def test_medrxiv_record_fields():
    latest = [i for i in medrxiv.latest_versions(fixture_items()) if i["doi"] == fixture_items()[0]["doi"]][0]
    r = medrxiv.to_record(latest)
    assert r["id"].startswith("medrxiv-") and "/" not in r["id"]
    assert r["id"] == "medrxiv-" + latest["doi"].split("/", 1)[1]
    assert r["source"] == "medrxiv"
    assert r["track"] == "science" and r["arxiv_track"] is None
    assert r["primary_category"] == "medrxiv:dentistry and oral medicine"
    assert r["categories"] == [r["primary_category"]]
    assert r["paper_url"] == f"https://www.medrxiv.org/content/{latest['doi']}v{latest['version']}"
    assert r["published"] == latest["date"]
    assert r["authors"][0] == "H. Fujita"  # "Fujita, H.; ..." -> "H. Fujita"


def test_abstract_headings_are_separated():
    item = dict(fixture_items()[0], abstract="ObjectiveTo identify DKK1.BackgroundHead and neck cancer.")
    text = medrxiv.to_record(item)["abstract"]
    assert text.startswith("Objective: To identify DKK1.")
    assert "Background: Head" in text


def test_only_the_latest_version_of_each_doi_is_kept():
    items = fixture_items()
    kept = medrxiv.latest_versions(items)
    assert len(kept) == 3
    doi = items[0]["doi"]
    assert [i["version"] for i in kept if i["doi"] == doi] == ["2"]


def test_license_codes_are_readable():
    assert medrxiv.to_record(dict(fixture_items()[0], license=""))["license"] is None
    assert medrxiv.to_record(dict(fixture_items()[0], license="cc_by_nc_nd"))["license"] == "CC BY-NC-ND 4.0"


# --- fetching ------------------------------------------------------------------------------------

def test_fetch_window_pages_by_30_and_stops_at_total(tmp_path):
    requests = []

    def handler(request):
        requests.append(request)
        cursor = int(request.url.path.rsplit("/", 1)[1])
        n = max(0, min(30, 65 - cursor))  # 65 preprints in the window
        page = {"messages": [{"total": "65", "cursor": cursor}],
                "collection": [dict(fixture_items()[0], doi=f"10.1/x{cursor + k}", version="1") for k in range(n)]}
        return httpx.Response(200, json=page)

    items = medrxiv.fetch_window(offline_net(handler, tmp_path), "dentistry and oral medicine",
                                 "2026-01-01", "2026-12-12")
    assert len(items) == 65
    paths = [r.url.path for r in requests]
    assert paths == ["/details/medrxiv/2026-01-01/2026-12-12/0",
                     "/details/medrxiv/2026-01-01/2026-12-12/30",
                     "/details/medrxiv/2026-01-01/2026-12-12/60"]
    assert requests[0].url.params["category"] == "dentistry_and_oral_medicine"


def test_arxiv_query_source_uses_the_raw_query(tmp_path):
    seen = {}

    def handler(request):
        seen.update(request.url.params)
        return httpx.Response(200, text=read_fixture("arxiv_sample_econ.xml"))

    conn = db.connect(tmp_path / "papertok.db")
    n = interest_sources.store_arxiv_query(
        offline_net(handler, tmp_path), conn, "abs:dental OR ti:teeth", "2026-12-12T00:00:00+00:00")
    assert n > 0
    assert seen["search_query"] == "abs:dental OR ti:teeth"
    assert seen["max_results"] == "50"
    row = conn.execute("SELECT source, paper_url, track FROM papers LIMIT 1").fetchone()
    assert row["source"] == "arxiv" and row["paper_url"].startswith("https://arxiv.org/abs/")


# --- storage and feeds ---------------------------------------------------------------------------

def test_medrxiv_papers_are_stored_but_never_enter_a_feed(tmp_path):
    def handler(request):
        return httpx.Response(200, json=json.loads(FIXTURE.read_text(encoding="utf-8")))

    conn = db.connect(tmp_path / "papertok.db")
    n = interest_sources.store_medrxiv(offline_net(handler, tmp_path), conn, "dentistry and oral medicine",
                                       "2026-01-01", "2026-12-12", "2026-12-12T00:00:00+00:00")
    assert n == 3
    assert conn.execute("SELECT COUNT(*) FROM papers WHERE source = 'medrxiv'").fetchone()[0] == 3
    assert conn.execute("SELECT COUNT(*) FROM feed_entries").fetchone()[0] == 0


def test_reel_feed_skips_medrxiv_papers(tmp_path):
    conn = db.connect(tmp_path / "papertok.db")
    reels = tmp_path / "reels"
    reels.mkdir()
    r = medrxiv.to_record(medrxiv.latest_versions(fixture_items())[0])
    db.upsert_papers(conn, [r], {}, "2026-12-12T00:00:00+00:00")
    (reels / f"{r['id']}.json").write_text("{}")  # a file exists; it is still not eligible
    assert reelfeed.add_reels_to_new(conn, reels, "t") == 0
    assert conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'new'").fetchone()[0] == 0


# --- schema migration ----------------------------------------------------------------------------

def test_old_database_gets_the_new_columns_and_keeps_its_rows(tmp_path):
    path = tmp_path / "papertok.db"
    old = sqlite3.connect(path)
    old.executescript("""
        CREATE TABLE papers (id TEXT PRIMARY KEY, title TEXT NOT NULL, authors TEXT NOT NULL,
          abstract TEXT NOT NULL, primary_category TEXT NOT NULL, categories TEXT NOT NULL,
          track TEXT NOT NULL, arxiv_track TEXT, published TEXT NOT NULL, hf_upvotes INTEGER,
          fetched_at TEXT NOT NULL);
        INSERT INTO papers VALUES ('2612.00001','T','[]','A','cs.AI','["cs.AI"]','ai','cs','2026-12-08',NULL,'t');
    """)
    old.commit()
    old.close()

    conn = db.connect(path)
    cols = {r["name"] for r in conn.execute("PRAGMA table_info(papers)")}
    assert {"source", "paper_url", "license"} <= cols
    row = conn.execute("SELECT source, paper_url FROM papers WHERE id = '2612.00001'").fetchone()
    assert row["source"] == "arxiv"
    assert row["paper_url"] == "https://arxiv.org/abs/2612.00001"
    assert conn.execute("SELECT COUNT(*) FROM paper_interests").fetchone()[0] == 0

    db.connect(path)  # a second migration changes nothing
    assert conn.execute("SELECT COUNT(*) FROM papers").fetchone()[0] == 1


# --- tagging -------------------------------------------------------------------------------------

def fake_interests(monkeypatch):
    """Stands in for backend/interests.py (agent 3): dental words on word boundaries only."""
    import re
    words = re.compile(r"\b(dental|dentistry|tooth|teeth)\b", re.I)

    def match(title, abstract, categories):
        text = f"{title} {abstract}"
        if words.search(text) or any("dentistry" in c for c in categories):
            return {"dentistry"}
        return set()

    module = types.ModuleType("backend.interests")
    module.match = match
    module.enabled = lambda: [{"slug": "dentistry",
                               "match": {"keywords": ["dental", "dentistry", "tooth", "teeth"]}}]
    monkeypatch.setitem(sys.modules, "backend.interests", module)


def test_retag_is_idempotent_and_uses_word_boundaries(tmp_path, monkeypatch):
    fake_interests(monkeypatch)
    conn = db.connect(tmp_path / "papertok.db")
    base = {"authors": ["A"], "primary_category": "cs.AI", "categories": ["cs.AI"], "track": "ai",
            "arxiv_track": "cs", "published": "2026-12-08"}
    db.upsert_papers(conn, [
        dict(base, id="2612.00010", title="Dental caries detection", abstract="Teeth on X-rays."),
        dict(base, id="2612.00011", title="Accidental discovery", abstract="Incidental finding, toothless parser."),
    ], {}, "t")
    first = tagging.retag(conn)
    second = tagging.retag(conn)
    assert first == second == {"dentistry": 1}
    tagged = [r["paper_id"] for r in conn.execute("SELECT paper_id FROM paper_interests")]
    assert tagged == ["2612.00010"]


def test_arxiv_paper_with_one_stray_dental_word_is_not_tagged(tmp_path, monkeypatch):
    """The VoltEDA case: an EDA paper whose abstract mentions dental-pain data once."""
    fake_interests(monkeypatch)
    conn = db.connect(tmp_path / "papertok.db")
    base = {"authors": ["A"], "primary_category": "eess.SP", "categories": ["eess.SP"], "track": "science",
            "arxiv_track": "eess", "published": "2026-12-08"}
    db.upsert_papers(conn, [
        dict(base, id="2612.15453", title="VoltEDA: Nonlinear Electrodermal Activity Decomposition",
             abstract="We compared VoltEDA on heat-pain data and clinical dental-pain data."),
    ], {}, "t")
    assert tagging.retag(conn) == {}


def test_arxiv_paper_with_a_keyword_in_the_title_is_tagged(tmp_path, monkeypatch):
    fake_interests(monkeypatch)
    conn = db.connect(tmp_path / "papertok.db")
    base = {"authors": ["A"], "primary_category": "cs.CV", "categories": ["cs.CV"], "track": "ai",
            "arxiv_track": "cs", "published": "2026-12-08"}
    db.upsert_papers(conn, [
        dict(base, id="2612.00020", title="Dental image analysis from bitewing scans", abstract="A CNN for scans."),
    ], {}, "t")
    assert tagging.retag(conn) == {"dentistry": 1}


def test_arxiv_paper_needs_two_different_keywords_in_the_abstract(tmp_path, monkeypatch):
    fake_interests(monkeypatch)
    conn = db.connect(tmp_path / "papertok.db")
    base = {"authors": ["A"], "primary_category": "cs.CV", "categories": ["cs.CV"], "track": "ai",
            "arxiv_track": "cs", "published": "2026-12-08"}
    db.upsert_papers(conn, [
        # two different keywords: tagged
        dict(base, id="2612.00021", title="Image models", abstract="We test on dental scans of teeth."),
        # the same keyword twice is one keyword: not tagged
        dict(base, id="2612.00022", title="Image models", abstract="A dental model. More dental data."),
    ], {}, "t")
    assert tagging.retag(conn) == {"dentistry": 1}
    tagged = [r["paper_id"] for r in conn.execute("SELECT paper_id FROM paper_interests")]
    assert tagged == ["2612.00021"]


def test_medrxiv_and_openalex_papers_keep_the_loader_match(tmp_path, monkeypatch):
    """Interest-source papers are matched as before: one keyword in the abstract is enough."""
    fake_interests(monkeypatch)
    conn = db.connect(tmp_path / "papertok.db")
    base = {"authors": ["A"], "primary_category": "medrxiv:dentistry and oral medicine",
            "categories": ["medrxiv:dentistry and oral medicine"], "track": "science", "arxiv_track": None,
            "published": "2026-12-08"}
    db.upsert_papers(conn, [
        dict(base, id="medrxiv-1", source="medrxiv", title="Implant outcomes",
             abstract="Failure of one tooth implant."),
        dict(base, id="openalex-W1", source="openalex", title="Study", abstract="A teeth study.",
             primary_category="openalex:Dentistry/Oral"),
    ], {}, "t")
    assert tagging.retag(conn) == {"dentistry": 2}


# --- the whole interest run ----------------------------------------------------------------------

def test_run_all_stores_both_sources_from_catalog_files(tmp_path, monkeypatch):
    fake_interests(monkeypatch)
    catalog = tmp_path / "interests"
    catalog.mkdir()
    (catalog / "dentistry.json").write_text(json.dumps({
        "slug": "dentistry", "sources": {
            "medrxiv": ["dentistry and oral medicine"],
            "arxiv_query": "abs:dental OR ti:teeth"}}))
    (catalog / "retired.json").write_text(json.dumps({
        "slug": "retired", "disabled": True, "sources": {"medrxiv": ["x"]}}))

    def handler(request):
        if request.url.host == "api.biorxiv.org":
            return httpx.Response(200, json=json.loads(FIXTURE.read_text(encoding="utf-8")))
        return httpx.Response(200, text=read_fixture("arxiv_sample_econ.xml"))

    conn = db.connect(tmp_path / "papertok.db")
    logs = []
    stored = interest_sources.run_all(offline_net(handler, tmp_path), conn, "t",
                                      log=logs.append, directory=catalog, days=7)
    assert stored["medrxiv"] == 3
    assert stored["arxiv_query"] > 0
    assert not any("retired" in line for line in logs)  # disabled interests are not fetched
    assert conn.execute("SELECT COUNT(*) FROM feed_entries").fetchone()[0] == 0
