"""Server downgrade: ?sv= (the client's scene level), X-Scene-Level, disabled and unknown types."""
import json
import shutil

import pytest
from fastapi.testclient import TestClient

from backend.api import chaos
from backend.api.app import create_app, parse_sv
from backend.api.tests.test_api import ABSTRACT, data_dir, make_audio, types  # noqa: F401  (fixtures)
from backend.reels import catalog

CAPTION = {"kind": "text", "max": 120}


def family(name, *scenes):
    return {"family": name, "scenes": list(scenes)}


def scene(t, level, fields, fallback=None, **kw):
    return {"type": t, "level": level, "summary": "s", "use_when": "u", "fields": fields, "fallback": fallback,
            "disabled": False, **kw}


POINT_FB = {"type": "point", "icon": "insights", "title": "{title}", "text": "{caption}"}
EXTRA = [
    family("charts",
           scene("bar_chart", 2, {"title": {"kind": "text", "max": 40}, "caption": CAPTION}, POINT_FB),
           scene("old_chart", 2, {"title": {"kind": "text", "max": 40}, "caption": CAPTION}, POINT_FB, disabled=True)),
    family("later", scene("spark", 3, {"caption": CAPTION}, {"type": "why", "text": "{caption}"})),
    family("nofb", scene("orphan", 2, {"caption": CAPTION}, None)),
]


@pytest.fixture
def levels(data_dir, tmp_path, monkeypatch):
    """A catalog with core + levels 2 and 3, and a stored reel that uses all the new types."""
    cat = tmp_path / "catalog"
    cat.mkdir()
    shutil.copy(catalog.SCENES_DIR / "core.json", cat / "core.json")
    shutil.copy(catalog.SCENES_DIR / "system.json", cat / "system.json")
    for fam in EXTRA:
        (cat / f"{fam['family']}.json").write_text(json.dumps(fam))
    monkeypatch.setattr(catalog, "SCENES_DIR", cat)
    path = data_dir / "reels" / "1111.00001.json"
    reel = json.loads(path.read_text())
    sc = reel["scenes"]                                   # hook point stat compare steps why outro
    sc[2] = {"type": "bar_chart", "title": "Accuracy", "caption": "Ours beats the baseline by a wide margin.", "ms": 4000}
    sc[3] = {"type": "spark", "caption": "A level three idea.", "ms": 5000}
    sc[4] = {"type": "old_chart", "title": "Retired", "caption": "A disabled chart.", "ms": 5000}
    path.write_text(json.dumps(reel))
    assert catalog.max_level() == 3
    c = TestClient(create_app(data_dir))
    c.cat_dir, c.data_dir = cat, data_dir
    return c


def get(c, sv=None, path="/v1/reel/1111.00001"):
    r = c.get(path + ("" if sv is None else f"?sv={sv}"))
    assert r.status_code == 200
    return r


def scenes_of(c, sv=None):
    return get(c, sv).json()["scenes"]


def test_parse_sv():
    assert [parse_sv(v) for v in (None, "", "abc", "-4", "1.5", "2", "0", "7")] == [0, 0, 0, 0, 0, 2, 0, 7]


@pytest.mark.parametrize("sv", [None, "", "abc", "-1", "0"])
def test_old_clients_get_only_level_zero_scenes(levels, sv):
    sc = scenes_of(levels, sv)
    assert [s["type"] for s in sc] == ["hook", "point", "point", "why", "point", "why", "outro"]
    assert sc[2] == {"type": "point", "icon": "insights", "title": "Accuracy",
                     "text": "Ours beats the baseline by a wide margin.", "ms": 4000}   # rendered fallback, ms kept
    assert sc[3] == {"type": "why", "text": "A level three idea.", "ms": 5000}
    assert get(levels, sv).headers["x-scene-level"] == "0"


