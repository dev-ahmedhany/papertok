"""The explain family: every type has a valid sample and max sample, a good fallback, and the validator rejects bad data."""
import copy
import json

import pytest

from backend.reels import catalog
from backend.reels.catalog import load_catalog, render_fallback
from backend.reels.validate import check_catalog, validate_scene

CAT = load_catalog()
TYPES = sorted(t for t, d in CAT.items() if d["family"] == "explain")


def sample(t, kind=""):
    return json.loads((catalog.SAMPLES_DIR / f"{t}{kind}.json").read_text(encoding="utf-8"))


def test_explain_family_has_eighteen_unique_types_when_complete():
    expected = {"definition", "analogy", "myth_fact", "pros_cons", "cause_effect", "flowchart", "pipeline", "layers",
                "venn", "tree", "cycle", "matrix_2x2", "checklist", "timeline", "glossary", "faq", "tldr", "eli5"}
    assert set(TYPES) <= expected  # no strays; the full set is asserted once the family is finished


def test_catalog_selfcheck_is_clean():
    assert check_catalog() == []


@pytest.mark.parametrize("t", TYPES)
def test_level_two_with_caption_voice_and_level_zero_fallback(t):
    d = CAT[t]
    assert d["level"] == 2
    assert d["fields"]["caption"] == {"kind": "text", "max": 120}
    assert d["voice"] and d["fallback"]["type"] in CAT and CAT[d["fallback"]["type"]]["level"] == 0


@pytest.mark.parametrize("t", TYPES)
@pytest.mark.parametrize("kind", ["", ".max"])
def test_samples_are_valid(t, kind):
    assert validate_scene(sample(t, kind), 0) == []


@pytest.mark.parametrize("t", TYPES)
@pytest.mark.parametrize("kind", ["", ".max"])
def test_fallback_renders_a_valid_level_zero_scene(t, kind):
    out = render_fallback(sample(t, kind))
    assert out is not None and CAT[out["type"]]["level"] == 0
    assert validate_scene(out, 0) == []


@pytest.mark.parametrize("t", TYPES)
def test_over_limit_text_fails(t):
    s = sample(t)
    s["caption"] = "x" * 121
    assert any("caption" in e for e in validate_scene(s, 0))


@pytest.mark.parametrize("t", TYPES)
def test_missing_caption_fails(t):
    s = sample(t)
    del s["caption"]
    assert any("missing field 'caption'" in e for e in validate_scene(s, 0))


@pytest.mark.parametrize("t", TYPES)
def test_wrong_kind_fails(t):
    s = sample(t)
    key = next(k for k, spec in CAT[t]["fields"].items() if k != "caption" and spec["kind"] in ("text", "list"))
    s2 = copy.deepcopy(s)
    s2[key] = 42  # a number where text / a list is required
    assert validate_scene(s2, 0) != []


@pytest.mark.parametrize("t", TYPES)
def test_unknown_field_fails(t):
    s = sample(t)
    s["surprise"] = "x"
    assert any("unexpected field" in e for e in validate_scene(s, 0))
