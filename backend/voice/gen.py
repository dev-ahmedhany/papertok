"""Pre-generate the voice-over of every PaperReels scene with Kokoro, in English and in each translation.

  python backend/voice/gen.py all <voice> <workers> [paper_id ...]
      English       reels/<id>.json        -> audio/<id>/<i>.mp3        + audio/index.json         (voice <voice>)
      translations  reels/<lang>/<id>.json -> audio/<lang>/<id>/<i>.mp3 + audio/<lang>/index.json
                                              + audio/<lang>/voice.txt  (that language's voice, VOICES below)
      Each clip folder also gets hashes.json. A clip whose text and voice did not change is skipped; a changed,
      silent or vanished scene loses its clip (and gets a new one when it still speaks).
  python backend/voice/gen.py sample <voice> [<voice> ...]    -> sample-<voice>.mp3 (4 scenes of one English reel)
  python backend/voice/gen.py reel <reel.json> <out dir>      -> <out>/<i>.mp3 + full.mp3 for one reel, any language

Environment: GEN_REELS and GEN_OUT (the data dir's reels/ and audio/), GEN_MODELS (kokoro-v1.0.onnx +
voices-v1.0.bin), GEN_LANGS (comma list; default: English and every language that has a voice in VOICES),
GEN_THREADS (onnxruntime threads per worker, default 2). Python packages: backend/voice/requirements.txt.

i = the scene's index in the stored reel JSON. What a scene says (speakable), how it is read (for_tts) and the
hash of each clip (text_hash) come from backend/api/voice.py: the API and this job must agree, to the byte, on
whether a clip is up to date. English clips keep the hashes they always had.
"""
import json
import os
import re
import subprocess
import sys
import time
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if ROOT not in sys.path:            # run as a script (the systemd unit): make `backend` importable
    sys.path.insert(0, ROOT)

from backend.api.voice import for_tts, older_hashes, speakable, text_hash  # noqa: E402

REELS = os.environ.get("GEN_REELS", os.path.join(ROOT, "backend", "data", "reels"))
OUT = os.environ.get("GEN_OUT", os.path.join(ROOT, "backend", "data", "audio"))
MODELS = os.environ.get("GEN_MODELS", os.path.expanduser("~/zadcode-tts/models"))
EN = "en"

# The Kokoro voice of each translation, and how its text becomes phonemes. Kokoro v1.0 has no German or Arabic:
# those wait for the owner's pick from the bake-off (coord/wave9/voices/BAKEOFF.md) and are skipped until then.
#   es fr it pt hi: espeak-ng through misaki's EspeakG2P (the G2P Kokoro was trained with for these languages)
#   ja: pyopenjtalk reads the text (kanji, numbers, counters), misaki's cutlet G2P turns the reading into phonemes
#   zh: misaki's Chinese G2P (jieba + pypinyin + cn2an)
# Picked on 2026-12-14 with a Whisper round trip of one translated reel per language: misaki beat kokoro-onnx's
# own espeak call (pt, hi; zh was unintelligible without it) and the pyopenjtalk reading fixed Japanese counters.
VOICES = {
    "es": ("ef_dora", "es"),
    "fr": ("ff_siwis", "fr-fr"),
    "it": ("if_sara", "it"),
    "pt": ("pf_dora", "pt-br"),
    "hi": ("hf_alpha", "hi"),
    "ja": ("jf_alpha", "ja"),
    "zh": ("zf_xiaobei", "zh"),
}
CHECKPOINT = 200        # clips between two saves of the index and hashes (a long run shows progress to the API)


def langs_wanted(env=None):
    """GEN_LANGS -> the languages to voice, English first; unknown or voiceless codes are dropped."""
    raw = os.environ.get("GEN_LANGS", "") if env is None else env
    want = [x.strip() for x in raw.split(",") if x.strip()] or [EN, *VOICES]
    return [x for x in [EN, *VOICES] if x in want]


def voice_of(lang, en_voice):
    return en_voice if lang == EN else VOICES[lang][0]


