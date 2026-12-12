"""backend/interests.py and the real files in catalog/interests/."""
import json

import pytest

from backend import interests
from backend.interests import InterestError, check_definition, load

GOOD = {"slug": "pharma", "aliases": ["pharmacist"], "title": "Pharmacy", "audience": "pharmacists",
        "headline": "New pharmacy research", "description": "Short.", "match": {"categories": [], "keywords": ["drug"]}}


def put(d, **kw):
    (d / f"{kw.get('slug', 'pharma')}.json").write_text(json.dumps({**GOOD, **kw}))


# ---- the real catalog ------------------------------------------------------------------------------------
def test_real_catalog_loads_and_dentistry_is_there():
    cat = load()
    d = cat["dentistry"]
    assert d["min_reels"] == 10 and d["match"]["categories"] == ["medrxiv:dentistry and oral medicine"]
    assert d["sources"]["medrxiv"] == ["dentistry and oral medicine"] and "abs:dental" in d["sources"]["arxiv_query"]


def test_dentistry_uses_openalex_field_35_and_the_field_is_validated():
    assert load()["dentistry"]["sources"]["openalex_field"] == 35
    assert check_definition({**GOOD, "sources": {"openalex_field": 35}}) == []
    for bad in (0, -1, "35", 3.5, True, None):
        assert any("openalex_field" in e for e in check_definition({**GOOD, "sources": {"openalex_field": bad}})), bad


def test_get_resolves_aliases_case_insensitively():
    assert interests.get("dentistry") == "dentistry"
    assert [interests.get(a) for a in ("dentist", "Dentists", "DENTISTRY", " dental ")] == ["dentistry"] * 4   # aliases -> canonical
    assert interests.get("doctor") is None and interests.get("") is None and interests.get(None) is None
    assert interests.definition("dental")["title"] == "Dentistry"
    assert [d["slug"] for d in interests.enabled()] == ["dentistry"]


# ---- matching ------------------------------------------------------------------------------------------------
@pytest.mark.parametrize("title, abstract", [
    ("Deep learning for caries detection", ""),
    ("", "We segment teeth in panoramic radiographs."),
    ("A DENTAL implant study", ""),
    ("Orthodontic aligners", ""),
    ("", "Cone-beam CT of the maxillofacial region."),
    ("", "Effects on oral health in adults."),
    ("", "The tooth-colored filling wore less."),          # a hyphen is a word boundary
])
def test_keywords_match_whole_words(title, abstract):
    assert interests.match(title, abstract, []) == {"dentistry"}


@pytest.mark.parametrize("text", [
    "An accidental discovery", "Incidental findings in scans", "A toothless parser for config files",
    "Toothpaste ads", "Dentists' tooling", "the periodontalx variable", "orthodontically", "Rental prices",
])
def test_no_false_hits_on_substrings(text):
    assert interests.match(text, text, []) == set()


def test_multi_word_phrases_need_the_whole_phrase_and_tolerate_spacing():
    assert interests.match("", "a new dental\n  implant design", []) == {"dentistry"}
    assert interests.match("", "oral cancer and the cavity of a cave", []) == set()


def test_category_match_list_json_string_and_case():
    assert interests.match("x", "y", ["medrxiv:Dentistry and Oral Medicine"]) == {"dentistry"}
    assert interests.match("x", "y", json.dumps(["cs.CV", "medrxiv:dentistry and oral medicine"])) == {"dentistry"}
    assert interests.match("x", "y", "medrxiv:dentistry and oral medicine") == {"dentistry"}
    assert interests.match("x", "y", ["medrxiv:cardiology", "cs.CV"]) == set()
    assert interests.match(None, None, None) == set()


# ---- validation --------------------------------------------------------------------------------------------------
def test_good_definition_has_no_errors():
    assert check_definition(GOOD) == []


@pytest.mark.parametrize("slug", ["A", "a", "1abc", "has space", "x" * 32, "under_score", "-dash", "Dentist"])
def test_slug_pattern(slug):
    assert any("slug" in e for e in check_definition({**GOOD, "slug": slug}))


