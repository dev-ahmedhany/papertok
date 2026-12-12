"""The meta family: every type has a sample and a max sample, a level-0 fallback, and the validator
rejects bad data. Numbers in a scene must come from the abstract (checked through a whole reel)."""
import copy
import json

import pytest

from backend.reels import catalog
from backend.reels.catalog import load_catalog, render_fallback
from backend.reels.validate import check_catalog, validate_reel, validate_scene

CAT = load_catalog()
TYPES = sorted(t for t, d in CAT.items() if d["family"] == "meta")
EXPECTED = {"authors", "venue", "code_link", "dataset", "read_pdf", "benchmark_table", "result_highlight",
            "compute_cost", "limitation", "open_questions", "future_work", "method_recipe", "reproducibility",
            "ethics_note", "field_context", "related_reel"}

# The abstract the number samples are written from (every number in the samples is in it).
ABSTRACT = ("We train a model that reaches 84.5% accuracy on the main benchmark, against 79.0% for the best baseline. "
            "Training used 64 GPUs for 12 days, on scans from 12 hospitals. The study had only 40 people.")


def sample(t, kind=""):
    return json.loads((catalog.SAMPLES_DIR / f"{t}{kind}.json").read_text(encoding="utf-8"))


def in_reel(scene, abstract=ABSTRACT):
    """Wrap one scene in a valid reel so the reel-level number check runs."""
    hook = {"type": "hook", "text": "A short hook for the viewer.", "ms": 3500}
    outro = {"type": "outro", "text": "Read the paper", "ms": 3000}
    point = {"type": "point", "icon": "science", "title": "Idea", "text": "Plain words.", "ms": 6000}
    why = {"type": "why", "text": "Why it matters.", "ms": 4500}
    reel = {"schema": 1, "paper_id": "2612.12474", "lang": "en", "title": "T", "authors": ["A"],
            "more_authors": 0, "track": "science", "category": "cs.AI", "published": "2026-12-08",
            "accent": "teal", "emoji": "🧠", "scenes": [hook, point, scene, why, outro],
            "links": {"arxiv": "https://arxiv.org/abs/2612.12474", "pdf": "https://arxiv.org/pdf/2612.12474",
                      "alphaxiv": "https://www.alphaxiv.org/abs/2612.12474"}}
    return reel


def test_meta_family_has_the_sixteen_types():
    assert set(TYPES) == EXPECTED


def test_catalog_selfcheck_is_clean():
    assert check_catalog() == []


@pytest.mark.parametrize("t", TYPES)
def test_level_two_with_caption_voice_and_level_zero_fallback(t):
    d = CAT[t]
    assert d["level"] == 2
    assert d["fields"]["caption"] == {"kind": "text", "max": 120}
    assert d["voice"] == "{caption}"
    assert d["fallback"]["type"] in CAT and CAT[d["fallback"]["type"]]["level"] == 0


@pytest.mark.parametrize("t", TYPES)
@pytest.mark.parametrize("kind", ["", ".max"])
def test_samples_are_valid(t, kind):
    assert validate_scene(sample(t, kind), 0) == []


@pytest.mark.parametrize("t", TYPES)
@pytest.mark.parametrize("kind", ["", ".max"])
def test_numbers_in_samples_come_from_the_abstract(t, kind):
    assert validate_reel(in_reel(sample(t, kind)), ABSTRACT) == []


@pytest.mark.parametrize("t", TYPES)
@pytest.mark.parametrize("kind", ["", ".max"])
def test_fallback_renders_a_valid_level_zero_scene(t, kind):
    out = render_fallback(sample(t, kind))
    assert out is not None and CAT[out["type"]]["level"] == 0
    assert validate_scene(out, 0) == []


@pytest.mark.parametrize("t", TYPES)
def test_over_limit_caption_fails(t):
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
    s2[key] = 42
    assert validate_scene(s2, 0) != []


@pytest.mark.parametrize("t", TYPES)
def test_unknown_field_fails(t):
    s = sample(t)
    s["surprise"] = "x"
    assert any("unexpected field" in e for e in validate_scene(s, 0))


def test_a_number_missing_from_the_abstract_fails():
    s = sample("result_highlight")
    s["value"] = "97.1%"
    assert any("not in the abstract" in e for e in validate_reel(in_reel(s), ABSTRACT))


def test_a_benchmark_score_missing_from_the_abstract_fails():
    s = sample("benchmark_table")
    s["rows"][0]["score"] = 91.2
    assert any("not in the abstract" in e for e in validate_reel(in_reel(s), ABSTRACT))


def test_a_role_must_be_a_role_not_a_colour():
    s = sample("limitation")
    s["role"] = "#ff0000"
    assert validate_scene(s, 0) != []


def test_a_paper_id_must_be_a_paper_id():
    s = sample("related_reel")
    s["paper_id"] = "not an id"
    assert validate_scene(s, 0) != []


def test_a_code_link_must_be_https():
    s = sample("code_link")
    s["url"] = "http://example.org/code"
    assert validate_scene(s, 0) != []