def reels_dir(lang):
    return REELS if lang == EN else os.path.join(REELS, lang)


def audio_dir(lang):
    return OUT if lang == EN else os.path.join(OUT, lang)


# ---------------------------------------------------------------- text -> phonemes (non-English, in the workers)

_k = None
_g2p = {}
# An English word inside Japanese or Chinese text (a model or metric name such as LLM, RLHF, GPT-4o, pass@1): it is
# read with the English G2P, not spelled out by the CJK one.
LATIN = re.compile(r"[A-Za-z][A-Za-z0-9]*(?:[-@&+.'’/_][A-Za-z0-9]+)*")


# The language contract keeps numbers in English format (3.4, 1,204). The phonemizer splits text at every "." and
# ",", so "3.4" would be read "three. four" and "1,204" "one, two hundred four": the decimal point is spoken as
# the language's word for it and thousands separators are dropped.
DECIMAL = {"es": " coma ", "fr": " virgule ", "it": " virgola ", "pt": " vírgula ", "hi": " दशमलव "}
THOUSANDS = re.compile(r"(?<![\d.,])\d{1,3}(?:,\d{3})+(?![\d,])")


def spoken_numbers(text, lang):
    """English-format numbers as each language's TTS front end reads them: no thousands separators (1,204 ->
    1204) and the decimal point as a word (3.4 -> 3 coma 4). Japanese and Chinese read 3.4 themselves (pyopenjtalk,
    cn2an)."""
    text = THOUSANDS.sub(lambda m: m.group(0).replace(",", ""), text)
    if lang in DECIMAL:
        text = re.sub(r"(?<=\d)\.(?=\d)", DECIMAL[lang], text)
    return text


def ja_reading(text):
    """pyopenjtalk's reading of Japanese text in katakana, one word per space: it knows kanji readings, numbers
    and counters (5つ -> イツツ, 3.4% -> サンテンヨンパーセント) far better than cutlet's own dictionary pass."""
    import pyopenjtalk
    words = []
    for w in pyopenjtalk.run_frontend(text):
        pron = (w.get("pron") or "").replace("’", "")
        words.append(pron if pron and pron != "*" else w.get("string", ""))
    return " ".join(x for x in words if x)


def split_latin(text):
    """[(is_latin, segment)] in order; the segments join back to the text."""
    out, at = [], 0
    for m in LATIN.finditer(text):
        if m.start() > at:
            out.append((False, text[at:m.start()]))
        out.append((True, m.group(0)))
        at = m.end()
    if at < len(text):
        out.append((False, text[at:]))
    return out


def _g2p_for(lang):
    """misaki G2P for one language, made once per worker (Japanese loads a 770 MB dictionary)."""
    if lang not in _g2p:
        if lang == "ja":
            from misaki import ja
            _g2p[lang] = ja.JAG2P()
        elif lang == "zh":
            from misaki import zh
            _g2p[lang] = zh.ZHG2P()
        else:
            from misaki import espeak
            _g2p[lang] = espeak.EspeakG2P(language=VOICES[lang][1])
    return _g2p[lang]


def phonemes(text, lang):
    """Kokoro phonemes for a translated scene (text already through for_tts)."""
    text = spoken_numbers(text, lang)
    g = _g2p_for(lang)
    if lang not in ("ja", "zh"):
        return g(text)[0]
    parts = []
    for latin, seg in split_latin(text):
        if not seg.strip():
            continue
        if latin:
            parts.append(_k.tokenizer.phonemize(seg, "en-us"))
        else:
            parts.append(g(ja_reading(seg) if lang == "ja" else seg)[0])
    return re.sub(r"\s+", " ", " ".join(p for p in parts if p)).strip()


# ---------------------------------------------------------------- synthesis

def save(index, path):
    """Atomic JSON write (readers never see half a file)."""
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(index, f, ensure_ascii=False)
    os.replace(tmp, path)