@pytest.mark.parametrize("slug", ["ab", "dentistry", "a" + "b" * 30, "civil-engineer", "x1"])
def test_slug_pattern_accepts(slug):
    assert check_definition({**GOOD, "slug": slug}) == []


RESERVED = "gallery privacy terms support delete-account v1 og well-known assets icons canvaskit favicon manifest index app api login signin me admin"


@pytest.mark.parametrize("word", RESERVED.split())
def test_reserved_words_can_never_be_slug_or_alias(word):
    assert any("reserved" in e for e in check_definition({**GOOD, "slug": word}))
    assert any("reserved" in e for e in check_definition({**GOOD, "aliases": [word]}))


def test_reserved_list_is_exactly_the_documented_one():
    assert set(RESERVED.split()) == set(interests.RESERVED)


def test_length_limits_and_required_fields():
    assert check_definition({**GOOD, "headline": "x" * 60}) == []
    assert any("headline" in e for e in check_definition({**GOOD, "headline": "x" * 61}))
    assert check_definition({**GOOD, "description": "x" * 160}) == []
    assert any("description" in e for e in check_definition({**GOOD, "description": "x" * 161}))
    for key in ("title", "audience", "headline", "description", "match"):
        assert check_definition({k: v for k, v in GOOD.items() if k != key}), key
    assert check_definition({**GOOD, "match": {"categories": [], "keywords": []}})        # matches nothing
    assert check_definition({**GOOD, "min_reels": -1}) and check_definition({**GOOD, "disabled": "yes"})
    assert check_definition({**GOOD, "aliases": "dentists"})


def test_real_files_obey_all_rules_and_uniqueness():
    names = {}
    for slug, d in load().items():
        assert check_definition(d) == [] and len(d["headline"]) <= 60 and len(d["description"]) <= 160
        for n in [slug, *d["aliases"]]:
            assert n not in names and n not in interests.RESERVED
            names[n] = slug


def test_uniqueness_across_files_and_file_name_rule(tmp_path):
    put(tmp_path)
    put(tmp_path, slug="druggist", aliases=["pharmacist"])
    with pytest.raises(InterestError, match="'pharmacist' is already used by druggist.json"):
        load(tmp_path)
    put(tmp_path, slug="druggist", aliases=["pharma"])                    # alias equal to another slug
    with pytest.raises(InterestError, match="already used"):
        load(tmp_path)
    (tmp_path / "druggist.json").unlink()
    (tmp_path / "other.json").write_text(json.dumps(GOOD))               # file name must be the slug
    with pytest.raises(InterestError, match="file name must be the slug"):
        load(tmp_path)


def test_broken_json_is_reported(tmp_path):
    (tmp_path / "x.json").write_text("{nope")
    with pytest.raises(InterestError, match="x.json"):
        load(tmp_path)


# ---- disabled + hot reload ---------------------------------------------------------------------------------------
@pytest.fixture
def temp_catalog(tmp_path, monkeypatch):
    monkeypatch.setattr(interests, "INTERESTS_DIR", tmp_path)
    return tmp_path


def test_disabled_interest_is_not_resolved_or_matched_but_still_loads(temp_catalog):
    put(temp_catalog)
    assert interests.get("pharmacist") == "pharma" and interests.match("a drug", "", []) == {"pharma"}
    put(temp_catalog, disabled=True)
    assert "pharma" in load(temp_catalog) and interests.get("pharma") is None and interests.get("pharmacist") is None
    assert interests.match("a drug", "", []) == set() and interests.enabled() == []
    put(temp_catalog, disabled=False)
    assert interests.get("pharma") == "pharma"


def test_new_files_are_picked_up_and_a_broken_edit_keeps_the_last_good_catalog(temp_catalog):
    put(temp_catalog)
    assert interests.get("pharma") == "pharma"
    put(temp_catalog, slug="nurse", aliases=["nurses"])
    assert interests.get("nurses") == "nurse"
    (temp_catalog / "nurse.json").write_text("{broken")
    assert interests.get("pharma") == "pharma" and interests.get("nurses") == "nurse"   # last good one still serves
    (temp_catalog / "nurse.json").unlink()
    assert interests.get("nurses") is None
