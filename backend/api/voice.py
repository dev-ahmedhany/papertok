"""Which scenes are spoken, and what each clip was made from.

This mirrors the voice job (~/voice-gen/gen.py: speakable, for_tts, text_hash). If the job changes how it
turns a scene into speech, change it here too: the API uses it to tell a clip that is up to date from one
that is not, and to give every audio URL a ?v=<hash> that changes when the clip does.
"""
import hashlib
import os
import re

VOICE = os.environ.get("PAPERTOK_VOICE", "af_heart")


def speakable(s: dict) -> str:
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
        parts = ["Before", g("before"), "After", g("after")]
    elif t in ("hook", "why", "outro", "quote"):
        parts = [g("text")]
    else:
        parts = [g("caption")]
    return ". ".join(p for p in parts if p)


def for_tts(text: str) -> str:
    text = re.sub(r"(\d)\s*[x×]\b", r"\1 times", text)
    text = text.replace("→", " to ").replace("~", "about ").replace("≈", "about ")
    text = re.sub(r"\.\.+", ".", text)
    return re.sub(r"\s+", " ", text).strip()


def text_hash(text: str, voice: str = VOICE) -> str:
    return hashlib.sha1((voice + "|" + for_tts(text)).encode()).hexdigest()[:12]
