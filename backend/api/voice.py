"""Which scenes are spoken, and what each clip was made from.

This mirrors the voice job (~/voice-gen/gen.py: speakable, for_tts, text_hash). If the job changes how it
turns a scene into speech, change it here too: the API uses it to tell a clip that is up to date from one
that is not, and to give every audio URL a ?v=<hash> that changes when the clip does.
"""
import hashlib
import os
import re

VOICE = os.environ.get("PAPERTOK_VOICE", "af_heart")


# Words the voice adds around scene text, per language (English stays byte-identical to before, so every
# existing English clip keeps its hash).
BEFORE_AFTER = {
    "en": ("Before", "After"), "es": ("Antes", "Después"), "fr": ("Avant", "Après"), "pt": ("Antes", "Depois"),
    "it": ("Prima", "Dopo"), "de": ("Vorher", "Nachher"), "hi": ("पहले", "बाद में"), "ja": ("以前", "以後"),
    "zh": ("之前", "之后"), "ar": ("قبل", "بعد"),
}
TIMES = {"en": "times", "es": "veces", "fr": "fois", "pt": "vezes", "it": "volte", "de": "mal", "hi": "गुना",
         "ja": "倍", "zh": "倍", "ar": "مرات"}
ABOUT = {"en": "about ", "es": "unos ", "fr": "environ ", "pt": "cerca de ", "it": "circa ", "de": "etwa ",
         "hi": "लगभग ", "ja": "約", "zh": "约", "ar": "حوالي "}
ARROW = {"en": " to "}       # other languages: a comma (a pause) instead of a word that may not fit the sentence


def speakable(s: dict, lang: str = "en") -> str:
    t = s.get("type")

    def g(k):
        v = s.get(k)
        return v.strip() if isinstance(v, str) else ""

    if t == "point":
        parts = [g("title"), g("text")]
    elif t == "stat":
        parts = [g("value"), g("label")]
    elif t == "steps":
        parts = [g("title"), *[str(x).strip() for x in (s.get("items") or [])]]
    elif t == "compare":
        before, after = BEFORE_AFTER.get(lang, BEFORE_AFTER["en"])
        parts = [before, g("before"), after, g("after")]
    elif t in ("hook", "why", "outro", "quote"):
        parts = [g("text")]
    else:
        parts = [g("caption")]
    return ". ".join(p for p in parts if p)


# English numbers: kokoro-onnx hands English text to espeak in pieces split at every "." and ",", so "3.4%" was
# spoken "three. four percent" and "1,204" "one, two hundred four". The decimal point is now said as "point", with
# the digits after it one by one as English reads them ("0.74" -> "zero point seven four"), and thousands
# separators are dropped. espeak also says nothing for "<" and ">", so "<2 min" was "two min": before a number they
# are now "less than" and "more than". Only a text with such a number reads differently, so only its clip gets a new
# hash and is re-voiced; until then the clip made with the old reading keeps playing (older_hashes).
# (The other languages get the same fix in the voice job, backend/voice/gen.py spoken_numbers.)
_THOUSANDS = re.compile(r"(?<![\d.,])\d{1,3}(?:,\d{3})+(?![\d,])")
_DECIMAL_POINT = re.compile(r"(?<=\d)\.(\d+)")
_LESS = re.compile(r"\s*<\s*(?=[−-]?\.?\d)")
_MORE = re.compile(r"\s*(?<![-=])>\s*(?=[−-]?\.?\d)")


def _en_numbers(text: str) -> str:
    text = _LESS.sub(" less than ", _MORE.sub(" more than ", text))
    text = _THOUSANDS.sub(lambda m: m.group(0).replace(",", ""), text)
    return _DECIMAL_POINT.sub(lambda m: " point " + " ".join(m.group(1)), text)


def for_tts(text: str, lang: str = "en", _numbers: bool = True) -> str:
    times, about = TIMES.get(lang, TIMES["en"]), ABOUT.get(lang, ABOUT["en"])
    sep = "" if lang in ("ja", "zh") else " "
    if lang == "en" and _numbers:
        text = _en_numbers(text)
    text = re.sub(r"(\d)\s*[x×]\b", lambda m: f"{m.group(1)}{sep}{times}", text) if lang == "en" else \
        re.sub(r"(\d)\s*[x×](?![A-Za-z])", lambda m: f"{m.group(1)}{sep}{times}", text)
    text = text.replace("→", ARROW["en"]) if lang == "en" else re.sub(r"\s*→\s*", ", ", text)
    text = text.replace("~", about).replace("≈", about)
    text = re.sub(r"\.\.+", ".", text)
    return re.sub(r"\s+", " ", text).strip()


def text_hash(text: str, voice: str = VOICE, lang: str = "en") -> str:
    """The clip's identity: voice + spoken text. English keeps its old formula (no language in it), so the
    existing English clips stay valid; other languages add theirs."""
    spoken = for_tts(text, lang)
    key = f"{voice}|{spoken}" if lang == "en" else f"{voice}|{lang}|{spoken}"
    return hashlib.sha1(key.encode()).hexdigest()[:12]


def older_hashes(text: str, voice: str = VOICE, lang: str = "en") -> tuple:
    """Hashes the same text had under an older reading (English before the number fix). A clip made that way is
    still served until the voice job re-voices it, so a reading fix never takes a reel off the feeds."""
    if lang != "en":
        return ()
    old = for_tts(text, lang, _numbers=False)
    if old == for_tts(text, lang):
        return ()
    return (hashlib.sha1(f"{voice}|{old}".encode()).hexdigest()[:12],)
