"""The canvas scene type against the catalog validator: the sample passes, bad data fails."""
import copy
import json
from pathlib import Path

from backend.reels import catalog, validate

SAMPLES = Path(__file__).resolve().parents[3] / "catalog" / "samples"


def sample(name="canvas"):
    return json.loads((SAMPLES / f"{name}.json").read_text(encoding="utf-8"))


def errors(scene):
    return validate.validate_scene(scene, 0, catalog.get_catalog())


def test_samples_pass():
    assert errors(sample()) == []
    assert errors(sample("canvas.max")) == []


def test_catalog_entry_is_level_2_with_a_level_0_fallback():
    d = catalog.get_catalog()["canvas"]
    assert d["level"] == 2 and d["fields"]["caption"]["max"] <= 120
    out = catalog.render_fallback(sample(), catalog.get_catalog())
    assert out["type"] == "point" and out["text"].startswith("Children in the trial")
    assert validate.validate_scene(out, 0, catalog.get_catalog()) == []


def test_missing_caption_fails():
    s = sample(); del s["caption"]
    assert any("caption" in e for e in errors(s))


def test_over_limit_text_fails():
    s = sample(); s["items"][1]["text"] = "x" * 41
    assert any("items[1].text" in e for e in errors(s))
    s = sample(); s["caption"] = "x" * 121
    assert any("caption" in e for e in errors(s))


def test_wrong_kinds_fail():
    for field, bad in (("x", "left"), ("x", 9), ("y", 16), ("prim", "blob"), ("role", "#ff0000"), ("emoji", "ab"), ("icon", "nope")):
        s = sample(); s["items"][0][field] = bad
        assert errors(s), (field, bad)


def test_more_than_24_primitives_fail():
    s = sample("canvas.max"); s["items"].append(copy.deepcopy(s["items"][0]))
    assert any("items" in e for e in errors(s))


def test_more_than_8_keyframes_fail():
    s = sample("canvas.max"); s["items"][0]["keys"].append({"at": 1})
    assert any("keys" in e for e in errors(s))


def test_keyframe_ranges():
    s = sample(); s["items"][0]["keys"] = [{"at": 1.5}]
    assert errors(s)
    s["items"][0]["keys"] = [{"at": 0.5, "opacity": 2}]
    assert errors(s)


def test_shown_numbers_must_be_in_the_abstract_but_layout_numbers_are_free():
    s = sample()
    ok = validate.validate_reel  # numbers are checked through the reel validator when an abstract is given
    errs = []
    spec = catalog.get_catalog()["canvas"]["fields"]["items"]
    validate.check_numbers(errs, "items", spec, s["items"], {2.5, 1.7, 32.0})
    assert errs == []          # value, of, from, x, y... all fine: the shown numbers are in the pool
    errs = []
    validate.check_numbers(errs, "items", spec, s["items"], {2.5, 1.7})
    assert any("32" in e for e in errs) and not any(".x" in e or ".y" in e or ".of" in e for e in errs)
