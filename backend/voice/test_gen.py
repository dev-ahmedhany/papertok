"""Tests for the voice job (backend/voice/gen.py). No model and no real synthesis: the synth is faked.

  python -m pytest backend/voice
"""
import json
import os
import shutil
import types

import pytest

from backend.api import voice
from backend.voice import gen

V = "af_heart"
R = lambda *texts: {"paper_id": "x", "scenes": [{"type": "hook", "text": t} for t in texts]}


def hashes_of(r, voice_name=V, lang="en"):
    return {str(i): gen.text_hash(gen.speakable(s, lang), voice_name, lang) for i, s in enumerate(r["scenes"])}


# ---------------------------------------------------------------- planning (English, as before the languages)

def test_new_reel_makes_every_clip():
    jobs, stale, new = gen.plan(R("a", "b"), {}, {}, V)
    assert [i for i, _ in jobs] == [0, 1] and stale == [] and set(new) == {"0", "1"}


def test_unchanged_reel_makes_nothing():
    r = R("a", "b")
    jobs, stale, _ = gen.plan(r, {"0": 1000, "1": 2000}, hashes_of(r), V)
    assert jobs == [] and stale == []


def test_changed_text_is_revoiced_and_only_that_scene():
    old = R("a", "b")
    h = hashes_of(old)
    jobs, stale, new = gen.plan(R("a", "changed"), {"0": 1000, "1": 2000}, h, V)
    assert [i for i, _ in jobs] == [1] and stale == ["1"] and new["0"] == h["0"] and new["1"] != h["1"]


def test_legacy_clip_without_hash_is_trusted_once():
    r = R("a", "b")
    jobs, stale, new = gen.plan(r, {"0": 1000, "1": 2000}, {}, V)
    assert jobs == [] and stale == [] and new == hashes_of(r)


def test_different_voice_is_revoiced():
    r = R("a")
    jobs, _, _ = gen.plan(r, {"0": 1000}, hashes_of(r), "am_michael")
    assert len(jobs) == 1


def test_scenes_that_disappeared_are_removed():
    jobs, stale, _ = gen.plan(R("a"), {"0": 1000, "1": 2000, "2": 3000}, {}, V)
    assert jobs == [] and sorted(stale) == ["1", "2"]


def test_scene_that_became_silent_is_removed_and_tts_whitespace_does_not_matter():
    r = {"paper_id": "x", "scenes": [{"type": "hook", "text": ""}, {"type": "hook", "text": "a  b"}]}
    jobs, stale, _ = gen.plan(r, {"0": 5, "1": 6}, {"1": gen.text_hash("a b", V)}, V)
    assert jobs == [] and stale == ["0"]


def test_index_entry_without_mp3_file_is_not_trusted():
    r = R("a", "b")
    idx = {"0": 1000, "1": 2000}
    jobs, stale, _ = gen.plan(r, idx, hashes_of(r), V, files={"0"})   # clip 1's mp3 was deleted
    assert [i for i, _ in jobs] == [1] and stale == ["1"]
    jobs, _, _ = gen.plan(r, idx, hashes_of(r), V, files={"0", "1"})
    assert jobs == []
    jobs, _, _ = gen.plan(r, idx, hashes_of(r), V, files=set())       # whole folder gone
    assert [i for i, _ in jobs] == [0, 1]


# ---------------------------------------------------------------- one source of truth with the API

def test_text_rules_and_hash_are_the_apis_own():
    assert gen.speakable is voice.speakable and gen.for_tts is voice.for_tts and gen.text_hash is voice.text_hash


def test_english_hashes_are_unchanged_unless_a_number_reads_differently():
    """Two clips of the live reel 2612.17333 (audio/2612.17333/hashes.json, made by the job before the languages).
    A text with no number to fix keeps its hash, so its clip is never re-made. "3.4%" was read "three. four
    percent": that clip gets the fixed reading, a new hash, and is re-voiced (its old clip plays until then)."""
    hook = {"type": "hook", "text": "Can AI agents build the next AI? Not yet."}
    stat = {"type": "stat", "value": "3.4%", "label": "best of 8 frontier models reaching the expert bar (pass@1)"}
    assert gen.text_hash(gen.speakable(hook), "af_heart") == "21a8b105bd5f"
    assert gen.text_hash(gen.speakable(stat), "af_heart") != "21f1d80e6ea5"
    assert voice.older_hashes(gen.speakable(stat), "af_heart") == ("21f1d80e6ea5",)
    jobs, stale, new = gen.plan({"paper_id": "2612.17333", "scenes": [hook, stat]}, {"0": 3285, "1": 5589},
                                {"0": "21a8b105bd5f", "1": "21f1d80e6ea5"}, "af_heart", {"0", "1"})
    assert jobs == [(1, gen.speakable(stat))] and stale == []      # re-made in place: the old clip plays until then
    assert new == {"0": "21a8b105bd5f", "1": gen.text_hash(gen.speakable(stat), "af_heart")}


