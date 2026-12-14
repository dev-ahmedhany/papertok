"""The scene catalog: loader, field kinds, caption rule, fallback templates, and the real catalog/ files."""
import json
import shutil

import pytest

from backend.reels import catalog
from backend.reels.catalog import (CatalogError, downgrade_scenes, load_catalog, render_fallback, render_template,
                                   truncate)
from backend.reels.tests.test_validate import good
from backend.reels.validate import SCENE_FIELDS, check_catalog, validate_reel, validate_scene

T = lambda mx, **kw: {"kind": "text", "max": mx, **kw}
CAP = T(120)


def sc(t, level, fields, fallback=None, **kw):
    return {"type": t, "level": level, "summary": "s", "use_when": "u", "fields": fields, "fallback": fallback, **kw}


def write(dirpath, name, *scenes):
    (dirpath / f"{name}.json").write_text(json.dumps({"family": name, "scenes": list(scenes)}))


@pytest.fixture
def cat_dir(tmp_path, monkeypatch):
    d = tmp_path / "scenes"
    d.mkdir()
    shutil.copy(catalog.SCENES_DIR / "core.json", d / "core.json")
    monkeypatch.setattr(catalog, "SCENES_DIR", d)
    return d


# ---- the real catalog ------------------------------------------------------------------------------
def test_real_catalog_is_consistent_and_has_the_eight_core_types():
    assert check_catalog() == []
    cat = load_catalog()
    levels = {t: d["level"] for t, d in cat.items() if d["family"] == "core"}
    assert levels == {"hook": 0, "point": 0, "stat": 0, "compare": 0, "steps": 0, "why": 0, "outro": 0, "quote": 1}


def test_scene_fields_is_built_from_the_catalog():
    assert SCENE_FIELDS["hook"] == {"text": 90}
    assert SCENE_FIELDS["point"] == {"icon": None, "title": 28, "text": 120}
    assert SCENE_FIELDS["quote"] == {"text": 120, "by": 60}


def test_every_scene_type_in_the_catalog_has_a_valid_sample():
    for t in load_catalog():
        s = json.loads((catalog.SAMPLES_DIR / f"{t}.json").read_text())
        assert s["type"] == t and validate_scene(s, 0) == [], t


# ---- loader --------------------------------------------------------------------------------------------
def test_duplicate_type_across_families_is_an_error(cat_dir):
    write(cat_dir, "extra", sc("hook", 2, {"caption": CAP}))
    with pytest.raises(CatalogError, match="already defined in family 'core'"):
        load_catalog(cat_dir)


def test_broken_json_and_missing_keys_are_errors(cat_dir):
    (cat_dir / "bad.json").write_text("{nope")
    with pytest.raises(CatalogError, match="bad.json"):
        load_catalog(cat_dir)
    (cat_dir / "bad.json").write_text(json.dumps({"family": "bad", "scenes": [{"type": "x"}]}))
    with pytest.raises(CatalogError, match="needs type, level and fields"):
        load_catalog(cat_dir)


def test_get_catalog_picks_up_new_families_and_survives_a_broken_edit(cat_dir):
    assert "bar" not in catalog.get_catalog()
    write(cat_dir, "charts", sc("bar", 2, {"caption": CAP}, {"type": "why", "text": "{caption}"}))
    assert "bar" in catalog.get_catalog()
    (cat_dir / "charts.json").write_text("{broken")
    assert "bar" in catalog.get_catalog()                      # last good catalog keeps serving
    (cat_dir / "charts.json").unlink()
    assert "bar" not in catalog.get_catalog()


# ---- field kinds ------------------------------------------------------------------------------------------
KINDS_SCENE = sc("kinds", 2, {
    "caption": CAP,
    "n": {"kind": "number"}, "i": {"kind": "int"}, "flag": {"kind": "bool", "optional": True},
    "mode": {"kind": "enum", "values": ["a", "b"]}, "icon": {"kind": "icon"}, "face": {"kind": "emoji"},
    "ref": {"kind": "paper_id", "optional": True},
    "bars": {"kind": "list", "min": 2, "max": 3, "item": {"label": T(6), "value": {"kind": "number"},
                                                         "highlight": {"kind": "bool", "optional": True}}},
    "tags": {"kind": "list", "min": 1, "max": 2, "item": T(5)},
}, {"type": "why", "text": "{caption}"})


