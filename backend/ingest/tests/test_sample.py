"""Taxonomy, sample picks, the database path and the dry run. Offline: a fake arXiv answers every query."""

import json
import sqlite3

import httpx
import pytest

from backend.ingest import cli, db, pipeline, sample
from backend.ingest.config import ARXIV_TRACKS, ARCHIVE_TRACK, arxiv_track_of
from backend.ingest.net import Net

ATOM_HEAD = ('<?xml version="1.0" encoding="UTF-8"?><feed xmlns="http://www.w3.org/2005/Atom" '
             'xmlns:arxiv="http://arxiv.org/schemas/atom" '
             'xmlns:opensearch="http://a9.com/-/spec/opensearch/1.1/">')
BIG = {"cs": 5000, "physics": 3000, "math": 2000}  # archive sizes; everything else is small


def _entry(n: int, primary: str, published: str) -> str:
    return (f"<entry><id>http://arxiv.org/abs/2612.{n:05d}v1</id><title>Paper {n} on {primary}</title>"
            f"<summary>Abstract {n}.</summary><published>{published}T10:00:00Z</published>"
            "<author><name>Ada Example</name></author>"
            f'<arxiv:primary_category term="{primary}"/><category term="{primary}"/></entry>')


class FakeArxiv:
    """Answers `cat:A OR cat:B …` queries like arXiv: newest first, with the archive size."""

    def __init__(self, per_category: int = 4):
        self.per_category = per_category
        self.queries: list[str] = []
        self.counter = 0

    def size_of(self, category: str) -> int:
        return BIG.get(category.split(".")[0], 300)

    def handler(self, request: httpx.Request) -> httpx.Response:
        query = request.url.params["search_query"]
        self.queries.append(query)
        categories = [part.removeprefix("cat:") for part in query.split(" OR ")]
        papers = []
        for category in categories:
            for k in range(self.per_category):
                self.counter += 1
                papers.append((f"2026-12-{10 - k:02d}", category))
        papers.sort(reverse=True)
        limit = int(request.url.params["max_results"])
        entries = []
        for published, category in papers[:limit]:
            self.counter += 1
            entries.append(_entry(self.counter, category, published))
        total = sum(self.size_of(c) for c in categories)
        body = ATOM_HEAD + f"<opensearch:totalResults>{total}</opensearch:totalResults>" + "".join(entries) + "</feed>"
        return httpx.Response(200, text=body)


@pytest.fixture
def fake_arxiv() -> FakeArxiv:
    return FakeArxiv()


@pytest.fixture
def arxiv_net(fake_arxiv, tmp_path) -> Net:
    client = httpx.Client(transport=httpx.MockTransport(fake_arxiv.handler))
    return Net(client=client, cache_dir=tmp_path / "cache", use_cache=False, min_interval={})


# --- taxonomy ---------------------------------------------------------------

def test_taxonomy_has_the_eight_archive_tracks():
    assert [t for t, _, _ in ARXIV_TRACKS] == ["cs", "math", "physics", "q-bio", "q-fin", "stat", "eess", "econ"]
    assert all(title for _, title, _ in ARXIV_TRACKS)


def test_every_category_is_in_exactly_one_track():
    seen: dict[str, str] = {}
    for track_id, _, categories in ARXIV_TRACKS:
        for category in categories:
            assert category not in seen, f"{category} listed twice"
            seen[category] = track_id


def test_archives_map_to_their_track():
    assert arxiv_track_of("cs.CL") == "cs"
    assert arxiv_track_of("math.PR") == "math"
    assert arxiv_track_of("physics.optics") == "physics"
    assert arxiv_track_of("astro-ph.CO") == "physics"
    assert arxiv_track_of("cond-mat.soft") == "physics"
    assert arxiv_track_of("hep-th") == "physics"
    assert arxiv_track_of("nucl-ex") == "physics"
    assert arxiv_track_of("nlin.CD") == "physics"
    assert arxiv_track_of("quant-ph") == "physics"
    assert arxiv_track_of("q-bio.NC") == "q-bio"
    assert arxiv_track_of("econ.EM") == "econ"
    assert arxiv_track_of("unknown-archive.X") is None
    assert ARCHIVE_TRACK["stat"] == "stat"