def test_translation_plan_uses_the_language_in_text_and_hash():
    r = {"paper_id": "x", "lang": "es", "scenes": [{"type": "compare", "before": "lento", "after": "rápido"}]}
    jobs, _, new = gen.plan(r, {}, {}, "ef_dora", lang="es")
    assert jobs == [(0, "Antes. lento. Después. rápido")]
    assert new["0"] == voice.text_hash("Antes. lento. Después. rápido", "ef_dora", "es")
    assert new["0"] != voice.text_hash("Antes. lento. Después. rápido", "ef_dora")    # not the English formula
    jobs, stale, _ = gen.plan(r, {"0": 900}, new, "ef_dora", {"0"}, lang="es")
    assert jobs == [] and stale == []


def test_languages_wanted():
    assert gen.langs_wanted("") == ["en", "es", "fr", "it", "pt", "hi", "ja", "zh", "de", "ar"]
    assert gen.langs_wanted("zh, en") == ["en", "zh"]                 # English first
    assert gen.langs_wanted("de,ar,xx") == ["de", "ar"]               # unknown codes are dropped


def test_every_translated_language_has_a_voice():
    from backend import i18n
    assert set(gen.VOICES) == set(i18n.TRANSLATED)
    assert set(gen.ENGINE) <= set(gen.VOICES)
    for lang, (name, _) in gen.VOICES.items():
        if lang not in gen.ENGINE:        # Kokoro v1.0: the voice's 1st letter is its language
            assert name[0] == lang[0] or (lang, name[0]) == ("pt", "p"), (lang, name)


def test_german_numbers_are_words_before_the_front_end_sees_them():
    w = gen.number_words
    assert w("Bester Wert 3.4%. Von 8 Modellen", "de") == "Bester Wert drei Komma vier Prozent. Von acht Modellen"
    assert w("12. Monate", "de") == "zwölf. Monate"                       # never an ordinal ("zwölfte")
    assert w("1,204 Patienten, Jahr 2024, 1984", "de") == \
        "eintausendzweihundertvier Patienten, Jahr zweitausendvierundzwanzig, neunzehnhundertvierundachtzig"
    assert w("33.5–46.5% bei p<0.05 und -3 Grad", "de") == \
        "dreiunddreißig Komma fünf bis sechsundvierzig Komma fünf Prozent bei p kleiner als null Komma null fünf " \
        "und minus drei Grad"
    assert w("GPT-4.5 und x86", "de") == "GPT-vier Komma fünf und x86"      # a name keeps its letters


def test_arabic_numbers_are_words_before_supertonic_sees_them():
    pytest.importorskip("num2words")
    w = gen.number_words
    assert w("3.4%", "ar") == "ثلاثة فاصلة أربعة بالمئة"
    assert w("و71 مريضًا", "ar") == "وواحد وسبعون مريضًا"               # after an Arabic prefix letter too
    assert w("من أصل 29.", "ar") == "من أصل تسعة وعشرون."
    assert w("1,204", "ar") == "ألف ومئتان وأربعة"
    assert w("p<0.05", "ar") == "p أقل من صفر فاصلة صفر خمسة"
    assert w("AERIS-SLAM و GPT4 (pass@1)", "ar") == "AERIS-SLAM و GPT4 (pass@1)"   # names stay for the engine


# ---------------------------------------------------------------- text -> phonemes helpers

def test_split_latin_keeps_model_names_whole_and_joins_back():
    text = "AIエージェントは割合（pass@1）、GPT-4.5とR&Dで3.4%"
    parts = gen.split_latin(text)
    assert "".join(s for _, s in parts) == text
    assert [s for latin, s in parts if latin] == ["AI", "pass@1", "GPT-4.5", "R&D"]


