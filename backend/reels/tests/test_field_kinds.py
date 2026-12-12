"""Wave 6 field kinds: url, role, object, list of any kind, min/max on numbers, and the numbers-in-the-abstract rule."""
import json
import shutil

import pytest

from backend.reels import catalog
from backend.reels.tests.test_validate import good
from backend.reels.validate import ICONS, ROLES, check_catalog, check_value, validate_reel, validate_scene

T = lambda mx, **kw: {"kind": "text", "max": mx, **kw}
CAP = T(120)


def errs_for(spec, value):
    errs = []
    check_value(errs, "x", spec, value)
    return errs


# ---- one test per kind -----------------------------------------------------------------------------------------
def test_text_kind():
    assert errs_for(T(5), "hello") == []
    assert errs_for(T(5), "helloo") and errs_for(T(5), "") and errs_for(T(5), 3) and errs_for(T(50), "**bold**")


def test_number_and_int_kinds_with_min_max():
    n = {"kind": "number", "min": 0, "max": 100}
    assert errs_for(n, 50) == [] and errs_for(n, 12.5) == []
    for bad in ("5", True, None, float("nan"), float("inf"), -1, 101):
        assert errs_for(n, bad), bad
    i = {"kind": "int", "min": 1}
    assert errs_for(i, 3) == [] and errs_for(i, 3.0) and errs_for(i, 0) and errs_for(i, True)


def test_bool_kind():
    assert errs_for({"kind": "bool"}, True) == [] and errs_for({"kind": "bool"}, 1) and errs_for({"kind": "bool"}, "true")


def test_enum_kind():
    e = {"kind": "enum", "values": ["a", "b"]}
    assert errs_for(e, "a") == [] and errs_for(e, "c") and errs_for(e, None)


def test_icon_kind_uses_the_published_list():
    assert errs_for({"kind": "icon"}, "bolt") == [] and errs_for({"kind": "icon"}, "banana")
    assert "bolt" in ICONS and len(ICONS) >= 30


def test_emoji_kind_one_grapheme():
    e = {"kind": "emoji"}
    for ok in ("🧠", "👩‍👩‍👧", "🇪🇬", "👍🏽", "❤️"):
        assert errs_for(e, ok) == [], ok
    for bad in ("ab", "🧠🚀", "", None, 5):
        assert errs_for(e, bad), bad


@pytest.mark.parametrize("url, ok", [
    ("https://example.com", True), ("https://example.com/a/b?x=1#y", True), ("https://github.com/org/repo", True),
    ("http://example.com", False), ("javascript:alert(1)", False), ("ftp://x.org/a", False), ("https://", False),
    ("https:// spaced.com", False), ("//example.com", False), ("example.com", False), ("https://" + "a" * 300 + ".com", False),
    (5, False), (None, False),
])
def test_url_kind_is_https_only(url, ok):
    assert (errs_for({"kind": "url"}, url) == []) is ok


def test_url_kind_respects_max():
    assert errs_for({"kind": "url", "max": 30}, "https://example.com/" + "a" * 20)


@pytest.mark.parametrize("role", ROLES)
def test_role_kind_accepts_the_five_roles(role):
    assert errs_for({"kind": "role"}, role) == []


@pytest.mark.parametrize("bad", ["red", "#ff0000", "rgb(1,2,3)", "Accent", "", None, 5])
def test_role_kind_never_accepts_a_raw_colour(bad):
    assert errs_for({"kind": "role"}, bad)


def test_role_list_is_exactly_the_published_one():
    assert ROLES == ("accent", "positive", "negative", "neutral", "muted")


def test_paper_id_kind():
    p = {"kind": "paper_id"}
    assert errs_for(p, "2612.12474") == [] and errs_for(p, "openalex-W123456") == [] and errs_for(p, "medrxiv-2026.06.01.26354321") == []
    assert errs_for(p, "nope") and errs_for(p, "../x") and errs_for(p, 5)