def kinds_ok():
    return {"type": "kinds", "caption": "Fine.", "n": 1.5, "i": 3, "mode": "a", "icon": "bolt", "face": "🧠",
            "bars": [{"label": "A", "value": 1}, {"label": "B", "value": 2.5, "highlight": True}], "tags": ["x"], "ms": 4000}


def errors(cat_dir, mutate):
    write(cat_dir, "kinds", KINDS_SCENE)
    s = kinds_ok()
    mutate(s)
    return validate_scene(s, 0)


def test_every_field_kind_accepts_good_values(cat_dir):
    assert errors(cat_dir, lambda s: None) == []
    assert errors(cat_dir, lambda s: s.update(flag=False, ref="2612.12474")) == []


@pytest.mark.parametrize("change, text", [
    (lambda s: s.update(n="1"), "must be a number"),
    (lambda s: s.update(n=True), "must be a number"),
    (lambda s: s.update(n=float("inf")), "must be a number"),
    (lambda s: s.update(i=1.5), "must be an int"),
    (lambda s: s.update(i=True), "must be an int"),
    (lambda s: s.update(flag="yes"), "true or false"),
    (lambda s: s.update(mode="c"), "not in ['a', 'b']"),
    (lambda s: s.update(icon="banana"), "icon list"),
    (lambda s: s.update(face="ab"), "one emoji"),
    (lambda s: s.update(ref="nope"), "paper id"),
    (lambda s: s.update(bars=[{"label": "A", "value": 1}]), "list of 2-3 items"),
    (lambda s: s.update(bars=[{"label": "A", "value": 1}] * 4), "list of 2-3 items"),
    (lambda s: s["bars"][0].update(label="toolongx"), "max 6"),
    (lambda s: s["bars"][1].update(extra=1), "unexpected field 'extra'"),
    (lambda s: s["bars"][1].pop("value"), "missing field 'value'"),
    (lambda s: s.update(tags=["toolong"]), "max 5"),
    (lambda s: s.update(tags=[]), "list of 1-2 strings"),
    (lambda s: s.update(caption="**bold**"), "markdown"),
    (lambda s: s.pop("mode"), "missing field 'mode'"),
    (lambda s: s.update(surprise=1), "unexpected field 'surprise'"),
    (lambda s: s.update(ms=9999), "2500..7000"),
])
def test_bad_values_are_reported(cat_dir, change, text):
    assert any(text in e for e in errors(cat_dir, change))


def test_new_types_validate_inside_a_whole_reel(cat_dir):
    write(cat_dir, "charts", sc("bar", 2, {"caption": CAP}, {"type": "why", "text": "{caption}"}))
    r = good()
    r["scenes"][2] = {"type": "bar", "caption": "Ours wins.", "ms": 4000}
    assert validate_reel(r) == []
    r["scenes"][2]["caption"] = 5
    assert validate_reel(r)


# ---- check_catalog catches bad definitions -------------------------------------------------------------------
def with_sample(tmp_path, definition, sample):
    sdir = tmp_path / "samples"
    sdir.mkdir(exist_ok=True)
    for t in ("hook", "point", "stat", "compare", "steps", "why", "outro", "quote"):
        shutil.copy(catalog.SAMPLES_DIR / f"{t}.json", sdir / f"{t}.json")
    if sample is not None:
        (sdir / f"{definition['type']}.json").write_text(json.dumps(sample))
    return sdir


def problems(cat_dir, tmp_path, definition, sample="ok"):
    write(cat_dir, "new", definition)
    if sample == "ok":
        sample = {"type": definition["type"], "caption": "A caption.", "ms": 4000}
    return check_catalog(load_catalog(cat_dir), with_sample(tmp_path, definition, sample))