def save_if_changed(data, path):
    """save() unless the file already holds exactly this, so an unchanged clip folder keeps its mtime (the API
    caches 'is this reel fully voiced' on those mtimes)."""
    if os.path.exists(path) and load_json(path, None) == data:
        return False
    save(data, path)
    return True


def write_text_if_changed(path, text):
    try:
        with open(path, encoding="utf-8") as f:
            if f.read() == text:
                return False
    except OSError:
        pass
    tmp = path + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(text)
    os.replace(tmp, path)
    return True


def _init():
    global _k
    import onnxruntime as ort
    from kokoro_onnx import Kokoro
    so = ort.SessionOptions(); so.intra_op_num_threads = int(os.environ.get("GEN_THREADS", "2"))
    so.inter_op_num_threads = 1
    sess = ort.InferenceSession(os.path.join(MODELS, "kokoro-v1.0.onnx"), so, providers=["CPUExecutionProvider"])
    _k = Kokoro.from_session(sess, os.path.join(MODELS, "voices-v1.0.bin"))


def short_runs(ps, limit=400):
    """kokoro-onnx cuts phonemes into batches only at . , ! ? ; and fails on a batch of 510: a longer run without
    any of them gets a comma (a short pause) at a word break."""
    out = []
    for part in re.split(r"([.,!?;])", ps):
        while len(part) > limit:
            cut = part.rfind(" ", 1, limit)
            cut = cut if cut > 0 else limit
            out += [part[:cut], ","]
            part = part[cut:]
        out.append(part)
    return "".join(out)


def audio_of(text, voice, lang):
    """(float samples, sample rate) for one scene."""
    if lang == EN:      # espeak en-us inside kokoro-onnx, as before the languages (numbers: voice.for_tts)
        return _k.create(for_tts(text), voice=voice, speed=1.0, lang="en-us")
    return _k.create(short_runs(phonemes(for_tts(text, lang), lang)), voice=voice, speed=1.0, is_phonemes=True)


def synth(job):
    lang, pid, i, text, voice, path = job
    samples, sr = audio_of(text, voice, lang)
    pcm = (samples.clip(-1, 1) * 32767).astype("<i2").tobytes()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    part = path + ".part"   # never a half-written clip at the served path
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "s16le", "-ar", str(sr), "-ac", "1", "-i", "-",
                    "-c:a", "libmp3lame", "-b:a", "64k", "-f", "mp3", part], input=pcm, check=True)
    os.replace(part, path)
    return lang, pid, i, int(len(samples) / sr * 1000)


# ---------------------------------------------------------------- planning (pure, unit-tested)

def plan(reel, index, hashes, voice, files=None, lang=EN):
    """Decide what to do for one reel. Pure (no disk, no model), so it is unit-tested.

    index  = {"<scene i>": ms} clips that exist; hashes = {"<scene i>": hash of the text they were made from}.
    Returns (jobs, stale, new_hashes): jobs = [(i, text)] to synthesize, stale = scene indexes whose clip must go
    (text changed, scene now silent, or scene no longer exists), new_hashes = the hashes to store.
    files = set of scene keys whose mp3 really exists on disk (None = trust the index). An index entry without its
    file is NOT trusted: the clip is made again (a deleted audio/<id>/ must never leave a ghost entry).
    A clip made before hashes existed has none: it is trusted once and gets the hash of the current text.
    A clip made from the same text with an older reading (voice.older_hashes, e.g. before numbers were said as
    words) is re-made but NOT stale: it keeps playing until its new clip replaces it.
    """
    jobs, stale, new = [], [], {}
    scenes = reel["scenes"]
    for i, s in enumerate(scenes):
        tx = speakable(s, lang)
        k = str(i)
        if not tx:
            if k in index: stale.append(k)
            continue
        h = text_hash(tx, voice, lang)
        have = k in index and (files is None or k in files)
        if have and hashes.get(k, h) == h:
            new[k] = h                      # up to date (or legacy: trusted)
        elif have and hashes.get(k) in older_hashes(tx, voice, lang):
            jobs.append((i, tx)); new[k] = h        # same text, older reading: re-made in place
        else:
            if k in index: stale.append(k)  # text changed, or the file is gone
            jobs.append((i, tx)); new[k] = h
    stale += [k for k in index if not k.isdigit() or int(k) >= len(scenes)]
    return jobs, stale, new