def test_numbers_are_read_the_local_way():
    assert gen.spoken_numbers("3.4% de 1,204 casos, 2,300,000 y 12", "es") == \
        "3 coma 4% de 1204 casos, 2300000 y 12"
    assert gen.spoken_numbers("3.4%", "fr") == "3 virgule 4%"
    assert gen.spoken_numbers("3.4%", "pt") == "3 vírgula 4%"
    assert gen.spoken_numbers("3.4%", "hi") == "3 दशमलव 4%"
    assert gen.spoken_numbers("3.4%と1,204", "ja") == "3.4%と1204"          # pyopenjtalk reads 3.4 itself
    assert gen.spoken_numbers("1,2,3 and 12,34", "es") == "1,2,3 and 12,34"   # not thousands groups
    assert gen.spoken_numbers("1,204.5 y GPT-4.5", "it") == "1204 virgola 5 y GPT-4 virgola 5"


def test_short_runs_breaks_long_runs_only():
    short = "a b c. d e f"
    assert gen.short_runs(short) == short
    long = " ".join(["abcdefghi"] * 100)                   # 999 chars, no punctuation
    out = gen.short_runs(long, limit=400)
    assert all(len(run) <= 400 for run in out.split(","))
    assert out.replace(",", "") == long


class FakeKokoro:
    """Records what the model was asked; returns 1.5 s of silence."""

    def __init__(self):
        self.calls = []
        self.tokenizer = types.SimpleNamespace(phonemize=lambda text, lang: f"<en:{text}>")

    def create(self, text, voice, speed=1.0, lang="en-us", is_phonemes=False):
        import numpy as np
        self.calls.append({"text": text, "voice": voice, "lang": lang, "is_phonemes": is_phonemes})
        return np.zeros(36000, dtype="float32"), 24000


class FakeSupertonic:
    """Records the text; returns 1 s of silence at 44.1 kHz in the (1, n) shape the library uses."""
    sample_rate = 44100

    def __init__(self):
        self.calls = []

    def synthesize(self, text, voice_style, lang):
        import numpy as np
        self.calls.append({"text": text, "style": voice_style, "lang": lang})
        return np.zeros((1, 44100), dtype="float32"), 1.0


@pytest.fixture
def fake_model(monkeypatch):
    k = FakeKokoro()
    monkeypatch.setattr(gen, "_k", k)
    monkeypatch.setattr(gen, "_g2p", {
        "es": lambda t: (f"<es:{t}>", None),
        "ja": lambda t: (f"<ja:{t}>", None),
        "de": lambda t: (f"<de:{t}ʏ>", None),
    })
    monkeypatch.setattr(gen, "_engines", {"kokoro-thorsten": FakeKokoro(), "supertonic": (FakeSupertonic(), "F1")})
    return k


def test_german_goes_through_its_own_kokoro_with_numbers_as_words(fake_model):
    gen.audio_of("Tempo 3.4x in 12 Monaten", "kokoro-thorsten", "de")
    de = gen._engines["kokoro-thorsten"]
    assert fake_model.calls == []                                        # not the v1.0 model
    assert de.calls == [{"text": "<de:Tempo drei Komma vier mal in zwölf Monateny>", "voice": "thorsten",
                         "lang": "en-us", "is_phonemes": True}]             # ʏ -> y, as the model was trained


def test_arabic_goes_to_supertonic_with_numbers_as_words(fake_model):
    pytest.importorskip("num2words")
    samples, sr = gen.audio_of("أفضل نموذج 3.4% (pass@1)؛ ثم", "supertonic3-F1", "ar")
    st, style = gen._engines["supertonic"]
    assert st.calls == [{"text": "أفضل نموذج ثلاثة فاصلة أربعة بالمئة (pass@1)، ثم", "style": "F1", "lang": "ar"}]
    assert (samples.shape, sr) == ((44100,), 44100) and fake_model.calls == []


def test_english_goes_through_espeak_with_numbers_as_words(fake_model):
    gen.audio_of("Speed 3.4x → more", "af_heart", "en")
    assert fake_model.calls == [{"text": "Speed 3 point 4 times to more", "voice": "af_heart", "lang": "en-us",
                                 "is_phonemes": False}]


def test_translation_goes_through_its_g2p(fake_model):
    gen.audio_of("Velocidad 3.4x", "ef_dora", "es")
    assert fake_model.calls[-1] == {"text": "<es:Velocidad 3 coma 4 veces>", "voice": "ef_dora", "lang": "en-us",
                                    "is_phonemes": True}


def test_japanese_model_names_use_the_english_g2p(fake_model, monkeypatch):
    monkeypatch.setattr(gen, "ja_reading", lambda t: f"[kana {t}]")
    gen.audio_of("LLMの3.4%", "jf_alpha", "ja")
    assert fake_model.calls[-1]["text"] == "<en:LLM> <ja:[kana の3.4%]>"
    assert fake_model.calls[-1]["is_phonemes"] is True


