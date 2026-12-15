"""The ten languages: ?lang=, translated reels in reels/<lang>/, clips in audio/<lang>/, English fallback."""
import json

import pytest
from fastapi.testclient import TestClient

from backend import i18n
from backend.api import voice
from backend.api.app import create_app
from backend.api.tests.test_api import data_dir  # noqa: F401  (fixture)

EN, ES = "1111.00001", "1111.00002"


def translate(reel: dict, lang: str) -> dict:
    """A stand-in translation: same structure and numbers, the language marked on the hook (kept short so every
    language's length limit still holds)."""
    scenes = [dict(s) for s in reel["scenes"]]
    scenes[0]["text"] = f"[{lang}] " + scenes[0]["text"][:30]
    return {**reel, "lang": lang, "scenes": scenes}


def write_translation(data_dir, pid, lang):
    reel = json.loads((data_dir / "reels" / f"{pid}.json").read_text())
    (data_dir / "reels" / lang).mkdir(exist_ok=True)
    tr = translate(reel, lang)
    (data_dir / "reels" / lang / f"{pid}.json").write_text(json.dumps(tr, ensure_ascii=False))
    return tr


def voice_all(data_dir, pid, lang="en", vname="af_heart"):
    """Clip files + index + hashes (+ voice.txt for a translation) for every spoken scene of `pid` in `lang`."""
    root = data_dir / "audio" if lang == "en" else data_dir / "audio" / lang
    path = data_dir / "reels" / (f"{pid}.json" if lang == "en" else f"{lang}/{pid}.json")
    reel = json.loads(path.read_text())
    d = root / pid
    d.mkdir(parents=True, exist_ok=True)
    idx_path = root / "index.json"
    index = json.loads(idx_path.read_text()) if idx_path.exists() else {}
    entry, hashes = {}, {}
    for i, s in enumerate(reel["scenes"]):
        text = voice.speakable(s, lang)
        if text:
            (d / f"{i}.mp3").write_bytes(b"ID3fake")
            entry[str(i)] = 3000 + i
            hashes[str(i)] = voice.text_hash(text, vname, lang)
    index[pid] = entry
    idx_path.write_text(json.dumps(index))
    (d / "hashes.json").write_text(json.dumps(hashes))
    if lang != "en":
        (root / "voice.txt").write_text(vname)


@pytest.fixture
def client(data_dir):  # noqa: F811
    return TestClient(create_app(data_dir))


def test_parse_lang():
    assert i18n.parse_lang(None) == "en"
    assert i18n.parse_lang("pt-BR") == "pt"
    assert i18n.parse_lang("zh_Hans") == "zh"
    assert i18n.parse_lang("AR") == "ar"
    assert i18n.parse_lang("xx") == "en"
    assert i18n.parse_lang(["es"]) == "en"


def test_no_lang_is_byte_for_byte_the_english_answer(client, data_dir):
    voice_all(data_dir, EN)
    write_translation(data_dir, EN, "es")
    voice_all(data_dir, EN, "es", "ef_dora")
    a = client.get(f"/v1/reel/{EN}").json()
    b = client.get(f"/v1/reel/{EN}?lang=en").json()
    assert a == b and a["lang"] == "en"
    assert all("[es]" not in json.dumps(s) for s in a["scenes"])


def test_translated_reel_is_served_with_its_own_clips(client, data_dir):
    voice_all(data_dir, EN)
    write_translation(data_dir, EN, "es")
    voice_all(data_dir, EN, "es", "ef_dora")
    r = client.get(f"/v1/reel/{EN}?lang=es").json()
    assert r["lang"] == "es"
    assert r["scenes"][0]["text"].startswith("[es]")
    assert all(s["audio"].startswith(f"audio/es/{EN}/") for s in r["scenes"] if "audio" in s)
    assert r["notice"] == f"{i18n.AI_MADE['es']} {i18n.PREPRINT['es']}"
    clip = r["scenes"][0]["audio"].split("?")[0]
    assert client.get(f"/v1/{clip}").status_code == 200


def test_unvoiced_translation_falls_back_to_english(client, data_dir):
    voice_all(data_dir, EN)
    write_translation(data_dir, EN, "fr")              # no French clips yet
    r = client.get(f"/v1/reel/{EN}?lang=fr").json()
    assert r["lang"] == "en"                            # the app shows an EN badge
    assert r["notice"] == f"{i18n.AI_MADE['fr']} {i18n.PREPRINT['fr']}"     # chrome follows the reader's language


def test_translation_with_a_stale_or_wrong_voice_is_not_complete(client, data_dir):
    voice_all(data_dir, EN)
    write_translation(data_dir, EN, "de")
    voice_all(data_dir, EN, "de", "voice_a")
    (data_dir / "audio" / "de" / "voice.txt").write_text("voice_b")   # job switched voice: old clips are stale
    assert client.get(f"/v1/reel/{EN}?lang=de").json()["lang"] == "en"


def test_feed_lists_the_language_first_then_english(client, data_dir):
    voice_all(data_dir, EN)
    voice_all(data_dir, ES)
    write_translation(data_dir, ES, "ar")              # only the SECOND paper is translated
    voice_all(data_dir, ES, "ar", "ar_voice")
    items = client.get("/v1/feed/hot?lang=ar").json()["items"]
    assert [(i["paper_id"], i["lang"]) for i in items] == [(ES, "ar"), (EN, "en")]
    en = client.get("/v1/feed/hot").json()["items"]
    assert [(i["paper_id"], i["lang"]) for i in en] == [(EN, "en"), (ES, "en")]