def load_json(path, default):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except (OSError, ValueError):
        return default


def reels(ids=None, lang=EN):
    """The stored reels of one language. A file that is not a reel of that language (half-written, broken, or a
    translation that says another language) is skipped, never fatal: one bad file must not stop every voice."""
    d = reels_dir(lang)
    if not os.path.isdir(d):
        return
    for f in sorted(os.listdir(d)):
        if not f.endswith(".json"):
            continue
        r = load_json(os.path.join(d, f), None)
        if not isinstance(r, dict) or not isinstance(r.get("scenes"), list) or not r.get("paper_id"):
            print("skip", lang, f, "(not a reel)", flush=True)
            continue
        if lang != EN and r.get("lang") != lang:
            print("skip", lang, f, f"(lang {r.get('lang')!r})", flush=True)
            continue
        if ids and r["paper_id"] not in ids:
            continue
        yield r


class Language:
    """The voice state of one language during a run: its index, the hashes to store, what changed."""

    def __init__(self, lang, voice):
        self.lang, self.voice, self.out = lang, voice, audio_dir(lang)
        self.idx_path = os.path.join(self.out, "index.json")
        self.index = load_json(self.idx_path, {})
        if not isinstance(self.index, dict):
            self.index = {}
        self.hashes = {}            # pid -> (hashes.json path, new hashes)
        self.pending = {}           # pid -> {scene: old hash} of clips that play until they are re-made
        self.touched = set()        # pids with a new clip since the last checkpoint

    def collect(self, ids=None):
        """Plan every reel: drop stale clips now, return the synth jobs."""
        jobs = []
        for r in reels(ids, self.lang):
            pid = r["paper_id"]
            d = os.path.join(self.out, pid)
            hpath = os.path.join(d, "hashes.json")
            files = {f[:-4] for f in os.listdir(d) if f.endswith(".mp3")} if os.path.isdir(d) else set()
            have = self.index.get(pid) if isinstance(self.index.get(pid), dict) else {}
            stored = load_json(hpath, {})
            j, stale, new_h = plan(r, have, stored, self.voice, files, self.lang)
            keep = {str(i): stored[str(i)] for i, _ in j if str(i) in have and str(i) not in stale
                    and str(i) in stored}     # an older reading: its clip and old hash stay until re-made
            if keep:
                self.pending[pid] = keep
            for k in stale:                                   # drop clips whose text changed or that no longer apply
                self.index.get(pid, {}).pop(k, None)
                try: os.remove(os.path.join(d, f"{k}.mp3"))
                except OSError: pass
            if stale:
                print("stale", self.lang, pid, sorted(stale, key=lambda x: (len(x), x)), flush=True)
            self.hashes[pid] = (hpath, new_h)
            for i, tx in j:
                jobs.append((self.lang, pid, i, tx, self.voice, os.path.join(d, f"{i}.mp3")))
        return jobs

    def done(self, pid, i, ms):
        self.index.setdefault(pid, {})[str(i)] = ms
        self.pending.get(pid, {}).pop(str(i), None)
        self.touched.add(pid)

    def flush(self, final=False):
        """Save the index, then the hashes of every clip that exists (all reels at the end, else the touched ones).
        Unchanged files are not rewritten."""
        os.makedirs(self.out, exist_ok=True)
        save_if_changed(self.index, self.idx_path)
        for pid in (list(self.hashes) if final else sorted(self.touched)):
            hpath, new_h = self.hashes[pid]
            if os.path.isdir(os.path.dirname(hpath)) and (self.index.get(pid) or new_h):
                keep = self.pending.get(pid, {})       # not re-made yet: still the hash of the clip on disk
                save_if_changed({k: keep.get(k, v) for k, v in new_h.items() if k in self.index.get(pid, {})},
                                hpath)
        self.touched.clear()