def test_chinese_model_names_use_the_english_g2p(fake_model, monkeypatch):
    monkeypatch.setitem(gen._g2p, "zh", lambda t: (f"<zh:{t}>", None))
    gen.audio_of("8 个模型（pass@1）", "zf_xiaobei", "zh")
    assert fake_model.calls[-1]["text"] == "<zh:8 个模型（> <en:pass@1> <zh:）>"


def test_translation_numbers_reach_the_g2p_in_local_format(fake_model):
    gen.audio_of("3.4% de 1,204", "ef_dora", "es")
    assert fake_model.calls[-1]["text"] == "<es:3 coma 4% de 1204>"


def test_very_long_scene_is_cut_into_batches_the_model_accepts(fake_model):
    gen.audio_of(" ".join(["palabra"] * 120), "ef_dora", "es")
    assert all(len(run) <= 400 for run in fake_model.calls[-1]["text"].split(","))


def test_a_character_supertonic_cannot_say_becomes_a_space():
    checker = types.SimpleNamespace(validate_text=lambda t: (False, sorted({c for c in t if c in "☃"})))
    tts = types.SimpleNamespace(model=types.SimpleNamespace(text_processor=checker))
    assert gen.supertonic_text(tts, "نجاح ☃ المحاولات؛ ثمانية") == "نجاح المحاولات، ثمانية"


def test_a_clip_that_fails_is_reported_not_fatal(monkeypatch, tmp_path, capsys):
    def boom(text, voice, lang):
        raise ValueError("Found 1 unsupported character(s)")
    monkeypatch.setattr(gen, "audio_of", boom)
    path = tmp_path / "ar" / "x" / "3.mp3"
    assert gen.synth(("ar", "x", 3, "نص", "supertonic3-F1", str(path))) == ("ar", "x", 3, None)
    assert not path.exists() and "FAILED ar x 3 ValueError" in capsys.readouterr().out


@pytest.mark.skipif(shutil.which("ffmpeg") is None, reason="needs ffmpeg")
def test_synth_writes_the_clip_atomically(fake_model, tmp_path):
    path = tmp_path / "es" / "x" / "0.mp3"
    lang, pid, i, ms = gen.synth(("es", "x", 0, "hola", "ef_dora", str(path)))
    assert (lang, pid, i, ms) == ("es", "x", 0, 1500)
    assert path.stat().st_size > 0 and not (tmp_path / "es" / "x" / "0.mp3.part").exists()


# ---------------------------------------------------------------- a whole run (fake synth, real files)

class FakePool:
    """Stands in for the process pool: no model; each 'clip' is a few bytes and takes 1000 ms + scene index."""

    def __init__(self):
        self.jobs = []

    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def map(self, fn, jobs, chunksize=1):
        for lang, pid, i, text, voice_name, path in jobs:
            self.jobs.append((lang, pid, i, voice_name))
            os.makedirs(os.path.dirname(path), exist_ok=True)
            with open(path, "wb") as f:
                f.write(b"ID3" + text.encode())
            yield lang, pid, i, 1000 + i


EN_REEL = {"schema": 1, "paper_id": "2612.00001", "lang": "en", "title": "T", "scenes": [
    {"type": "hook", "text": "Can AI agents build the next AI? Not yet."},
    {"type": "stat", "value": "3.4%", "label": "best of 8 models"},
    {"type": "compare", "before": "slow", "after": "fast"},
    {"type": "outro", "text": ""},
]}


def tr(lang, *texts):
    scenes = [dict(s) for s in EN_REEL["scenes"]]
    scenes[0]["text"] = texts[0] if texts else f"[{lang}] hook"
    scenes[1]["label"] = f"[{lang}] label"
    return {**EN_REEL, "lang": lang, "scenes": scenes}


@pytest.fixture
def data(tmp_path, monkeypatch):
    reels = tmp_path / "reels"
    (reels / "es").mkdir(parents=True)
    (reels / "ja").mkdir()
    (reels / "de").mkdir()
    (reels / "2612.00001.json").write_text(json.dumps(EN_REEL))
    (reels / "es" / "2612.00001.json").write_text(json.dumps(tr("es"), ensure_ascii=False))
    (reels / "ja" / "2612.00001.json").write_text(json.dumps(tr("ja"), ensure_ascii=False))
    (reels / "de" / "2612.00001.json").write_text(json.dumps(tr("de")))
    monkeypatch.setattr(gen, "REELS", str(reels))
    monkeypatch.setattr(gen, "OUT", str(tmp_path / "audio"))
    return tmp_path


