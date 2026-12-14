"""app/lib/scenes/catalog.g.dart must match catalog/scenes/*.json. Run: python3 -m pytest tool/tests/test_gen_catalog.py"""
import json
import os
import shutil
import sys

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", ".."))
import gen_catalog  # noqa: E402
from backend.reels import catalog  # noqa: E402


def test_generated_dart_is_up_to_date():
    expected = gen_catalog.render(catalog.load_catalog())
    actual = gen_catalog.OUT.read_text(encoding="utf-8")
    assert actual == expected, "catalog.g.dart is stale: run  python tool/gen_catalog.py"
    assert gen_catalog.main(["--check"]) == 0


def test_a_catalog_change_makes_it_stale(tmp_path):
    shutil.copy(catalog.SCENES_DIR / "core.json", tmp_path / "core.json")
    (tmp_path / "charts.json").write_text(json.dumps({"family": "charts", "scenes": [{
        "type": "bar_chart", "level": 2, "fields": {"caption": {"kind": "text", "max": 120}, "title": {"kind": "text", "max": 40}}}]}))
    new = gen_catalog.render(catalog.load_catalog(tmp_path))
    assert new != gen_catalog.OUT.read_text(encoding="utf-8")
    assert "const int kSceneLevel = 2;" in new and "'bar_chart': 2," in new
    assert "kCaptionedTypes = {\n  'bar_chart',\n};" in new


def test_content_of_the_current_file():
    text = gen_catalog.OUT.read_text(encoding="utf-8")
    assert text.startswith("// GENERATED")
    assert "'quote': 1," in text and "'hook': 0," in text and f"const int kSceneLevel = {catalog.max_level(catalog.load_catalog())};" in text
    assert "'update_required': 3," in text  # level 3 = first public build 1.0.0+3