FB = {"type": "why", "text": "{caption}"}


def test_check_catalog_accepts_a_good_new_type(cat_dir, tmp_path):
    assert problems(cat_dir, tmp_path, sc("neat", 2, {"caption": CAP}, FB)) == []


def test_level_two_needs_a_required_caption_of_at_most_120(cat_dir, tmp_path):
    for fields in ({}, {"caption": T(121)}, {"caption": T(100, optional=True)}, {"caption": {"kind": "number"}}):
        p = problems(cat_dir, tmp_path, sc("neat", 2, fields, FB), {"type": "neat", "ms": 4000})
        assert any("needs a required text field 'caption'" in e for e in p), fields
    # level 0/1 need none
    assert problems(cat_dir, tmp_path, sc("neat", 1, {"text": T(10)}, {"type": "why", "text": "{text}"}),
                    {"type": "neat", "text": "hi", "ms": 4000}) == []


def test_fallback_rules(cat_dir, tmp_path):
    assert any("needs a fallback" in e for e in problems(cat_dir, tmp_path, sc("neat", 2, {"caption": CAP}, None)))
    assert any("strictly lower level" in e for e in problems(cat_dir, tmp_path, sc("neat", 2, {"caption": CAP}, {"type": "nope"})))
    # a fallback may be ANY lower-level type (quote is level 1), but never the same or a higher level
    assert problems(cat_dir, tmp_path, sc("neat", 2, {"caption": CAP}, {"type": "quote", "text": "{caption}", "by": "x"})) == []
    assert any("strictly lower level" in e for e in problems(cat_dir, tmp_path, sc("neat", 1, {"caption": CAP}, {"type": "quote", "text": "{caption}", "by": "x"})))
    # a template that renders an invalid level-0 scene (empty text) is caught
    bad = problems(cat_dir, tmp_path, sc("neat", 2, {"caption": CAP}, {"type": "why", "text": "{missing}"}))
    assert any("fallback of neat" in e and "non-empty string" in e for e in bad)
    # a default rescues an empty field
    assert problems(cat_dir, tmp_path, sc("neat", 2, {"caption": CAP}, {"type": "why", "text": "{missing|Read on}"})) == []


def test_samples_are_required_and_must_be_valid(cat_dir, tmp_path):
    d = sc("neat", 2, {"caption": CAP}, FB)
    assert any("missing or unreadable sample" in e for e in problems(cat_dir, tmp_path, d, sample=None))
    assert any("sample neat" in e for e in problems(cat_dir, tmp_path, d, {"type": "neat", "ms": 4000}))


def test_bad_definitions_are_reported(cat_dir, tmp_path):
    p = problems(cat_dir, tmp_path, sc("Bad-Name", 0, {"x": {"kind": "wat"}, "t": {"kind": "text"}, "l": {"kind": "list"},
                                                       "e": {"kind": "enum"}}), None)
    joined = " | ".join(p)
    for text in ("snake_case", "unknown kind 'wat'", "text needs max", "list needs item", "enum needs values"):
        assert text in joined


# ---- fallback templates ----------------------------------------------------------------------------------------
def test_template_substitution():
    scene = {"title": "Hi", "empty": "  ", "bars": [{"label": "A", "value": 3}], "items": ["one", "two"], "n": 4.5, "flag": True}
    assert render_template("{title}!", scene) == "Hi!"
    assert render_template("{empty|none}", scene) == "none" and render_template("{empty}", scene) == ""
    assert render_template("{missing|dflt} / {title}", scene) == "dflt / Hi"
    assert render_template("{bars.0.label}={bars.0.value}", scene) == "A=3"
    assert render_template("{items.1} {items.5|x} {bars.0.nope}", scene) == "two x"
    assert render_template("{n}{flag}", scene) == "4.5"          # bools and objects never render
    assert render_template("{bars}", scene) == ""


