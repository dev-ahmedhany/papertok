"""Every arXiv paper gets its archive track on upsert, and a missing value never erases a stored one."""
from backend.ingest import db


def paper(pid, category, **extra):
    base = {"id": pid, "title": "T", "authors": ["A"], "abstract": "x", "primary_category": category,
            "categories": [category], "track": "science", "published": "2026-12-08"}
    return {**base, **extra}


def test_arxiv_track_is_derived_from_the_primary_category(tmp_path):
    conn = db.connect(tmp_path / "p.db")
    db.upsert_papers(conn, [paper("2612.00001", "cs.CV"), paper("2612.00002", "quant-ph"),
                            paper("2612.00003", "stat.ML"), paper("2612.00004", "hep-th")], {}, "t")
    got = {r["id"]: r["arxiv_track"] for r in conn.execute("SELECT id, arxiv_track FROM papers")}
    assert got == {"2612.00001": "cs", "2612.00002": "physics", "2612.00003": "stat", "2612.00004": "physics"}


def test_a_later_upsert_without_the_track_keeps_the_stored_one(tmp_path):
    conn = db.connect(tmp_path / "p.db")
    db.upsert_papers(conn, [paper("2612.00001", "cs.CV", arxiv_track="cs")], {}, "t")
    db.upsert_papers(conn, [paper("2612.00001", "cs.CV", arxiv_track=None, title="Newer")], {}, "t")
    row = conn.execute("SELECT arxiv_track, title FROM papers WHERE id='2612.00001'").fetchone()
    assert (row["arxiv_track"], row["title"]) == ("cs", "Newer")


def test_non_arxiv_papers_stay_without_an_archive_track(tmp_path):
    conn = db.connect(tmp_path / "p.db")
    db.upsert_papers(conn, [paper("medrxiv-1", "medrxiv:dentistry and oral medicine", source="medrxiv")], {}, "t")
    assert conn.execute("SELECT arxiv_track FROM papers WHERE id='medrxiv-1'").fetchone()[0] is None