def read(p):
    return json.loads(p.read_text())


def test_run_voices_english_and_every_translation(data):
    pool = FakePool()
    assert gen.run("af_heart", 1, executor=pool) == 12                # 3 spoken scenes x en, es, ja, de
    assert [j[0] for j in pool.jobs] == ["en"] * 3 + ["es"] * 3 + ["ja"] * 3 + ["de"] * 3   # English first
    audio = data / "audio"
    assert read(audio / "index.json") == {"2612.00001": {"0": 1000, "1": 1001, "2": 1002}}
    assert read(audio / "es" / "index.json") == {"2612.00001": {"0": 1000, "1": 1001, "2": 1002}}
    assert (audio / "es" / "voice.txt").read_text().strip() == "ef_dora"
    assert (audio / "ja" / "voice.txt").read_text().strip() == "jf_alpha"
    assert (audio / "de" / "voice.txt").read_text().strip() == "kokoro-thorsten"
    assert not (audio / "voice.txt").exists() and not (audio / "ar").exists()      # no Arabic translation here
    # English: the old formula; translations: their language and voice
    assert read(audio / "2612.00001" / "hashes.json") == {
        str(i): voice.text_hash(voice.speakable(s), "af_heart") for i, s in enumerate(EN_REEL["scenes"][:3])}
    es = tr("es")
    assert read(audio / "es" / "2612.00001" / "hashes.json") == {
        str(i): voice.text_hash(voice.speakable(s, "es"), "ef_dora", "es") for i, s in enumerate(es["scenes"][:3])}
    assert sorted(os.listdir(audio / "es" / "2612.00001")) == ["0.mp3", "1.mp3", "2.mp3", "hashes.json"]


def test_the_api_serves_what_the_job_made(data):
    """The API's own check (Store.voiced): every spoken scene of each language has an up-to-date clip."""
    from backend.api.app import Store
    gen.run("af_heart", 1, executor=FakePool())
    store = Store(data)
    for lang, reel in (("en", EN_REEL), ("es", tr("es")), ("ja", tr("ja")), ("de", tr("de"))):
        served, complete = store.voiced(reel, lang)
        assert complete, lang
        prefix = "audio" if lang == "en" else f"audio/{lang}"
        assert served["scenes"][1]["audio"].startswith(f"{prefix}/2612.00001/1.mp3?v=")


def test_second_run_makes_nothing_and_rewrites_nothing(data):
    gen.run("af_heart", 1, executor=FakePool())
    audio = data / "audio"
    watched = [audio / "index.json", audio / "es" / "index.json", audio / "es" / "voice.txt",
               audio / "2612.00001" / "hashes.json", audio / "es" / "2612.00001" / "hashes.json"]
    before = [p.stat().st_mtime_ns for p in watched] + [(audio / "es" / "2612.00001").stat().st_mtime_ns]
    pool = FakePool()
    assert gen.run("af_heart", 1, executor=pool) == 0 and pool.jobs == []
    after = [p.stat().st_mtime_ns for p in watched] + [(audio / "es" / "2612.00001").stat().st_mtime_ns]
    assert after == before


def test_changed_translation_revoices_only_that_scene_of_that_language(data):
    gen.run("af_heart", 1, executor=FakePool())
    (data / "reels" / "es" / "2612.00001.json").write_text(json.dumps(tr("es", "¿Otra frase?"), ensure_ascii=False))
    pool = FakePool()
    assert gen.run("af_heart", 1, executor=pool) == 1
    assert pool.jobs == [("es", "2612.00001", 0, "ef_dora")]
    h = read(data / "audio" / "es" / "2612.00001" / "hashes.json")
    assert h["0"] == voice.text_hash("¿Otra frase?", "ef_dora", "es")


def test_new_voice_for_a_language_revoices_it_and_says_so(data, monkeypatch):
    gen.run("af_heart", 1, executor=FakePool())
    monkeypatch.setitem(gen.VOICES, "es", ("em_alex", "es"))
    pool = FakePool()
    assert gen.run("af_heart", 1, executor=pool) == 3
    assert {j[3] for j in pool.jobs} == {"em_alex"}
    assert (data / "audio" / "es" / "voice.txt").read_text().strip() == "em_alex"