def test_truncate_at_a_word_boundary_with_an_ellipsis():
    assert truncate("short", 10) == "short" and truncate("anything", None) == "anything"
    out = truncate("The quick brown fox jumps over the lazy dog", 20)
    assert out == "The quick brown…" and len(out) <= 20
    assert truncate("x" * 50, 10) == "x" * 9 + "…"
    assert len(truncate("word " * 40, 28)) <= 28


def test_fallback_is_truncated_to_the_target_field(cat_dir):
    write(cat_dir, "new", sc("long", 2, {"caption": CAP, "title": T(80)},
                             {"type": "point", "icon": "insights", "title": "{title}", "text": "{caption}"}))
    out = render_fallback({"type": "long", "title": "A very long title that cannot fit in twenty-eight characters",
                           "caption": "Short caption.", "ms": 3333})
    assert len(out["title"]) <= 28 and out["title"].endswith("…") and out["ms"] == 3333
    assert out["type"] == "point" and out["icon"] == "insights"


def test_list_fallback_for_steps(cat_dir):
    write(cat_dir, "new", sc("flow", 2, {"caption": CAP, "a": T(40), "b": T(40)},
                             {"type": "steps", "title": "Flow", "items": ["{a}", "{b|Then done}"]}))
    out = render_fallback({"type": "flow", "caption": "c", "a": "First step is much too long for it", "b": "", "ms": 4000})
    assert out["items"] == ["First step is much too…", "Then done"] and all(len(i) <= 24 for i in out["items"])
    assert validate_scene(out, 0) == []


def test_downgrade_scenes_rules(cat_dir):
    write(cat_dir, "new", sc("fancy", 2, {"caption": CAP}, FB),
          sc("off", 1, {"caption": CAP}, FB, disabled=True), sc("nofb", 2, {"caption": CAP}, None))
    hook = {"type": "hook", "text": "h", "ms": 3500}
    fancy = {"type": "fancy", "caption": "c", "ms": 4000, "audio": "audio/1/1.mp3", "audio_ms": 5}
    scenes = [hook, fancy, {"type": "off", "caption": "o", "ms": 4000}, {"type": "nofb", "caption": "n", "ms": 4000},
              {"type": "alien", "ms": 4000}]
    assert downgrade_scenes(scenes, 2) == [hook, fancy, {"type": "why", "text": "o", "ms": 4000}, scenes[3]]
    assert downgrade_scenes(scenes, 1) == [hook, {"type": "why", "text": "c", "ms": 4000, "audio": "audio/1/1.mp3", "audio_ms": 5},
                                            {"type": "why", "text": "o", "ms": 4000}]
    assert downgrade_scenes(scenes, 0)[0] == hook
    assert downgrade_scenes([hook], 0) == [hook] and scenes[1] == fancy       # input is not modified


def test_list_fallback_drops_items_whose_template_renders_empty(cat_dir):
    write(cat_dir, "new", sc("flow2", 2, {"caption": CAP, "items": {"kind": "list", "min": 2, "max": 4, "item": T(20)}},
                             {"type": "steps", "title": "Flow", "items": ["{items.0}", "{items.1}", "{items.2}", "{items.3}"]}))
    out = render_fallback({"type": "flow2", "caption": "c", "items": ["a", "b"], "ms": 4000})
    assert out["items"] == ["a", "b"] and validate_scene(out, 0) == []


# ---- chained fallbacks (level 3 -> bar (2) -> stat (0)) ----------------------------------------------
def chain_catalog(cat_dir):
    write(cat_dir, "chain",
          sc("bar", 2, {"caption": CAP, "value": {"kind": "number"}},
             {"type": "stat", "value": "{value}", "label": "{caption}"}),
          sc("newbar", 3, {"caption": CAP, "value": {"kind": "number"}},
             {"type": "bar", "caption": "{caption}", "value": "{value}"}))


