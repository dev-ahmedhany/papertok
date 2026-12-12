"""Tests for backend/reels/auto.py with a fake Anthropic client: no network, no key."""
import json
import os
import sqlite3
from types import SimpleNamespace as NS

import pytest

from backend.reels import auto, validate

ABSTRACT = "We train a model on 1,200 images and reach 93.5% accuracy, 4 points above the baseline."


def good_llm(stat="93.5%", n_hook="A model that reads images well."):
    sc = [
        {"type": "hook", "text": n_hook, "ms": 3500},
        {"type": "point", "icon": "insights", "title": "The setup", "text": "A model trained on 1,200 images.", "ms": 5000},
        {"type": "stat", "value": stat, "label": "accuracy reported", "ms": 4000},
        {"type": "point", "icon": "check_circle", "title": "Versus baseline", "text": "Four points above the baseline.", "ms": 5000},
        {"type": "why", "text": "It reaches 93.5% accuracy, 4 points above the baseline.", "ms": 5500},
        {"type": "outro", "text": "Read the paper", "ms": 3000},
    ]
    return {"accent": "teal", "emoji": "🖼️", "scenes": sc}


def make_data(tmp_path, papers):
    """papers: (id, category, upvotes, hot_rank|None)"""
    con = sqlite3.connect(tmp_path / "papertok.db")
    con.executescript("""
    CREATE TABLE papers (id TEXT PRIMARY KEY, title TEXT, authors TEXT, abstract TEXT, primary_category TEXT,
      categories TEXT, track TEXT, published TEXT, hf_upvotes INTEGER, fetched_at TEXT, arxiv_track TEXT);
    CREATE TABLE feed_entries (feed TEXT, paper_id TEXT, rank INTEGER, fetched_at TEXT);""")
    for pid, cat, up, hot in papers:
        con.execute("INSERT INTO papers VALUES(?,?,?,?,?,?,?,?,?,?,?)",
                    (pid, f"Title {pid}", json.dumps(["A B", "C D", "E F", "G H"]), ABSTRACT, cat, "[]", "science",
                     "2026-12-10", up, "t", None))
        if hot is not None:
            con.execute("INSERT INTO feed_entries VALUES('hot',?,?,'t')", (pid, hot))
    con.commit()
    con.close()
    return str(tmp_path)


class FakeBatches:
    def __init__(self, outcomes):
        self.outcomes, self.created, self.status = outcomes, [], "in_progress"

    def create(self, requests):
        self.created.append(requests)
        return NS(id=f"msgbatch_{len(self.created)}")

    def retrieve(self, bid):
        return NS(id=bid, processing_status=self.status)

    def results(self, bid):
        for req in self.created[-1]:
            yield NS(custom_id=req["custom_id"], result=self.outcomes(req["custom_id"]))


def ok(llm, stop="end_turn", usage=(1000, 0, 5000, 800)):
    msg = NS(stop_reason=stop, stop_details=None, content=[NS(type="text", text=json.dumps(llm))],
             usage=NS(input_tokens=usage[0], cache_creation_input_tokens=usage[1],
                      cache_read_input_tokens=usage[2], output_tokens=usage[3]))
    return NS(type="succeeded", message=msg)


class FakeClient:
    def __init__(self, outcomes, repair=None):
        self.messages = NS(batches=FakeBatches(outcomes), create=self._create)
        self.repair, self.repair_calls = repair, []

    def _create(self, **params):
        self.repair_calls.append(params)
        return self.repair(params)


@pytest.fixture
def data(tmp_path, monkeypatch):
    monkeypatch.setenv("REELS_DATA", str(tmp_path))
    return tmp_path


def test_schema_comes_from_catalog_and_generic_fallback_is_small():
    from backend.reels import catalog
    cat = auto.load_catalog()
    assert set(cat) == {t for t, d in catalog.get_catalog().items() if not d.get("disabled")}
    s = auto.reel_schema(cat)
    kinds = [o["properties"]["type"]["enum"][0] for o in s["properties"]["scenes"]["items"]["anyOf"]]
    assert kinds == sorted(cat)
    json.dumps(s)
    assert "maxLength" not in json.dumps(s)
    assert len(json.dumps(auto.generic_schema())) < len(json.dumps(s))


