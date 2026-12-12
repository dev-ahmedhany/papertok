import copy
import json
import os

from backend.reels.validate import validate_reel

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))


def good():
    pid = "2612.12474"
    return {
        "schema": 1, "paper_id": pid, "lang": "en", "title": "T",
        "authors": ["A", "B", "C"], "more_authors": 7, "track": "ai", "category": "cs.CL",
        "published": "2026-12-08", "accent": "violet", "emoji": "🧠",
        "scenes": [
            {"type": "hook", "text": "Hook?", "ms": 3500},
            {"type": "point", "icon": "psychology", "title": "The trick", "text": "Text.", "ms": 5000},
            {"type": "stat", "value": "98.5%", "label": "accuracy", "ms": 4000},
            {"type": "compare", "before_label": "Before", "before": "a", "after_label": "Now", "after": "b", "ms": 5000},
            {"type": "steps", "title": "How", "items": ["Try", "Check"], "ms": 5000},
            {"type": "why", "text": "Why.", "ms": 4500},
            {"type": "outro", "text": "Read the paper", "ms": 3000},
        ],
        "links": {"arxiv": f"https://arxiv.org/abs/{pid}", "pdf": f"https://arxiv.org/pdf/{pid}",
                  "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}"},
    }


def has(errs, text):
    return any(text in e for e in errs)


def test_good():
    assert validate_reel(good()) == []


def test_sample_feed_fixtures_pass():
    with open(os.path.join(ROOT, "fixtures", "sample-feed.json"), encoding="utf-8") as f:
        items = json.load(f)["items"]
    assert items
    for it in items:
        # fixture ids are fake (0000.00001) but still match the id pattern
        assert validate_reel(it) == [], it["paper_id"]


def test_scene_count():
    r = good(); r["scenes"] = r["scenes"][:4]
    assert has(validate_reel(r), "need 5-7")


def test_first_last():
    r = good(); r["scenes"][0], r["scenes"][1] = r["scenes"][1], r["scenes"][0]
    errs = validate_reel(r)
    assert has(errs, "first scene must be 'hook'")


def test_total_duration():
    r = good()
    for s in r["scenes"]:
        s["ms"] = 6000
    assert has(validate_reel(r), "total")


def test_scene_ms_range():
    r = good(); r["scenes"][1]["ms"] = 9000
    assert has(validate_reel(r), "2500..7000")


def test_lengths():
    r = good(); r["scenes"][0]["text"] = "x" * 91
    assert has(validate_reel(r), "max 90")
    r = good(); r["scenes"][2]["value"] = "12345678901"
    assert has(validate_reel(r), "max 10")
    r = good(); r["scenes"][4]["items"] = ["a" * 25, "b"]
    assert has(validate_reel(r), "max 24")


def test_steps_item_count():
    r = good(); r["scenes"][4]["items"] = ["only"]
    assert has(validate_reel(r), "2-4")


def test_bad_icon_accent_emoji_track():
    r = good(); r["scenes"][1]["icon"] = "banana"
    assert has(validate_reel(r), "icon")
    r = good(); r["accent"] = "pink"
    assert has(validate_reel(r), "accent")
    r = good(); r["emoji"] = "ab"
    assert has(validate_reel(r), "emoji")
    r = good(); r["emoji"] = "🧠🚀"
    assert has(validate_reel(r), "emoji")
    r = good(); r["track"] = "cooking"
    assert has(validate_reel(r), "track")


def test_unknown_type_and_extra_field():
    r = good(); r["scenes"][5] = {"type": "banana", "ms": 4000}
    assert has(validate_reel(r), "unknown type")
    r = good(); r["scenes"][0]["extra"] = 1
    assert has(validate_reel(r), "unexpected field")


def test_markup_and_this_paper():
    r = good(); r["scenes"][0]["text"] = "**Bold** hook"
    assert has(validate_reel(r), "markdown")
    r = good(); r["scenes"][5]["text"] = "This paper shows it."
    assert has(validate_reel(r), "this paper")