def test_chained_fallback_serves_the_right_type_per_level(cat_dir):
    write(cat_dir, "chain",
          sc("bar", 2, {"caption": CAP, "n": {"kind": "text", "max": 10}},
             {"type": "stat", "number": "{n}", "label": "{caption}"}),
          sc("newbar", 3, {"caption": CAP, "n": {"kind": "text", "max": 10}},
             {"type": "bar", "caption": "{caption}", "n": "{n}"}))
    s = {"type": "newbar", "caption": "cap", "n": "42", "ms": 5000, "audio": "audio/1/2.mp3", "audio_ms": 9}
    got = {sv: downgrade_scenes([s], sv)[0] for sv in (3, 2, 0)}
    assert got[3] == s
    assert got[2] == {"type": "bar", "caption": "cap", "n": "42", "ms": 5000, "audio": "audio/1/2.mp3", "audio_ms": 9}
    assert got[0]["type"] == "stat" and got[0]["label"] == "cap" and got[0]["number"] == "42"
    assert got[0]["audio"] == "audio/1/2.mp3" and got[0]["ms"] == 5000
    assert downgrade_scenes([s], 1)[0]["type"] == "stat"        # level 1 client: bar is level 2, so one more hop


def test_chain_drops_when_a_link_has_no_fallback_and_caps_hops(cat_dir):
    defs = [sc("t0", 0, {"caption": CAP}, None)]
    for i in range(1, 8):                                       # t1 -> t0, t2 -> t1, ... a chain of 7 hops
        defs.append(sc(f"t{i}", i, {"caption": CAP}, {"type": f"t{i-1}", "caption": "{caption}"}))
    write(cat_dir, "long", *defs)
    s = lambda t: {"type": t, "caption": "c", "ms": 4000}
    assert downgrade_scenes([s("t5")], 0)[0]["type"] == "t0"    # 5 hops: allowed
    assert downgrade_scenes([s("t6")], 0) == []                 # 6 hops: over the cap, dropped
    assert downgrade_scenes([s("t3")], 1)[0]["type"] == "t1"


def test_check_catalog_validates_chains(cat_dir, tmp_path):
    bar = sc("bar", 2, {"caption": CAP}, {"type": "why", "text": "{caption}"})
    nb = lambda fb: sc("newbar", 3, {"caption": CAP}, fb)
    ok = {"type": "bar", "caption": "{caption}"}
    def run(*defs, samples=None):
        write(cat_dir, "chain", *defs)
        sd = tmp_path / "s"
        shutil.rmtree(sd, ignore_errors=True)
        shutil.copytree(catalog.SAMPLES_DIR, sd)
        for d in defs:
            (sd / f"{d['type']}.json").write_text(json.dumps({"type": d["type"], "caption": "cap", "ms": 4000}))
        return check_catalog(load_catalog(cat_dir), sd)
    assert run(bar, nb(ok)) == []
    assert any("strictly lower level" in e for e in run(bar, nb({"type": "newbar", "caption": "{caption}"})))   # self
    assert any("strictly lower level" in e for e in run(bar, nb({"type": "bar2", "caption": "x"})))
    # a mid-chain template that renders an invalid scene is reported against the chain
    bad = sc("bar", 2, {"caption": CAP}, {"type": "why", "text": "{missing}"})
    assert any("fallback of bar" in e for e in run(bad, nb(ok)))
    # cycle: a (level 3) -> b (level 2) -> a is impossible by the level rule; equal levels are rejected
    a = sc("a", 2, {"caption": CAP}, {"type": "b", "caption": "{caption}"})
    b = sc("b", 2, {"caption": CAP}, {"type": "a", "caption": "{caption}"})
    assert any("strictly lower level" in e for e in run(a, b))
    # a level-1+ type with no fallback cannot end the chain at level 0
    assert any("needs a fallback" in e for e in run(sc("bar", 2, {"caption": CAP}, None), nb(ok)))


def test_real_catalog_chains_all_end_at_level_0():
    cat = load_catalog()
    for t, d in cat.items():
        cur, hops = {"type": t}, 0
        while cat[cur["type"]]["level"] > 0:
            fb = cat[cur["type"]]["fallback"]["type"]
            assert cat[fb]["level"] < cat[cur["type"]]["level"], t
            cur, hops = {"type": fb}, hops + 1
            assert hops <= catalog.MAX_HOPS, t