def test_levels_and_disabled_scenes_are_filtered():
    base = {"old": {"level": 0, "fields": {}}, "bar_chart": {"level": 2, "fields": {}},
            "off": {"level": 0, "disabled": True, "fields": {}}}
    assert set(auto.load_catalog(max_level=0, base=base)) == {"old"}
    assert set(auto.load_catalog(max_level=2, base=base)) == {"old", "bar_chart"}


def test_chart_numbers_and_quotes_are_checked_against_the_abstract():
    cat = {"bar_chart": {"fields": {"bars": {"kind": "list", "item": {"label": {"kind": "text"}, "value": {"kind": "number"}}}}},
           "quote": {"fields": {"text": {"kind": "text"}}}}
    reel = {"scenes": [{"type": "bar_chart", "bars": [{"label": "a", "value": 93.5}, {"label": "b", "value": 77}]},
                       {"type": "quote", "text": "We train a model on 1,200 images"},
                       {"type": "quote", "text": "Everything is solved"}]}
    errs = auto.extra_checks(reel, ABSTRACT, cat)
    assert errs == ["scenes[0].bars: number 77 is not in the abstract",
                    "scenes[2].text: a quote must be copied word for word from the abstract"]


def test_system_prompt_is_deterministic_and_cached():
    cat = auto.load_catalog()
    assert auto.system_prompt(cat) == auto.system_prompt(cat)
    p = {"id": "2612.00001", "title": "T", "track": "ai", "category": "cs.AI", "abstract": ABSTRACT}
    params = auto.build_params(p, cat, auto.reel_schema(cat))
    assert params["system"][0]["cache_control"] == {"type": "ephemeral"}
    assert params["model"] == "claude-sonnet-5-5" and params["max_tokens"] == 16000
    assert params["output_config"]["effort"] == "medium"
    assert params["output_config"]["format"]["type"] == "json_schema"
    assert "thinking" not in params and "temperature" not in params and "top_p" not in params
    assert "EXAMPLE 2612.17320" in params["system"][0]["text"]
    assert params["messages"][0]["content"].count("Abstract:") == 1


def test_pick_quota_and_hotness():
    c = lambda i, a, s: {"id": i, "archive": a, "score": s}
    got = auto.pick([c("1", "cs", 100), c("2", "cs", 90), c("3", "cs", 80), c("4", "math", 1), c("5", "q-bio", 2)], 4)
    ids = [g["id"] for g in got]
    assert ids == ["1", "5", "4", "2"] or ids == ["1", "4", "5", "2"] or set(ids) >= {"1", "4", "5"}
    assert {"math", "q-bio"} <= {g["archive"] for g in got}      # small archives are not starved
    assert ids.index("1") < ids.index("2")                        # hotter first inside an archive


def test_dry_run_makes_no_network_and_prints_body(data, capsys, monkeypatch):
    make_data(data, [("2612.00001", "cs.AI", 5, 0), ("2612.00002", "math.CO", 0, None)])
    monkeypatch.setattr(auto, "make_client", lambda: pytest.fail("dry run must not create a client"))
    assert auto.main(["--dry-run"]) == 0
    out = capsys.readouterr().out
    assert '"custom_id": "2612.00001"' in out and "cache_control" in out and "token estimate" in out


def test_full_cycle_writes_reel_atomically_and_logs_cost(data, capsys):
    make_data(data, [("2612.00001", "cs.AI", 5, 0)])
    client = FakeClient(lambda pid: ok(good_llm()))
    auto.run(client, str(data), collect_phase=False)                # submit
    assert len(client.messages.batches.created[0]) == 1
    auto.run(client, str(data), submit_phase=False)                 # still in progress
    assert not (data / "reels" / "2612.00001.json").exists()
    client.messages.batches.status = "ended"
    auto.run(client, str(data), submit_phase=False)
    path = data / "reels" / "2612.00001.json"
    reel = json.loads(path.read_text())
    assert validate.validate_reel(reel, ABSTRACT) == []
    assert reel["authors"] == ["A B", "C D", "E F"] and reel["more_authors"] == 1
    assert not [f for f in os.listdir(data / "reels") if f.endswith(".tmp")]
    st = auto.open_state(str(data))
    t = auto.day_totals(st)
    # (1000*2 + 5000*0.10 + 800*10) / 1e6 * 0.5 batch discount
    assert t["c"] == pytest.approx((1000 * 2 + 5000 * 0.10 + 800 * 10) / 1e6 * 0.5)
    assert "cost ~$" in capsys.readouterr().out