def test_stat_number_must_be_in_abstract():
    assert validate_reel(good(), "We reach 98.5% accuracy.") == []
    assert has(validate_reel(good(), "We reach 90% accuracy."), "not in the abstract")


def test_links_and_authors():
    r = good(); r["links"]["pdf"] = "https://example.com"
    assert has(validate_reel(r), "links")
    r = good(); r["authors"] = ["a", "b", "c", "d"]
    assert has(validate_reel(r), "authors")
    r = good(); r["more_authors"] = "7"
    assert has(validate_reel(r), "more_authors")


def test_non_arxiv_reel_links_to_its_own_page():
    import json
    r = json.loads(open("backend/reels/gold/2612.17320.json").read())["reel"]
    reel = {"schema": 1, "paper_id": "openalex-W7135200035", "lang": "en", "title": "T", "authors": ["A"],
            "more_authors": 0, "track": "science", "category": "openalex:Dentistry/X", "published": "2026-10-11",
            "accent": r["accent"], "emoji": r["emoji"], "scenes": r["scenes"],
            "links": {"paper": "https://doi.org/10.1038/s41746-026-03385-9"}}
    assert validate_reel(reel) == []
    reel["links"] = {"arxiv": "https://arxiv.org/abs/openalex-W7135200035"}
    assert any("links" in e for e in validate_reel(reel))
    reel["links"] = {"paper": "https://doi.org/x"}
    reel["paper_id"] = "dentistry/2026"
    assert any("paper_id" in e for e in validate_reel(reel))


# ---- papers from other sources (medRxiv, OpenAlex) ---------------------------------------------------------------
def other(pid, url):
    r = good()
    r["paper_id"], r["links"] = pid, {"paper": url}
    return r


def test_medrxiv_and_openalex_ids_with_a_paper_link_pass():
    assert validate_reel(other("medrxiv-2026.06.01.26354321", "https://www.medrxiv.org/content/10.1101/2026.06.01.26354321v1")) == []
    assert validate_reel(other("openalex-W7135200035", "https://doi.org/10.1007/s00784-026-07182-2")) == []
    assert validate_reel(other("openalex-W7135200035", "https://journal.example.org/landing/123")) == []


def test_other_sources_need_exactly_one_https_paper_link():
    pid = "openalex-W1234567"
    for links in ({"paper": "http://doi.org/10.1/x"}, {"paper": "ftp://x"}, {"paper": "https://a b"}, {"paper": 5},
                  {"paper": "https://doi.org/10.1/x", "arxiv": "https://arxiv.org/abs/2612.12474"}, {}, None,
                  {"arxiv": "https://arxiv.org/abs/2612.12474", "pdf": "x", "alphaxiv": "y"}):
        r = good()
        r["paper_id"], r["links"] = pid, links
        assert has(validate_reel(r), "links"), links


def test_medrxiv_must_link_to_medrxiv_org():
    assert has(validate_reel(other("medrxiv-2026.06.01.26354321", "https://evil.example.com/x")), "medrxiv.org")
    assert has(validate_reel(other("medrxiv-2026.06.01.26354321", "https://www.medrxiv.org.evil.com/x")), "medrxiv.org")


def test_bad_ids_are_still_rejected_and_arxiv_keeps_its_exact_links():
    for pid in ("medrxiv-", "openalex", "pubmed-123", "medrxiv-../x", "medrxiv-a/b", "other-W1", "1234", "2612.12474x"):
        assert has(validate_reel(other(pid, "https://doi.org/10.1/x")), "paper_id"), pid
    r = good()
    r["links"] = {"paper": "https://doi.org/10.1/x"}              # an arXiv id may not use the single-link form
    assert has(validate_reel(r), "links")
    r = other("2612.12474", "x")
    r["links"] = good()["links"]
    assert validate_reel(r) == []
