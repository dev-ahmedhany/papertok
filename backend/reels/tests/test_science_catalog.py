"""The science family (catalog/scenes/science.json): samples and max samples validate, bad scenes fail."""
import copy
import json

import pytest

from backend.reels import catalog
from backend.reels.validate import check_catalog, validate_scene

CAT = catalog.get_catalog()
SCIENCE = sorted(t for t, d in CAT.items() if d["family"] == "science")


def sample(t, variant=""):
    return json.loads((catalog.SAMPLES_DIR / f"{t}{variant}.json").read_text())


def test_catalog_is_consistent():
    # the whole catalog is checked by agent 3's tests; here only this family's entries
    mine = tuple(SCIENCE)
    assert [e for e in check_catalog() if any(f"of {t}:" in e or e.startswith(t) for t in mine)] == []


@pytest.mark.parametrize("t", SCIENCE)
@pytest.mark.parametrize("variant", ["", ".max"])
def test_samples_are_valid(t, variant):
    assert validate_scene(sample(t, variant), 0) == []


@pytest.mark.parametrize("t", SCIENCE)
def test_every_science_type_is_level_2_with_caption_and_level0_fallback(t):
    d = CAT[t]
    assert d["level"] == 2 and d["fields"]["caption"]["max"] <= 120 and not d["fields"]["caption"].get("optional")
    fb = catalog.render_fallback(sample(t), CAT)
    assert fb and CAT[fb["type"]]["level"] == 0
    assert validate_scene(fb, 0) == []
    # the max sample must also downgrade to something valid
    fb = catalog.render_fallback(sample(t, ".max"), CAT)
    assert fb and validate_scene(fb, 0) == []


@pytest.mark.parametrize("t", SCIENCE)
def test_over_limit_text_wrong_kind_and_missing_caption_fail(t):
    good = sample(t)
    over = copy.deepcopy(good)
    over["caption"] = "x" * 121
    assert validate_scene(over, 0)
    missing = {k: v for k, v in good.items() if k != "caption"}
    assert any("caption" in e for e in validate_scene(missing, 0))
    # a wrong kind: swap the first non-caption field's value for a value of the wrong type
    key = next(k for k in good if k not in ("type", "ms", "caption"))
    wrong = copy.deepcopy(good)
    wrong[key] = {"oops": 1} if not isinstance(good[key], dict) else "oops"
    assert validate_scene(wrong, 0)


def test_science_numbers_must_come_from_the_abstract():
    """A shown number that the abstract does not contain is rejected (matrix cells, a distribution mean)."""
    from backend.reels.validate import check_number_fields, numbers_in

    def errs(t, scene, abstract):
        out = []
        check_number_fields(out, t, CAT[t]["fields"], scene, {float(n) for n in numbers_in(abstract)})
        return out

    m = sample("matrix")
    assert errs("matrix", m, "We report 90 10 5 95 counts.") == []
    assert any("not in the abstract" in e for e in errs("matrix", m, "We report 90 and 10 only."))
    d = sample("distribution")
    assert errs("distribution", d, "mean 72 and spread 8") == []
    assert errs("distribution", d, "mean 72") != []