def test_invalid_reel_gets_exactly_one_repair(data):
    make_data(data, [("2612.00001", "cs.AI", 5, 0), ("2612.00002", "cs.AI", 4, 1)])
    bad = good_llm(stat="99.9%")                                     # number not in abstract
    client = FakeClient(lambda pid: ok(bad),
                        repair=lambda p: ok(good_llm()).message if p["messages"][-1]["content"].count("99.9") or True else None)
    auto.run(client, str(data), collect_phase=False)
    client.messages.batches.status = "ended"
    auto.run(client, str(data), submit_phase=False)
    assert len(client.repair_calls) == 2                             # one per bad paper, never more
    last = client.repair_calls[0]["messages"]
    assert last[1]["role"] == "assistant" and "99.9" in last[-1]["content"]
    assert (data / "reels" / "2612.00001.json").exists()


def test_failed_repair_gives_up_and_is_never_resubmitted(data):
    make_data(data, [("2612.00001", "cs.AI", 5, 0)])
    bad = good_llm(stat="99.9%")
    client = FakeClient(lambda pid: ok(bad), repair=lambda p: ok(bad).message)
    auto.run(client, str(data), collect_phase=False)
    client.messages.batches.status = "ended"
    auto.run(client, str(data), submit_phase=False)
    assert len(client.repair_calls) == 1
    assert not (data / "reels" / "2612.00001.json").exists()
    st = auto.open_state(str(data))
    row = st.execute("SELECT status, detail FROM papers").fetchone()
    assert row["status"] == "invalid" and "99.9" in row["detail"]
    auto.run(client, str(data), collect_phase=False)                 # next hour: not picked again
    assert len(client.messages.batches.created) == 1


def test_refusal_max_tokens_and_failed_results(data):
    ids = ["2612.00001", "2612.00002", "2612.00003", "2612.00004", "2612.00005"]
    make_data(data, [(i, "cs.AI", 5 - n, n) for n, i in enumerate(ids)])
    def outcome(pid):
        if pid.endswith("1"):
            r = ok(good_llm(), stop="refusal")
            r.message.stop_details = NS(category="cyber")
            return r
        if pid.endswith("2"):
            return ok(good_llm(), stop="max_tokens")
        if pid.endswith("3"):
            return NS(type="errored", error=NS(error=NS(type="api_error", message="boom")))
        if pid.endswith("4"):
            return NS(type="expired")
        return NS(type="canceled")
    client = FakeClient(outcome)
    auto.run(client, str(data), collect_phase=False)
    client.messages.batches.status = "ended"
    auto.run(client, str(data), submit_phase=False)
    assert not os.listdir(data / "reels") if (data / "reels").exists() else True
    st = auto.open_state(str(data))
    got = {r["paper_id"]: r["status"] for r in st.execute("SELECT * FROM papers")}
    assert got == {"2612.00001": "refused", "2612.00002": "max_tokens", "2612.00003": "errored",
                   "2612.00004": "expired", "2612.00005": "canceled"}
    assert "cyber" in st.execute("SELECT detail FROM papers WHERE paper_id='2612.00001'").fetchone()[0]
    assert client.repair_calls == []


def test_daily_cap_and_batch_size(data, monkeypatch):
    make_data(data, [(f"2612.{i:05d}", "cs.AI", i, None) for i in range(1, 8)])
    monkeypatch.setenv("REELS_DAILY_MAX", "5")
    monkeypatch.setenv("REELS_BATCH_SIZE", "3")
    client = FakeClient(lambda pid: ok(good_llm()))
    for _ in range(4):
        auto.run(client, str(data), collect_phase=False)
    sizes = [len(b) for b in client.messages.batches.created]
    assert sizes == [3, 2]                                           # 5 in total, then the cap stops it