def test_a_translation_that_drifted_from_its_source_is_never_served(client, data_dir):
    voice_all(data_dir, EN)
    tr = write_translation(data_dir, EN, "fr")
    tr["scenes"][1], tr["scenes"][2] = tr["scenes"][2], tr["scenes"][1]   # scene order no longer matches English
    (data_dir / "reels" / "fr" / f"{EN}.json").write_text(json.dumps(tr, ensure_ascii=False))
    voice_all(data_dir, EN, "fr", "ff_siwis")
    assert client.get(f"/v1/reel/{EN}?lang=fr").json()["lang"] == "en"


def test_a_file_in_the_wrong_language_folder_is_ignored(client, data_dir):
    voice_all(data_dir, EN)
    tr = write_translation(data_dir, EN, "it")
    (data_dir / "reels" / "pt").mkdir()
    (data_dir / "reels" / "pt" / f"{EN}.json").write_text(json.dumps(tr, ensure_ascii=False))  # says "it"
    voice_all(data_dir, EN, "pt", "pf_dora")
    assert client.get(f"/v1/reel/{EN}?lang=pt").json()["lang"] == "en"


def test_languages_endpoint(client, data_dir):
    voice_all(data_dir, EN)
    write_translation(data_dir, EN, "hi")
    voice_all(data_dir, EN, "hi", "hf_alpha")
    write_translation(data_dir, ES, "hi")              # translated, not voiced
    rows = {x["code"]: x for x in client.get("/v1/languages").json()}
    assert list(rows) == list(i18n.LANGUAGES)
    assert rows["ar"]["rtl"] is True and rows["en"]["rtl"] is False
    assert rows["hi"]["reels"] == 2 and rows["hi"]["voiced"] == 1
    assert rows["zh"]["reels"] == 0


def test_audio_lang_route_rejects_unknown_languages(client, data_dir):
    voice_all(data_dir, EN)
    assert client.get(f"/v1/audio/xx/{EN}/0.mp3").status_code == 404
    assert client.get(f"/v1/audio/en/{EN}/0.mp3").status_code == 404   # English has no language folder
    assert client.get(f"/v1/audio/es/{'a' * 300}/0.mp3").status_code == 404


def test_english_hash_formula_unchanged():
    # existing English clips were made with sha1("af_heart|" + text): they must stay valid
    import hashlib
    t = "A 3x faster model, ~40% less"
    assert voice.text_hash(t) == hashlib.sha1(("af_heart|" + voice.for_tts(t)).encode()).hexdigest()[:12]
    assert voice.text_hash(t, "af_heart", "es") != voice.text_hash(t)


def test_numbers_normalise_across_languages():
    assert i18n.numbers("98.5% of 1,204 runs") == [98.5, 1204.0]
    assert i18n.numbers("98,5 % de 1.204 essais") == [98.5, 1204.0]
    assert i18n.numbers("1 204 runs, −3") == [1204.0, -3.0]
    assert sorted(i18n.numbers("GPT-4 は 3.4 倍")) == [3.4, 4.0]
    assert i18n.numbers("و71 مريضًا بـ3 طرق") == [71.0, 3.0]       # Arabic prefix letters before digits
    assert i18n.numbers("第3组") == [3.0]
    assert i18n.numbers("GPT4 on x86") == []                      # digits inside Latin names are names


def test_notices_per_source_and_language():
    assert i18n.notice("arxiv", False, "ar") == f"{i18n.AI_MADE['ar']} {i18n.PREPRINT['ar']}"
    assert i18n.notice("medrxiv", False, "de") == f"{i18n.AI_MADE['de']} {i18n.PREPRINT['de']} {i18n.NOT_MEDICAL['de']}"
    assert i18n.notice("openalex", True, "ja") == f"{i18n.AI_MADE['ja']} {i18n.NOT_MEDICAL['ja']}"
    assert i18n.notice("openalex", False, "ja") == i18n.AI_MADE["ja"]
    assert i18n.notice("arxiv", False, "xx") == "AI summary and voice. Preprint, not peer reviewed."


def test_every_language_says_the_reel_is_ai_made():
    for table in (i18n.AI_MADE, i18n.PREPRINT, i18n.NOT_MEDICAL):
        assert set(table) == set(i18n.LANGUAGES) and all(v.strip() for v in table.values())
    assert all(any(w in v for w in ("AI", "IA", "KI", "الذكاء الاصطناعي")) for v in i18n.AI_MADE.values())


def test_cjk_limits_shrink_prose_but_never_short_number_fields():
    assert i18n.max_len(120, "ja") == 72          # prose: 0.6x
    assert i18n.max_len(10, "ja") == 10           # a value like "33.5-46.5%" keeps its full limit
    assert i18n.max_len(16, "zh") == 16
    assert i18n.max_len(17, "zh") == 11
    assert i18n.max_len(10, "de") == 13           # the longer languages still grow
    assert i18n.max_len(None, "ja") is None