OBJ = {"kind": "object", "fields": {"label": T(6), "tone": {"kind": "role"}, "note": T(10, optional=True)}}


def test_object_kind():
    assert errs_for(OBJ, {"label": "A", "tone": "positive"}) == [] and errs_for(OBJ, {"label": "A", "tone": "positive", "note": "n"}) == []
    assert any("missing field 'tone'" in e for e in errs_for(OBJ, {"label": "A"}))
    assert any("unexpected field 'zz'" in e for e in errs_for(OBJ, {"label": "A", "tone": "muted", "zz": 1}))
    assert any("max 6" in e for e in errs_for(OBJ, {"label": "A" * 7, "tone": "muted"}))
    assert errs_for(OBJ, "text") and errs_for(OBJ, [1])
    assert any("colour role" in e for e in errs_for(OBJ, {"label": "A", "tone": "red"}))


@pytest.mark.parametrize("item, good_item, bad_item", [
    (T(4), "ok", "toolong"),
    ({"kind": "number"}, 1.5, "1.5"),
    ({"kind": "role"}, "negative", "blue"),
    ({"kind": "url"}, "https://a.org", "http://a.org"),
    ({"kind": "emoji"}, "🔥", "xx"),
    ({"kind": "icon"}, "bolt", "banana"),
    ({"kind": "bool"}, False, 0),
    ({"kind": "enum", "values": ["u", "v"]}, "u", "w"),
    (OBJ, {"label": "A", "tone": "accent"}, {"label": "A"}),
    ({"kind": "list", "min": 1, "max": 2, "item": T(3)}, ["a"], []),          # a list of lists
])
def test_list_of_any_kind(item, good_item, bad_item):
    spec = {"kind": "list", "min": 2, "max": 3, "item": item}
    assert errs_for(spec, [good_item, good_item]) == []
    assert errs_for(spec, [good_item, bad_item])
    assert errs_for(spec, [good_item]) and errs_for(spec, [good_item] * 4) and errs_for(spec, "no") and errs_for(spec, None)


def test_list_of_maps_shorthand_still_works():
    spec = {"kind": "list", "min": 1, "max": 2, "item": {"label": T(4), "value": {"kind": "number"}}}
    assert errs_for(spec, [{"label": "a", "value": 1}]) == [] and errs_for(spec, [{"label": "a"}])


# ---- catalog self-check knows the kinds ---------------------------------------------------------------------------------
def test_check_spec_catches_malformed_new_kinds(tmp_path, monkeypatch):
    d = tmp_path / "scenes"
    d.mkdir()
    shutil.copy(catalog.SCENES_DIR / "core.json", d / "core.json")
    bad = {"type": "badkinds", "level": 2, "summary": "s", "use_when": "u", "disabled": False,
           "fallback": {"type": "why", "text": "{caption}"},
           "fields": {"caption": CAP, "o": {"kind": "object"}, "l": {"kind": "list", "item": {"kind": "object", "fields": {}}},
                      "n": {"kind": "number", "min": "zero"}, "r": {"kind": "list", "item": {"kind": "wat"}},
                      "m": {"kind": "list", "min": 5, "max": 2, "item": T(3)}, "e": {"kind": "list", "item": {"kind": "enum"}}}}
    (d / "x.json").write_text(json.dumps({"family": "x", "scenes": [bad]}))
    sdir = tmp_path / "samples"
    sdir.mkdir()
    for f in catalog.SAMPLES_DIR.glob("*.json"):
        shutil.copy(f, sdir / f.name)
    (sdir / "badkinds.json").write_text(json.dumps({"type": "badkinds", "caption": "c", "ms": 4000}))
    errs = " | ".join(check_catalog(catalog.load_catalog(d), sdir))
    for text in ("o: object needs fields", "l[]: object needs fields", "n: min/max must be numbers", "unknown kind 'wat'",
                 "min is above max", "enum needs values"):
        assert text in errs, text