def test_schema_error_switches_to_generic_schema(data):
    make_data(data, [("2612.00001", "cs.AI", 5, 0)])
    class BadRequestError(Exception):
        pass
    client = FakeClient(lambda pid: ok(good_llm()))
    real = client.messages.batches.create
    calls = []
    def create(requests):
        calls.append(requests)
        if len(calls) == 1:
            raise BadRequestError("schema too large")
        return real(requests)
    client.messages.batches.create = create
    auto.run(client, str(data), collect_phase=False)
    assert len(calls) == 2
    assert calls[1][0]["params"]["output_config"]["format"]["schema"] == auto.generic_schema()
    assert auto.get_meta(auto.open_state(str(data)), "schema_mode") == "generic"


def test_existing_reels_are_not_overwritten_or_resubmitted(data):
    make_data(data, [("2612.00001", "cs.AI", 5, 0)])
    (data / "reels").mkdir()
    (data / "reels" / "2612.00001.json").write_text("{}")
    client = FakeClient(lambda pid: ok(good_llm()))
    auto.run(client, str(data), collect_phase=False)
    assert client.messages.batches.created == []


def test_gold_examples_pass_the_validator():
    for path in sorted((auto.HERE and __import__("glob").glob(os.path.join(auto.HERE, "gold", "*.json")))):
        g = json.load(open(path, encoding="utf-8"))
        paper = {"id": g["paper_id"], "title": g["title"], "authors": json.dumps(["A", "B"]), "abstract": g["abstract"],
                 "category": "x.y", "track": "science", "published": "2026-12-10"}
        reel, errs = auto.check(paper, json.dumps(g["reel"]))
        assert errs == [], (g["paper_id"], errs)


def test_interest_papers_come_first_until_min_reels():
    c = lambda i, a, s, tags=(): {"id": i, "archive": a, "score": s, "interests": set(tags)}
    cands = [c("1", "cs", 100), c("2", "cs", 90), c("3", "q-bio", 1, {"dentistry"}), c("4", "q-bio", 0, {"dentistry"}),
             c("5", "math", 50, {"dentistry"})]
    got = [x["id"] for x in auto.pick(cands, 4, {"dentistry": 2})]
    assert got[:2] == ["5", "3"]                 # the hottest dental papers, before the hotter non-dental ones
    assert got[2:] == ["1", "4"]                 # then the normal per-archive queue


def test_interest_deficit_counts_reels_and_batches_in_flight(data, monkeypatch):
    make_data(data, [("2612.00001", "cs.AI", 5, 0), ("2612.00002", "cs.AI", 4, 1), ("2612.00003", "cs.AI", 3, 2)])
    con = sqlite3.connect(data / "papertok.db")
    con.execute("CREATE TABLE paper_interests (paper_id TEXT, slug TEXT, PRIMARY KEY(paper_id, slug))")
    con.executemany("INSERT INTO paper_interests VALUES(?, 'dentistry')", [("2612.00001",), ("2612.00002",), ("2612.00003",)])
    con.commit()
    con.close()
    (data / "reels").mkdir()
    (data / "reels" / "2612.00001.json").write_text("{}")
    st = auto.open_state(str(data))
    auto.set_paper(st, "2612.00002", "submitted", batch_id="b")
    assert auto.interest_deficits(str(data), st, str(data / "reels"), [{"slug": "dentistry", "min_reels": 3}]) == {"dentistry": 1}
    assert auto.interest_deficits(str(data), st, str(data / "reels"), [{"slug": "dentistry", "min_reels": 2}]) == {}
    cands = auto.candidates(str(data), st, str(data / "reels"))
    assert [c["id"] for c in cands] == ["2612.00003"] and cands[0]["interests"] == {"dentistry"}


def test_health_rule_is_in_the_prompt_and_source_is_in_the_user_turn():
    text = auto.system_prompt(auto.load_catalog())
    assert "preprint, not peer reviewed" in text and "Never give treatment" in text and "sample size" in text
    p = {"id": "medrxiv-2026.06.01.1", "title": "T", "track": "science", "category": "medrxiv:dentistry",
         "abstract": ABSTRACT, "source": "medrxiv"}
    assert "Source: medrxiv preprint" in auto.user_turn(p)
    assert "Source:" not in auto.user_turn({**p, "source": "arxiv"})