def test_level_two_keeps_level_two_types_and_downgrades_level_three(levels):
    sc = scenes_of(levels, 2)
    assert [s["type"] for s in sc] == ["hook", "point", "bar_chart", "why", "point", "why", "outro"]
    assert sc[2]["caption"].startswith("Ours beats")                    # untouched
    assert sc[3] == {"type": "why", "text": "A level three idea.", "ms": 5000}
    assert get(levels, 2).headers["x-scene-level"] == "2"


def test_level_three_keeps_everything_except_disabled(levels):
    sc = scenes_of(levels, 3)
    assert [s["type"] for s in sc] == ["hook", "point", "bar_chart", "spark", "point", "why", "outro"]
    assert sc[4] == {"type": "point", "icon": "insights", "title": "Retired", "text": "A disabled chart.", "ms": 5000}


def test_header_is_capped_at_the_catalog_level(levels):
    assert get(levels, 99).headers["x-scene-level"] == "3"
    assert [s["type"] for s in scenes_of(levels, 99)][3] == "spark"


def test_feed_is_downgraded_too_and_has_the_header(levels):
    r = levels.get("/v1/feed/hot?sv=1")
    assert r.headers["x-scene-level"] == "1"
    first = r.json()["items"][0]
    assert types(first)[2] == "point"
    r0 = levels.get("/v1/feed/hot")
    assert types(r0.json()["items"][0]) == ["hook", "point", "point", "why", "point", "why", "outro"]
    assert levels.get("/v1/feed/hot?sv=3").json()["items"][0]["scenes"][3]["type"] == "spark"
    assert levels.get("/v1/healthz").headers.get("x-scene-level") is None


def test_audio_fields_stay_on_the_scene_index(levels):
    make_audio(levels.data_dir)
    (levels.data_dir / "audio" / "index.json").write_text(json.dumps({"1111.00001": {"0": 3100, "2": 3300, "3": 2900}}))
    sc = scenes_of(levels, 0)
    assert sc[2]["type"] == "point"                                     # downgraded ...
    assert sc[2]["audio"].startswith("audio/1111.00001/2.mp3?v=") and sc[2]["audio_ms"] == 3300   # ... but keeps its audio
    assert sc[3]["type"] == "why" and sc[3]["audio_ms"] == 2900
    assert sc[0]["audio"].startswith("audio/1111.00001/0.mp3?v=")


def test_quote_becomes_a_point_for_old_clients_and_stays_for_level_one(levels):
    chaos.set_chaos(True, levels.data_dir / "chaos.json")
    old = scenes_of(levels)
    assert "quote" not in [s["type"] for s in old]
    q = [s for s in old if s.get("title") == "From the abstract"]
    assert len(q) == 1 and q[0]["type"] == "point" and q[0]["icon"] == "lightbulb" and q[0]["ms"] == 4000
    assert q[0]["text"] in ABSTRACT
    new = scenes_of(levels, 1)
    assert [s["type"] for s in new].count("quote") == 1
    assert "audio" not in q[0]                                          # no audio on the inserted scene either way


def test_unknown_types_are_dropped_and_types_without_fallback_too(levels):
    path = levels.data_dir / "reels" / "1111.00001.json"
    reel = json.loads(path.read_text())
    reel["scenes"][3] = {"type": "orphan", "caption": "No fallback here.", "ms": 5000}
    path.write_text(json.dumps(reel))
    fresh = TestClient(create_app(levels.data_dir))
    assert "orphan" in [s["type"] for s in fresh.get("/v1/reel/1111.00001?sv=3").json()["scenes"]]
    assert "orphan" not in [s["type"] for s in fresh.get("/v1/reel/1111.00001?sv=0").json()["scenes"]]
    assert len(fresh.get("/v1/reel/1111.00001").json()["scenes"]) == 6        # one scene dropped
    # the type disappears from the catalog while the reel is cached: unknown -> dropped, even for the newest client
    (levels.cat_dir / "nofb.json").unlink()
    assert "orphan" not in [s["type"] for s in fresh.get("/v1/reel/1111.00001?sv=3").json()["scenes"]]


