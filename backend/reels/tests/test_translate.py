"""The translation tool: packets of text fields only, put back safely, checked before anything is written."""
import json
from pathlib import Path

import pytest

from backend.reels import translate as T

FIXTURE = Path(__file__).resolve().parents[3] / "fixtures" / "sample-feed.json"


@pytest.fixture
def en():
    reel = json.loads(FIXTURE.read_text())["items"][0]
    reel.pop("feed_rank", None)
    reel.pop("upvotes", None)
    return reel


def fake_translate(texts: dict, tag="ES") -> dict:
    """Stand-in translator: changes the words, keeps every number (and stays short)."""
    out = {}
    for path, text in texts.items():
        nums = " ".join(str(w) for w in text.split() if any(c.isdigit() for c in w))
        out[path] = f"{tag} {nums}".strip() if nums else f"{tag} texto"
    return out


def test_text_fields_are_only_strings_and_cover_every_scene_text(en):
    fields = T.text_fields(en)
    assert fields and all(isinstance(v, str) and v for v in fields.values())
    assert all(p.startswith("scenes[") for p in fields)
    assert "scenes[0].text" in fields                     # the hook
    assert not any(p.endswith((".type", ".ms", ".icon")) for p in fields)


def test_merge_then_check_passes_and_keeps_everything_but_text(en):
    tr = T.merge(en, "es", fake_translate(T.text_fields(en)))
    assert T.check(en, tr, "es") == []
    assert tr["title"] == en["title"] and tr["links"] == en["links"]     # paper title stays original
    assert [s["type"] for s in tr["scenes"]] == [s["type"] for s in en["scenes"]]
    assert [s["ms"] for s in tr["scenes"]] == [s["ms"] for s in en["scenes"]]
    assert tr["lang"] == "es"


def test_a_changed_number_is_rejected(en):
    texts = fake_translate(T.text_fields(en))
    path = next(p for p, t in T.text_fields(en).items() if any(c.isdigit() for c in t))
    texts[path] = "ES 12345"
    errs = T.check(en, T.merge(en, "es", texts), "es")
    assert any("numbers changed" in e for e in errs)


def test_an_untranslated_long_field_is_rejected(en):
    fields = T.text_fields(en)
    texts = fake_translate(fields)
    long_path = max(fields, key=lambda p: len(fields[p]))
    texts[long_path] = fields[long_path]
    assert any("not translated" in e for e in T.check(en, T.merge(en, "es", texts), "es"))


def test_a_missing_field_is_rejected(en):
    texts = fake_translate(T.text_fields(en))
    texts.pop("scenes[0].text")
    tr = T.merge(en, "fr", texts)
    tr["scenes"][0]["text"] = ""
    assert any("empty or missing" in e or "non-empty" in e for e in T.check(en, tr, "fr"))


def test_structure_cannot_change(en):
    tr = T.merge(en, "de", fake_translate(T.text_fields(en)))
    tr["scenes"][1]["ms"] += 100
    assert any("non-text value changed" in e for e in T.check(en, tr, "de"))


def test_japanese_limit_is_tighter(en):
    fields = T.text_fields(en)
    texts = fake_translate(fields, "JA")
    texts["scenes[0].text"] = "あ" * 200
    assert any("chars, max" in e for e in T.check(en, T.merge(en, "ja", texts), "ja"))


def test_apply_writes_only_valid_translations(tmp_path, monkeypatch, en):
    monkeypatch.setattr(T, "DATA", tmp_path)
    monkeypatch.setattr(T, "LOG_DIR", tmp_path / "log")
    (tmp_path / "reels").mkdir()
    good, bad = "1111.00001", "1111.00002"
    for pid in (good, bad):
        links = {"arxiv": f"https://arxiv.org/abs/{pid}", "pdf": f"https://arxiv.org/pdf/{pid}",
                 "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}"}
        (tmp_path / "reels" / f"{pid}.json").write_text(json.dumps({**en, "paper_id": pid, "links": links}))
    out = tmp_path / "p.json"
    T.cmd_packet("it", [good, bad], str(out))
    packet = json.loads(out.read_text())
    assert [i["id"] for i in packet["items"]] == [good, bad] and packet["rules"]
    for item in packet["items"]:
        item["translated"] = fake_translate(item["fields"], "IT")
    path = next(p for p, t in packet["items"][1]["fields"].items() if any(c.isdigit() for c in t))
    packet["items"][1]["translated"][path] = "IT 999999"
    out.write_text(json.dumps(packet))
    assert T.cmd_apply("it", str(out)) == 1                 # one rejected
    assert (tmp_path / "reels" / "it" / f"{good}.json").exists()
    assert not (tmp_path / "reels" / "it" / f"{bad}.json").exists()
    log = (tmp_path / "log" / "it.log").read_text()
    assert f"{good} ok" in log and f"{bad} REJECTED" in log
    # a second packet skips what is done
    T.cmd_packet("it", [good, bad], str(out))
    assert [i["id"] for i in json.loads(out.read_text())["items"]] == [bad]


def test_a_journal_article_cannot_call_itself_a_preprint(en):
    from backend.reels.validate import validate_reel
    reel = {**en, "paper_id": "openalex-W123456789", "links": {"paper": "https://doi.org/10.1/x"}}
    reel["scenes"] = [dict(s) for s in reel["scenes"]]
    reel["scenes"][1] = {"type": "venue", "name": "A trial", "kind": "preprint", "caption": "A randomised trial.",
                         "ms": 4000}
    assert any("not a preprint" in e for e in validate_reel(reel))
    reel["scenes"][1]["kind"] = "peer_reviewed"
    assert not any("not a preprint" in e for e in validate_reel(reel))