# ---- numbers must come from the abstract -----------------------------------------------------------------------------------
BAR = {"type": "bar_t", "level": 2, "summary": "s", "use_when": "u", "disabled": False,
       "fallback": {"type": "why", "text": "{caption}"},
       "fields": {"caption": CAP, "total": {"kind": "int"}, "max_scale": {"kind": "number", "free": True},
                  "bars": {"kind": "list", "min": 1, "max": 4, "item": {"label": T(8), "value": {"kind": "number"},
                                                                       "shown": T(8, numeric=True, optional=True)}},
                  "pt": {"kind": "object", "fields": {"x": {"kind": "number"}}}}}


@pytest.fixture
def bar(tmp_path, monkeypatch):
    d = tmp_path / "scenes"
    d.mkdir()
    shutil.copy(catalog.SCENES_DIR / "core.json", d / "core.json")
    (d / "t.json").write_text(json.dumps({"family": "t", "scenes": [BAR]}))
    monkeypatch.setattr(catalog, "SCENES_DIR", d)


def reel_with(scene):
    r = good()
    r["scenes"][2] = {"type": "bar_t", "caption": "Ours wins.", "ms": 4000, **scene}
    return r


ABSTRACT = "We tested 120 patients; accuracy rose from 62.5% to 98.5% with 3 sites and 1,200 images."


def test_numbers_must_be_in_the_abstract_for_number_int_list_and_object_kinds(bar):
    ok = {"total": 120, "max_scale": 999, "bars": [{"label": "a", "value": 62.5}, {"label": "b", "value": 98.5}], "pt": {"x": 3}}
    assert validate_reel(reel_with(ok), ABSTRACT) == []
    assert validate_reel(reel_with(ok)) == []                                  # no abstract, no number check
    for change, text in (({"total": 121}, "number 121"), ({"bars": [{"label": "a", "value": 62.6}]}, "bars[0].value: number 62.6"),
                         ({"pt": {"x": 7}}, "pt.x: number 7")):
        errs = validate_reel(reel_with({**ok, **change}), ABSTRACT)
        assert any(text in e and "not in the abstract" in e for e in errs), (change, errs)


def test_free_numbers_are_exempt_and_thousands_separators_work(bar):
    ok = {"total": 1200, "max_scale": 5000.5, "bars": [{"label": "a", "value": 3}], "pt": {"x": 120}}
    assert validate_reel(reel_with(ok), ABSTRACT) == []


def test_negative_numbers_are_checked_by_magnitude(bar):
    assert validate_reel(reel_with({"total": 3, "max_scale": 0, "bars": [{"label": "a", "value": -62.5}], "pt": {"x": 3}}), ABSTRACT) == []


def test_numeric_text_fields_need_a_number_from_the_abstract(bar):
    base = {"total": 3, "max_scale": 1, "pt": {"x": 3}}
    ok = validate_reel(reel_with({**base, "bars": [{"label": "a", "value": 3, "shown": "98.5%"}]}), ABSTRACT)
    assert ok == []
    errs = validate_reel(reel_with({**base, "bars": [{"label": "a", "value": 3, "shown": "77%"}]}), ABSTRACT)
    assert any("shown: number 77 is not in the abstract" in e for e in errs)
    errs = validate_reel(reel_with({**base, "bars": [{"label": "a", "value": 3, "shown": "many"}]}), ABSTRACT)
    assert any("has no number" in e for e in errs)


def test_core_stat_still_checked_through_the_catalog_flag():
    assert validate_reel(good(), "We reach 98.5% accuracy.") == []
    assert any("not in the abstract" in e for e in validate_reel(good(), "We reach 90% accuracy."))
    assert any("not in the abstract" in e for e in validate_reel(good(), "We reach 98.5% accuracy.".replace("98.5", "98.")))


def test_structurally_invalid_scenes_do_not_crash_the_number_check(bar):
    errs = validate_reel(reel_with({"total": "x", "bars": "no", "pt": 5}), ABSTRACT)
    assert errs and not any("Traceback" in e for e in errs)