def test_bad_translation_files_are_skipped_not_fatal(data):
    (data / "reels" / "es" / "2612.00002.json").write_text("{half a fil")
    (data / "reels" / "es" / "2612.00003.json").write_text(json.dumps({**tr("fr"), "paper_id": "2612.00003"}))
    pool = FakePool()
    assert gen.run("af_heart", 1, executor=pool) == 12
    assert set(read(data / "audio" / "es" / "index.json")) == {"2612.00001"}


class FailingPool(FakePool):
    """The Spanish scene 1 fails (as synth reports it): every other clip is still made and saved."""

    def map(self, fn, jobs, chunksize=1):
        for lang, pid, i, ms in super().map(fn, jobs, chunksize):
            yield lang, pid, i, (None if (lang, i) == ("es", 1) else ms)


def test_one_failed_clip_does_not_stop_the_run_and_is_retried(data):
    assert gen.run("af_heart", 1, executor=FailingPool()) == 11
    assert gen.run.failed == [("es", "2612.00001", 1)]
    es = data / "audio" / "es"
    assert read(es / "index.json") == {"2612.00001": {"0": 1000, "2": 1002}}
    assert set(read(es / "2612.00001" / "hashes.json")) == {"0", "2"}            # no hash: not "up to date"
    assert read(data / "audio" / "de" / "index.json")["2612.00001"] == {"0": 1000, "1": 1001, "2": 1002}
    pool = FakePool()
    assert gen.run("af_heart", 1, executor=pool) == 1 and pool.jobs == [("es", "2612.00001", 1, "ef_dora")]


def test_gen_langs_limits_the_run(data, monkeypatch):
    monkeypatch.setenv("GEN_LANGS", "es")
    pool = FakePool()
    assert gen.run("af_heart", 1, executor=pool) == 3
    assert {j[0] for j in pool.jobs} == {"es"} and not (data / "audio" / "index.json").exists()


def test_paper_ids_limit_the_run(data):
    pool = FakePool()
    assert gen.run("af_heart", 1, ids={"nope"}, executor=pool) == 0


def test_checkpoint_saves_index_and_hashes_during_a_long_run(data, monkeypatch):
    monkeypatch.setattr(gen, "CHECKPOINT", 2)
    seen = []
    real_flush = gen.Language.flush

    def spy(self, final=False):
        if not final and self.lang == "en":
            seen.append(read(data / "audio" / "index.json") if (data / "audio" / "index.json").exists() else None)
        return real_flush(self, final)

    monkeypatch.setattr(gen.Language, "flush", spy)
    gen.run("af_heart", 1, executor=FakePool())
    assert seen          # flushed before the end of the run
    assert (data / "audio" / "2612.00001" / "hashes.json").exists()


def test_an_older_reading_keeps_its_clip_until_the_new_one_is_made(data):
    """A reading fix (same text, numbers now said as words) never takes a reel off the feeds: the old clip, its
    index entry and its old hash stay until the new clip replaces it, even across a checkpoint."""
    from backend.api.app import Store
    gen.run("af_heart", 1, executor=FakePool(), langs=["en"])
    d = data / "audio" / "2612.00001"
    stat = voice.speakable(EN_REEL["scenes"][1])
    (old,) = voice.older_hashes(stat, "af_heart")
    (d / "hashes.json").write_text(json.dumps({**read(d / "hashes.json"), "1": old}))
    (d / "1.mp3").write_bytes(b"ID3old")
    st = gen.Language("en", "af_heart")
    jobs = st.collect()
    assert [(j[1], j[2]) for j in jobs] == [("2612.00001", 1)]
    assert (d / "1.mp3").read_bytes() == b"ID3old" and "1" in st.index["2612.00001"]       # not deleted
    st.touched.add("2612.00001")
    st.flush()                                    # a checkpoint before the clip is made keeps the old hash
    assert read(d / "hashes.json")["1"] == old
    assert Store(data).voiced(EN_REEL, "en")[1]                    # complete: the reel stays in the feeds
    st.done("2612.00001", 1, 1234)
    st.flush(final=True)
    assert read(d / "hashes.json")["1"] == voice.text_hash(stat, "af_heart")


def test_a_changed_text_still_drops_its_clip_at_once(data):
    gen.run("af_heart", 1, executor=FakePool(), langs=["en"])
    d = data / "audio" / "2612.00001"
    (d / "hashes.json").write_text(json.dumps({**read(d / "hashes.json"), "1": "0123456789ab"}))
    st = gen.Language("en", "af_heart")
    st.collect()
    assert not (d / "1.mp3").exists() and "1" not in st.index["2612.00001"]