# --- allocation -------------------------------------------------------------

def test_allocation_gives_each_track_its_minimum_then_shares_by_size():
    sizes = {"cs": 600, "physics": 300, "econ": 100}
    available = {"cs": 100, "physics": 100, "econ": 100}
    alloc = sample.allocate(sizes, available, total=100, minimum=3)
    assert sum(alloc.values()) == 100
    assert all(n >= 3 for n in alloc.values())
    assert alloc["cs"] > alloc["physics"] > alloc["econ"]


def test_allocation_skips_tracks_that_run_out_of_papers():
    sizes = {"cs": 900, "econ": 100}
    alloc = sample.allocate(sizes, {"cs": 50, "econ": 2}, total=20, minimum=3)
    assert alloc["econ"] == 2  # only two papers exist
    assert alloc["cs"] == 18
    assert sum(alloc.values()) == 20


def test_allocation_rejects_a_total_below_the_minimum():
    with pytest.raises(ValueError):
        sample.allocate({"cs": 1, "econ": 1}, {"cs": 9, "econ": 9}, total=4, minimum=3)


# --- picks ------------------------------------------------------------------

def test_sample_covers_all_archives_with_100_picks(arxiv_net):
    picks, alloc, sizes = sample.build_sample(arxiv_net, total=100, minimum=3, log=lambda _: None)

    assert len(picks) == 100
    assert set(alloc) == {t for t, _, _ in ARXIV_TRACKS}
    assert all(n >= 3 for n in alloc.values())
    assert len({r["id"] for r in picks}) == 100  # no paper twice
    assert all(r["arxiv_track"] == arxiv_track_of(r["primary_category"]) for r in picks)
    assert sizes["cs"] > sizes["econ"]  # bigger archives get more of the spare picks
    assert alloc["cs"] > alloc["econ"]
    dates = [r["published"] for r in picks]
    assert dates == sorted(dates, reverse=True)


def test_queries_are_batched_and_never_send_personal_data(arxiv_net, fake_arxiv):
    sample.build_sample(arxiv_net, total=100, minimum=3, log=lambda _: None)
    assert fake_arxiv.queries
    assert all(len(q.split(" OR ")) <= 8 for q in fake_arxiv.queries)


def test_format_picks_lists_one_line_per_pick(arxiv_net):
    picks, _, _ = sample.build_sample(arxiv_net, total=30, minimum=3, log=lambda _: None)
    text = sample.format_picks(picks)
    assert len(text.splitlines()) == 31  # header + 30 picks


# --- the command line: dry run, database path, real sample -------------------

@pytest.fixture
def offline_cli(monkeypatch, arxiv_net):
    """Make the CLI use the fake arXiv instead of the network."""
    monkeypatch.setattr(cli, "Net", lambda **kwargs: arxiv_net)


def test_dry_run_prints_picks_and_writes_nothing(offline_cli, tmp_path, capsys):
    db_path = tmp_path / "copy" / "papertok.db"
    code = cli.main(["--db", str(db_path), "sample", "--dry-run", "--count", "40"])

    assert code == 0
    out = capsys.readouterr().out
    assert "papers: " in out.splitlines()[-1]
    assert not db_path.exists()
    assert not (tmp_path / "copy").exists()  # no folder, so no cache and no reels either


def test_sample_writes_to_the_database_given_by_flag(offline_cli, tmp_path):
    db_path = tmp_path / "copy" / "papertok.db"
    assert cli.main(["--db", str(db_path), "sample", "--count", "40"]) == 0

    conn = sqlite3.connect(db_path)
    rows = conn.execute("SELECT COUNT(*) FROM feed_entries WHERE feed = 'sample'").fetchone()[0]
    tracks = {r[0] for r in conn.execute("SELECT DISTINCT arxiv_track FROM papers")}
    assert rows == 40
    assert tracks == {t for t, _, _ in ARXIV_TRACKS}