def run(en_voice, workers, ids=None, langs=None, executor=None):
    """Voice every wanted language, English first. executor: tests pass a fake (no model, no processes)."""
    langs = langs or langs_wanted()
    state, jobs = {}, []
    for lang in langs:
        if lang != EN and not os.path.isdir(reels_dir(lang)):
            continue                                          # no translation yet
        st = state[lang] = Language(lang, voice_of(lang, en_voice))
        if lang != EN:      # the API reads the voice name from here; a new voice makes every old clip stale
            os.makedirs(st.out, exist_ok=True)
            write_text_if_changed(os.path.join(st.out, "voice.txt"), st.voice + "\n")
        j = st.collect(ids)
        print(lang, st.voice, len(j), "clips to make", flush=True)
        jobs += j                                             # English first
    print(len(jobs), "clips to make", flush=True)
    t0 = time.time(); done = 0
    if jobs:
        with executor or ProcessPoolExecutor(workers, initializer=_init) as ex:
            for lang, pid, i, ms in ex.map(synth, jobs, chunksize=4):
                state[lang].done(pid, i, ms); done += 1
                if done % CHECKPOINT == 0:
                    for st in state.values():
                        st.flush()
                    print(done, f"{time.time()-t0:.0f}s", flush=True)
    for st in state.values():                                 # remember what every clip was made from
        st.flush(final=True)
    print("done", done, f"in {time.time()-t0:.0f}s")
    return done


def reel_audio(path, out):
    """One reel (any language, its "lang" field) -> <out>/<i>.mp3 and <out>/full.mp3; returns (audio s, wall s)."""
    r = load_json(path, None)
    lang = r.get("lang") or EN
    voice = voice_of(lang, os.environ.get("PAPERTOK_VOICE", "af_heart"))
    _init()
    if lang != EN:
        phonemes("1", lang)                 # load the G2P (Japanese: a large dictionary) before the clock starts
    t0 = time.time(); ms = 0; names = []
    for i, s in enumerate(r["scenes"]):
        tx = speakable(s, lang)
        if not tx:
            continue
        ms += synth((lang, r["paper_id"], i, tx, voice, os.path.join(out, f"{i}.mp3")))[3]
        names.append(f"{i}.mp3")
    wall = time.time() - t0
    lst = os.path.join(out, "_list.txt")
    with open(lst, "w") as f:
        f.write("".join(f"file '{n}'\n" for n in names))
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst, "-c", "copy",
                    "full.mp3"], check=True, cwd=out)
    os.remove(lst)
    return ms / 1000, wall


if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "sample":
        _init()
        r = next(x for x in reels() if any(s.get("type") == "steps" for s in x["scenes"]))
        texts = [speakable(s) for s in r["scenes"][:4]]
        for v in sys.argv[2:]:
            t0 = time.time(); parts = []
            for n, tx in enumerate(texts):
                parts.append(synth((EN, "s", n, tx, v, os.path.join(os.getcwd(), f"_s_{v}_{n}.mp3")))[3])
            lst = "_list.txt"
            with open(lst, "w") as f:
                f.write("".join(f"file '_s_{v}_{n}.mp3'\n" for n in range(len(texts))))
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "concat", "-safe", "0", "-i", lst, "-c", "copy",
                            f"sample-{v}.mp3"], check=True)
            print(v, f"{sum(parts)/1000:.1f}s audio in {time.time()-t0:.1f}s")
        print("reel:", r["title"])
    elif mode == "reel":
        audio_s, wall = reel_audio(sys.argv[2], sys.argv[3])
        print(f"{audio_s:.1f}s audio in {wall:.1f}s ({audio_s / wall:.1f}x real time)")
    else:
        run(sys.argv[2], int(sys.argv[3]), set(sys.argv[4:]) or None)
