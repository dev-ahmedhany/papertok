"""The ten languages of PaperReels (owner decision 2026-12-14): app UI, reel text and narration.

English is the source: `reels/<id>.json`, `audio/<id>/`. A translation lives in `reels/<lang>/<id>.json` with
its clips in `audio/<lang>/<id>/`. Clients ask with `?lang=`; anything missing or unknown is English, so the
workshop apps and every build before the language switch keep getting exactly what they got before.
"""
import math
import re

SOURCE = "en"
# code -> (native name, right-to-left)
LANGUAGES = {
    "en": ("English", False),
    "es": ("Español", False),
    "fr": ("Français", False),
    "pt": ("Português", False),
    "it": ("Italiano", False),
    "de": ("Deutsch", False),
    "hi": ("हिन्दी", False),
    "ja": ("日本語", False),
    "zh": ("中文", False),
    "ar": ("العربية", True),
}
CODES = tuple(LANGUAGES)
TRANSLATED = tuple(c for c in CODES if c != SOURCE)

# Text limits are written for English. CJK packs more meaning per character (and each glyph is about twice as
# wide), so the limit shrinks; the Latin-script languages, Hindi and Arabic run longer, so it grows a little.
LENGTH_FACTOR = {"en": 1.0, "ja": 0.6, "zh": 0.6, "es": 1.25, "fr": 1.25, "pt": 1.25, "it": 1.25, "de": 1.25,
                 "hi": 1.25, "ar": 1.25}

# Fixed, reviewed wording; never left to a translation model.
PREPRINT = {
    "en": "Preprint, not peer reviewed.",
    "es": "Preprint, sin revisión por pares.",
    "fr": "Prépublication, non évaluée par les pairs.",
    "pt": "Preprint, sem revisão por pares.",
    "it": "Preprint, non sottoposto a revisione paritaria.",
    "de": "Preprint, nicht begutachtet.",
    "hi": "प्रीप्रिंट, सहकर्मी समीक्षा नहीं हुई।",
    "ja": "プレプリント（査読前）。",
    "zh": "预印本，未经同行评审。",
    "ar": "نسخة أولية لم تخضع لمراجعة الأقران.",
}
NOT_MEDICAL = {
    "en": "Not medical advice.",
    "es": "No es un consejo médico.",
    "fr": "Ceci n'est pas un avis médical.",
    "pt": "Não é aconselhamento médico.",
    "it": "Non è un consiglio medico.",
    "de": "Keine medizinische Beratung.",
    "hi": "यह चिकित्सीय सलाह नहीं है।",
    "ja": "医学的な助言ではありません。",
    "zh": "不构成医疗建议。",
    "ar": "ليست نصيحة طبية.",
}
# Every reel is written and read aloud by AI (the summary by a language model, the voice by a TTS model). Said on
# every reel, in the reader's language: honest, and the Arabic voice's licence (Supertonic, OpenRAIL-M) requires
# that machine-made content says so.
AI_MADE = {
    "en": "AI summary and voice.",
    "es": "Resumen y voz con IA.",
    "fr": "Résumé et voix par IA.",
    "pt": "Resumo e voz por IA.",
    "it": "Riassunto e voce con IA.",
    "de": "Zusammenfassung und Stimme per KI.",
    "hi": "सारांश और आवाज़ AI से।",
    "ja": "要約と音声はAIによるものです。",
    "zh": "摘要和语音由 AI 生成。",
    "ar": "الملخص والصوت بالذكاء الاصطناعي.",
}


def parse_lang(value) -> str:
    """?lang= -> a supported code; region tags are cut (pt-BR -> pt, zh-Hans -> zh); anything else -> English."""
    if not isinstance(value, str):
        return SOURCE
    code = value.strip().lower().replace("_", "-").split("-")[0]
    return code if code in LANGUAGES else SOURCE


def notice(source: str, health: bool, lang: str) -> str:
    """The line shown under a reel. It always says the summary and the voice are made by AI (AI_MADE), then:
    arXiv = preprint; medRxiv = preprint + not medical advice; a peer-reviewed (OpenAlex) paper in a health interest
    = not medical advice; any other peer-reviewed paper = nothing more."""
    lang = lang if lang in LANGUAGES else SOURCE
    if source == "medrxiv":
        rest = f"{PREPRINT[lang]} {NOT_MEDICAL[lang]}"
    elif source == "openalex":
        rest = NOT_MEDICAL[lang] if health else ""
    else:
        rest = PREPRINT[lang]   # arxiv (the default source)
    return f"{AI_MADE[lang]} {rest}".strip()


SHORT_FIELD = 16   # labels and values this short are mostly numbers and names: CJK keeps the full limit


def max_len(limit, lang: str):
    """A catalog text limit for this language (None stays None). A short field (a value like "33.5–46.5%", a
    label like "1994 to 2018") never shrinks: its numbers alone may fill it, and numbers cannot be shortened."""
    if limit is None:
        return None
    factor = LENGTH_FACTOR.get(lang, 1.0)
    if factor < 1.0 and limit <= SHORT_FIELD:
        return limit
    return max(1, math.ceil(limit * factor))


# A number may follow a non-Latin letter (Arabic "و71" = "and 71", Chinese "第3"); digits glued to a Latin
# letter ("GPT4", "x86") are part of a name on both sides, so they are skipped.
_NUM = re.compile(r"(?<![A-Za-z0-9_.])[-−]?\d+(?:[.,]\d+)*")


def numbers(text: str) -> list:
    """The numbers in a text, normalised, so a translation can be checked against its English source.
    Thousands separators are dropped ("1,204" and "1.204" and "1 204" all read 1204 only when the group has 3
    digits); a single decimal comma becomes a point ("3,4" -> 3.4). The minus sign may be ASCII or U+2212."""
    out = []
    if not isinstance(text, str):
        return out
    # join digit groups split by a (narrow) no-break space: "1 204" -> "1204"
    text = re.sub(r"(?<=\d)[   ](?=\d{3}\b)", "", text)
    for m in _NUM.finditer(text):
        s = m.group(0).replace("−", "-")
        parts = re.split(r"[.,]", s)
        if len(parts) > 1 and all(len(p) == 3 for p in parts[1:]):
            s = "".join(parts)                       # thousands groups
        elif len(parts) == 2:
            s = parts[0] + "." + parts[1]            # one decimal mark
        else:
            s = s.replace(",", "")
        try:
            out.append(float(s))
        except ValueError:
            continue
    return out