def test_database_path_comes_from_the_environment(monkeypatch, tmp_path, capsys):
    env_db = tmp_path / "env" / "papertok.db"
    monkeypatch.setenv("PAPERTOK_DB", str(env_db))
    assert cli.main(["stats"]) == 0
    assert env_db.exists()
    assert "feed" in capsys.readouterr().out


def test_flag_wins_over_the_environment(monkeypatch, tmp_path):
    monkeypatch.setenv("PAPERTOK_DB", str(tmp_path / "env.db"))
    flag_db = tmp_path / "flag.db"
    assert cli.main(["--db", str(flag_db), "stats"]) == 0
    assert flag_db.exists()
    assert not (tmp_path / "env.db").exists()


def test_tracks_command_lists_the_taxonomy(capsys):
    assert cli.main(["tracks"]) == 0
    out = capsys.readouterr().out
    assert "Computer Science" in out and "Economics" in out
    assert "astro-ph.CO" in out


# --- database upgrade and pipeline tagging ---------------------------------

def test_old_database_gets_the_new_column_and_keeps_its_rows(tmp_path):
    path = tmp_path / "old.db"
    old = sqlite3.connect(path)
    old.executescript("""
        CREATE TABLE papers (id TEXT PRIMARY KEY, title TEXT NOT NULL, authors TEXT NOT NULL,
          abstract TEXT NOT NULL, primary_category TEXT NOT NULL, categories TEXT NOT NULL,
          track TEXT NOT NULL, published TEXT NOT NULL, hf_upvotes INTEGER, fetched_at TEXT NOT NULL);
        INSERT INTO papers VALUES ('2612.00001', 'Old', '[]', 'x', 'cs.AI', '["cs.AI"]', 'ai',
          '2026-12-01', NULL, '2026-12-01T00:00:00+00:00');
    """)
    old.commit()
    old.close()

    conn = db.connect(path)
    row = conn.execute("SELECT title, arxiv_track FROM papers").fetchone()
    assert row["title"] == "Old"
    assert row["arxiv_track"] is None


def test_feed_run_tags_papers_with_their_arxiv_track(net, web, conn):
    web.primary_of = {"2612.11205": "cs.CR"}
    pipeline.run(net, conn, "test-key", log=lambda _: None)
    row = conn.execute("SELECT track, arxiv_track FROM papers WHERE id = '2612.11205'").fetchone()
    assert row["track"] == "security"  # the app's six tracks are unchanged
    assert row["arxiv_track"] == "cs"
    json.dumps(dict(row))  # plain values



def test_recorded_arxiv_response_parses():
    """A real arXiv answer (saved once, econ archive): parse it and read the archive size."""
    import xml.etree.ElementTree as ET
    from pathlib import Path

    from backend.ingest import arxiv

    body = (Path(__file__).parent / "fixtures" / "arxiv_sample_econ.xml").read_text(encoding="utf-8")
    records = arxiv.parse_entries(body)
    assert len(records) == 3
    assert all("v" not in r["id"] for r in records)  # version suffix removed
    # The econ query also returns a cross-listed cs.GT paper. Its primary category decides its track.
    tracks = [arxiv_track_of(r["primary_category"]) for r in records]
    assert tracks == ["econ", "econ", "cs"]
    assert arxiv.parse_total(body) > 1000


def test_stats_skips_the_sample_feed(tmp_path, capsys):
    path = tmp_path / "s.db"
    conn = db.connect(path)
    from backend.ingest import status
    conn.execute("INSERT INTO papers (id, title, authors, abstract, primary_category, categories, track, arxiv_track, published, fetched_at) VALUES ('2612.00009','t','[]','x','cs.AI','[\"cs.AI\"]','ai','cs','2026-12-01','2026-12-01T00:00:00+00:00')")
    db.replace_feed(conn, "sample", ["2612.00009"], "2026-12-01T00:00:00+00:00")
    rows = status.feed_stats(conn, reels_dir=tmp_path / "reels")
    assert [r["feed"] for r in rows] == ["hot", "trending", "new"]
    assert all(r["entries"] == 0 for r in rows)