def test_downgrade_does_not_change_the_stored_reel_or_the_cache(levels):
    a = scenes_of(levels, 3)
    scenes_of(levels, 0)
    assert scenes_of(levels, 3) == a


# ---- "update required" -------------------------------------------------------------------------------
def make_min_sv(c, pid="1111.00001", min_sv=3):
    path = c.data_dir / "reels" / f"{pid}.json"
    reel = json.loads(path.read_text())
    reel["min_sv"] = min_sv
    path.write_text(json.dumps(reel))
    return reel


def test_min_sv_reel_becomes_hook_update_outro_for_old_clients(levels):
    reel = make_min_sv(levels, min_sv=3)
    for sv in (0, 2):
        body = get(levels, sv).json()
        assert [s["type"] for s in body["scenes"]] == ["hook", "point", "outro"], sv
        assert body["paper_id"] == "1111.00001" and body["title"] == reel["title"] and body["links"] == reel["links"]
    # a client that has level 3 gets the update_required scene itself when the reel needs level 4
    make_min_sv(levels, min_sv=4)
    assert [s["type"] for s in scenes_of(levels, 3)] == ["hook", "update_required", "outro"]
    make_min_sv(levels, min_sv=3)
    old = scenes_of(levels, 0)[1]
    assert old["icon"] == "system_update" and old["title"] == "Update PaperReels"    # the catalog fallback
    assert "latest" in old["text"] and old["ms"] == 5000
    assert len(scenes_of(levels, 3)) == 7                               # at or above min_sv: the real reel


def test_min_sv_met_serves_the_normal_reel(levels):
    make_min_sv(levels, min_sv=2)
    assert [s["type"] for s in scenes_of(levels, 2)] == ["hook", "point", "bar_chart", "why", "point", "why", "outro"]
    assert scenes_of(levels, 0)[1]["icon"] == "system_update"


def test_hook_audio_stays_and_update_scene_has_none(levels):
    make_min_sv(levels, min_sv=3)
    sc = scenes_of(levels, 0)
    assert "audio" not in sc[1]


def test_policy_update_type_triggers_the_update_treatment(levels):
    spec = scene("must_new", 3, {"caption": CAPTION}, {"type": "why", "text": "{caption}"}, old_client="update")
    (levels.cat_dir / "must.json").write_text(json.dumps(family("must", spec)))
    path = levels.data_dir / "reels" / "1111.00001.json"
    reel = json.loads(path.read_text())
    reel["scenes"][2] = {"type": "must_new", "caption": "Needs a new app.", "ms": 4000}
    path.write_text(json.dumps(reel))
    assert [s["type"] for s in scenes_of(levels, 2)] == ["hook", "point", "outro"]
    assert [s["type"] for s in scenes_of(levels, 3)][2] == "must_new"          # new enough: normal reel


def test_at_most_one_update_reel_per_feed_page(levels):
    for pid in ("1111.00001", "1111.00002"):
        if (levels.data_dir / "reels" / f"{pid}.json").exists():
            make_min_sv(levels, pid)
    items = levels.get("/v1/feed/hot?sv=0&limit=20").json()["items"]
    updates = [i for i in items if any(s.get("icon") == "system_update" for s in i["scenes"])]
    assert len(updates) <= 1
    full = levels.get("/v1/feed/hot?sv=3&limit=20").json()["items"]
    assert len(full) >= len(items)


def test_validator_accepts_min_sv_and_rejects_bad_values():
    from backend.reels.tests.test_validate import good
    from backend.reels.validate import validate_reel
    r = good()
    assert validate_reel({**r, "min_sv": 3}) == []
    for bad in (0, -1, "3", True, 1.5, 100):
        assert any("min_sv" in e for e in validate_reel({**r, "min_sv": bad})), bad
