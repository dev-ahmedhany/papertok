"""Wave 6, family charts: every type has a valid sample and max sample, fails on bad input, degrades to level 0,
and only shows numbers that are in the abstract."""
import copy
import json
import re

import pytest

from backend.reels import catalog
from backend.reels.catalog import downgrade_scenes, render_fallback
from backend.reels.tests.test_validate import good
from backend.reels.validate import check_catalog, validate_reel, validate_scene

CHARTS = ["bar", "stacked_bar", "line", "sparkline", "donut", "gauge", "percent_ring", "histogram", "scatter",
          "error_bars", "ranking", "mini_table", "waffle", "before_after", "big_counter", "heat_grid",
          "timeline_chart", "delta"]
CAT = catalog.load_catalog()


def sample(t, variant=""):
    return json.loads((catalog.SAMPLES_DIR / f"{t}{variant}.json").read_text(encoding="utf-8"))


def test_the_family_has_exactly_the_eighteen_types():
    assert sorted(t for t, d in CAT.items() if d["family"] == "charts") == sorted(CHARTS)
    assert len(set(CHARTS)) == 18


@pytest.mark.parametrize("t", CHARTS)
def test_catalog_entry_is_complete(t):
    d = CAT[t]
    assert d["level"] == 2 and d["summary"] and d["use_when"] and d["voice"] == "{caption}" and not d["disabled"]
    cap = d["fields"]["caption"]
    assert cap["kind"] == "text" and cap["max"] <= 120 and not cap.get("optional") and cap.get("check_numbers")
    assert d["fallback"]["type"] in ("point", "stat", "steps", "compare", "why")
    assert [e for e in check_catalog() if f"catalog {t}" in e or f"sample {t}:" in e or f"fallback of {t}:" in e] == []


@pytest.mark.parametrize("t", CHARTS)
@pytest.mark.parametrize("variant", ["", ".max"])
def test_samples_are_valid(t, variant):
    assert validate_scene(sample(t, variant), 0) == []


@pytest.mark.parametrize("t", CHARTS)
def test_max_sample_really_uses_the_limits(t):
    s = sample(t, ".max")
    assert len(s["caption"]) == 120 and len(s["title"] if "title" in s else s["label"]) in (40, 60)


@pytest.mark.parametrize("t", CHARTS)
def test_missing_caption_over_long_caption_and_unknown_field_fail(t):
    s = sample(t)
    assert any("missing field 'caption'" in e for e in validate_scene({k: v for k, v in s.items() if k != "caption"}, 0))
    assert any("max 120" in e for e in validate_scene({**s, "caption": "x" * 121}, 0))
    assert any("unexpected field" in e for e in validate_scene({**s, "color": "red"}, 0))
    assert validate_scene({**s, "caption": "**bold**"}, 0)


def first_number(spec_fields, obj, path=()):
    """Path to the first number/int value in a scene, walking the catalog spec and the sample."""
    for k, spec in spec_fields.items():
        if k not in obj:
            continue
        kind, v = spec["kind"], obj[k]
        if kind in ("number", "int") and not spec.get("free"):
            return path + (k,)
        if kind == "list" and isinstance(v, list) and v:
            item = spec["item"]
            if "kind" in item and item["kind"] in ("number", "int"):
                return path + (k, 0)
            if "kind" not in item:
                found = first_number(item, v[0], path + (k, 0))
                if found:
                    return found
    return None


@pytest.mark.parametrize("t", CHARTS)
def test_a_wrong_kind_fails(t):
    s = copy.deepcopy(sample(t))
    path = first_number(CAT[t]["fields"], s)
    if t == "mini_table":                       # text cells only: a number where text belongs
        s["rows"][0]["cells"][0] = 5
    else:
        assert path, f"{t} has no number field to break"
        target = s
        for p in path[:-1]:
            target = target[p]
        target[path[-1]] = "not a number"
    assert validate_scene(s, 0), t


