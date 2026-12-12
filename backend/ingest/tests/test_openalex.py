"""OpenAlex source: abstract rebuild, quality gate, daily cap, paging, record fields. Offline (MockTransport)."""

import json
from pathlib import Path

import httpx

from backend.ingest import db, interest_sources, openalex
from backend.ingest.net import Net

FIXTURE = Path(__file__).parent / "fixtures" / "openalex_work.json"
LONG = " ".join(["word"] * 150)  # 600+ characters once rebuilt


def base_work(**over):
    """A work that passes the gate, unless over-ridden."""
    words = LONG.split()
    index = {}
    for pos, w in enumerate(words):
        index.setdefault(w, []).append(pos)
    work = {"id": "https://openalex.org/W1000000001", "title": "A study of enamel",
            "language": "en", "type": "article", "publication_date": "2026-12-10",
            "doi": "https://doi.org/10.1/abc", "abstract_inverted_index": index,
            "primary_topic": {"display_name": "Oral health"},
            "primary_location": {"source": {"id": "https://openalex.org/S1"}},
            "best_oa_location": {"license": "cc-by", "landing_page_url": "https://example.org/p"},
            "authorships": [{"author": {"display_name": "Ada Example"}}]}
    work.update(over)
    return work


class Venues:
    """Stands in for the sources endpoint: S1 is in DOAJ, S2 has h-index 25, S3 has 3."""
    table = {"S1": (5, True), "S2": (25, False), "S3": (3, False)}

    def __call__(self, net, source_id):
        return self.table[source_id]


def test_abstract_is_rebuilt_in_word_order():
    index = {"is": [1], "This": [0], "dental": [2, 4], "study": [3]}
    assert openalex.abstract_from_index(index) == "This is dental study dental"
    assert openalex.abstract_from_index(None) == ""


def test_gate_drops_non_english_short_errata_and_low_venues(monkeypatch):
    monkeypatch.setattr(openalex, "venue_h_index", Venues())
    assert openalex.gate_reason(base_work(), (5, True)) is None
    assert openalex.gate_reason(base_work(language="pt"), (5, True)) == "not English"
    short = base_work(abstract_inverted_index={"short": [0]})
    assert openalex.gate_reason(short, (5, True)) == "abstract too short"
    assert "erratum" in openalex.gate_reason(base_work(title="Erratum: enamel"), (5, True))
    assert "protocol" in openalex.gate_reason(base_work(title="Study protocol for enamel"), (5, True))
    assert "h-index" in openalex.gate_reason(base_work(), (3, False))
    assert openalex.gate_reason(base_work(), (25, False)) is None  # h-index 20+ is enough
    assert openalex.gate_reason(base_work(), (2, True)) is None    # DOAJ is enough


def test_daily_cap_keeps_best_by_venue_h_index(monkeypatch):
    monkeypatch.setattr(openalex, "OPENALEX_PER_DAY", 2)
    scored = [(base_work(id=f"https://openalex.org/W{i}"), h) for i, h in [(1, 5), (2, 30), (3, 12)]]
    kept = openalex.best_per_day(scored, per_day=2)
    assert [openalex.work_id(w) for w in kept] == ["W2", "W3"]


def test_record_fields():
    r = openalex.to_record(base_work())
    assert r["id"] == "openalex-W1000000001"
    assert r["source"] == "openalex"
    assert r["paper_url"] == "https://doi.org/10.1/abc"          # the DOI URL first
    assert r["primary_category"] == "openalex:Dentistry/Oral health"
    assert r["license"] == "CC BY 4.0"
    assert r["track"] == "science" and r["arxiv_track"] is None
    assert r["authors"] == ["Ada Example"]


def test_record_falls_back_to_landing_page_without_doi():
    r = openalex.to_record(base_work(doi=None))
    assert r["paper_url"] == "https://example.org/p"


def test_fetch_pages_until_count_is_reached(tmp_path):
    seen = []

    def handler(request):
        seen.append(request.url.params["page"])
        results = [base_work(id=f"https://openalex.org/W{int(request.url.params['page']) * 1000 + i}")
                   for i in range(200 if request.url.params["page"] == "1" else 50)]
        return httpx.Response(200, json={"meta": {"count": 250}, "results": results})

    net = Net(client=httpx.Client(transport=httpx.MockTransport(handler)), cache_dir=tmp_path,
              use_cache=False, min_interval={})
    works = openalex.fetch_works(net, 35, "2026-10-13", "2026-12-12")
    assert len(works) == 250 and seen == ["1", "2"]


def test_the_filter_names_field_and_dates(tmp_path):
    seen = {}

    def handler(request):
        seen.update(request.url.params)
        return httpx.Response(200, json={"meta": {"count": 0}, "results": []})

    net = Net(client=httpx.Client(transport=httpx.MockTransport(handler)), cache_dir=tmp_path,
              use_cache=False, min_interval={})
    openalex.fetch_works(net, 35, "2026-10-13", "2026-12-12")
    assert "primary_topic.field.id:35" in seen["filter"]
    assert "from_publication_date:2026-10-13" in seen["filter"]
    assert "to_publication_date:2026-12-12" in seen["filter"]
    assert seen["per_page"] == "200"


def test_store_openalex_applies_gate_and_cap_and_makes_no_feed_rows(tmp_path, monkeypatch):
    monkeypatch.setattr(openalex, "venue_h_index", Venues())
    works = [base_work(), base_work(id="https://openalex.org/W2", language="pt"),
             base_work(id="https://openalex.org/W3", primary_location={"source": {"id": "https://openalex.org/S3"}})]
    monkeypatch.setattr(openalex, "fetch_works", lambda net, field, start, end: works)
    conn = db.connect(tmp_path / "papertok.db")
    n = interest_sources.store_openalex(None, conn, 35, "2026-10-13", "2026-12-12", "t", log=lambda m: None)
    assert n == 1
    assert conn.execute("SELECT id FROM papers").fetchone()[0] == "openalex-W1000000001"
    assert conn.execute("SELECT COUNT(*) FROM feed_entries").fetchone()[0] == 0


def test_fixture_work_round_trips():
    work = json.loads(FIXTURE.read_text(encoding="utf-8"))
    r = openalex.to_record(work)
    assert r["id"] == "openalex-W7135200035"
    assert len(r["abstract"]) > 0