@pytest.mark.parametrize("t", CHARTS)
def test_too_few_and_too_many_list_items_fail(t):
    lists = {k: v for k, v in CAT[t]["fields"].items() if v["kind"] == "list"}
    if not lists:
        pytest.skip("no list in this type")
    k, spec = next(iter(lists.items()))
    s = sample(t)
    assert validate_scene({**s, k: s[k][:0]}, 0), "empty list must fail"
    assert validate_scene({**s, k: s[k] * (spec["max"] + 1)}, 0), "too many items must fail"


# ---- numbers must come from the abstract -----------------------------------------------------------------------------
def reel_with(scene):
    r = good()
    r["scenes"][2] = {**scene, "ms": 4000}
    return r


def abstract_for(scene):
    """An abstract that contains every number the scene shows (the caption is replaced by a number-free one)."""
    body = json.dumps({k: v for k, v in scene.items() if k not in ("type", "caption", "ms")})
    return "We report " + ", ".join(sorted(set(re.findall(r"\d+(?:\.\d+)?", body)))) + " in this study."


@pytest.mark.parametrize("t", CHARTS)
def test_a_number_that_is_not_in_the_abstract_is_rejected(t):
    s = {**sample(t), "caption": "Short caption."}
    abstract = abstract_for(s)
    errs = validate_reel(reel_with(s), abstract)
    assert not [e for e in errs if "abstract" in e], (t, errs)             # everything shown is in the abstract: fine
    wrong = copy.deepcopy(s)
    if t == "mini_table":
        wrong["rows"][0]["cells"][0] = "33.25"
    else:
        path = first_number(CAT[t]["fields"], wrong)
        target = wrong
        for p in path[:-1]:
            target = target[p]
        target[path[-1]] = 33.25
    assert "33.25" not in abstract
    errs = validate_reel(reel_with(wrong), abstract)
    assert any("number 33.25 is not in the abstract" in e for e in errs), (t, errs)


@pytest.mark.parametrize("t", CHARTS)
def test_numbers_in_the_caption_must_be_in_the_abstract(t):
    s = {**sample(t), "caption": "It grew by 4321 percent."}
    assert any("number 4321 is not in the abstract" in e for e in validate_reel(reel_with(s), "We saw 17 cases."))
    assert not [e for e in validate_reel(reel_with(s), "It grew 4321 times; we saw 17 cases.") if "abstract" in e and "4321" in e]


def test_axis_scale_of_the_gauge_is_free_but_its_value_is_not():
    s = sample("gauge")
    short = {**s, "caption": "Short caption."}
    errs = validate_reel(reel_with({**short, "min": 0, "max": 777}), f"The score was {s['value']}.")
    assert not [e for e in errs if "abstract" in e]
    assert any("abstract" in e for e in validate_reel(reel_with({**short, "value": 11}), f"The score was {s['value']}."))


def test_percent_and_filled_are_limited_to_0_100():
    assert validate_scene({**sample("percent_ring"), "percent": 101}, 0) and validate_scene({**sample("waffle"), "filled": -1}, 0)
    assert validate_scene({**sample("delta"), "direction": "sideways"}, 0)


# ---- old apps ------------------------------------------------------------------------------------------------------------
@pytest.mark.parametrize("t", CHARTS)
@pytest.mark.parametrize("variant", ["", ".max"])
def test_levels_0_and_1_get_a_valid_level_zero_scene(t, variant):
    s = sample(t, variant)
    for sv in (0, 1):
        out = downgrade_scenes([s], sv)
        assert len(out) == 1 and CAT[out[0]["type"]]["level"] == 0, (t, sv)
        assert validate_scene(out[0], 0) == [] and out[0]["ms"] == s["ms"]
    assert downgrade_scenes([s], 2) == [s]


def test_fallbacks_say_the_important_thing():
    assert render_fallback(sample("percent_ring"))["value"] == "93%"
    assert render_fallback(sample("big_counter"))["value"] == "1200"
    f = render_fallback(sample("before_after"))
    assert (f["type"], f["before"], f["after"]) == ("compare", "7 pts", "3 pts")
    assert render_fallback(sample("ranking"))["items"] == ["Ours", "Method B", "Method C"]
    assert render_fallback(sample("bar"))["text"] == sample("bar")["caption"]
