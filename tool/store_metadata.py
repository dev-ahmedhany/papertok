#!/usr/bin/env python3
"""Store listing as code: docs/store-listing.md  ->  store/play and store/appstore (fastlane layout), ten languages.

  tool/store_metadata.py build     write the text files of every locale (committed) and copy the images (not
                                   committed); `write` does the same
  tool/store_metadata.py check     validate every locale (limits, wording, locale codes), the URLs, the screenshot
                                   captions and the image sizes; fail if a generated file is missing, stale or left over

Source of truth for the words: docs/store-listing.md. English comes first; each translation is a
"### <lang> · <name>" section under "## Translations" with the same table and blocks. Screenshot captions:
store/screenshot-captions.json. Images come from showcase/out (agent 6) and app/assets/brand/icon-1024.png and go to
the English listing only: both stores show the default language's images for a language that has none.
Only needs Python 3 and Pillow.
"""
import json
import re
import shutil
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
LISTING = ROOT / "docs" / "store-listing.md"
CAPTIONS = ROOT / "store" / "screenshot-captions.json"
PLAY_ROOT = ROOT / "store" / "play" / "metadata" / "android"
IOS_ROOT = ROOT / "store" / "appstore" / "metadata"
PLAY = PLAY_ROOT / "en-US"
IOS = IOS_ROOT / "en-US"
IOS_SHOTS = ROOT / "store" / "appstore" / "screenshots" / "en-US"
PRIVACY_URL = "https://paperreels.zadcode.com/privacy/"
SUPPORT_URL = "https://paperreels.zadcode.com/support/"
IOS_SIZES = {"appstore-6.9": (1320, 2868), "appstore-6.5": (1284, 2778)}  # 6.9" and 6.5"

SOURCE = "en"
# language -> (Google Play locale, App Store Connect locale). The same ten codes as backend/i18n.py.
LOCALES = {
    "en": ("en-US", "en-US"), "es": ("es-ES", "es-ES"), "fr": ("fr-FR", "fr-FR"), "pt": ("pt-BR", "pt-BR"),
    "it": ("it-IT", "it"), "de": ("de-DE", "de-DE"), "hi": ("hi-IN", "hi"), "ja": ("ja-JP", "ja"),
    "zh": ("zh-CN", "zh-Hans"), "ar": ("ar", "ar-SA"),
}
# Every locale folder fastlane accepts, copied 2026-12-14 from fastlane master. Play: supply/lib/supply/languages.rb
# (the Play Console list; written there with "_", the API and the folders use "-"). App Store:
# fastlane_core/lib/fastlane_core/languages.rb (deliver refuses any other folder name).
PLAY_LOCALES = frozenset("""
af am ar az-AZ be bg bn-BD ca cs-CZ da-DK de-DE el-GR en-AU en-CA en-GB en-IN en-SG en-US en-ZA es-419 es-ES es-US
et eu-ES fa fi-FI fil fr-CA fr-FR gl-ES hi-IN hr hu-HU hy-AM id is-IS it-IT iw-IL ja-JP ka-GE km-KH kn-IN ko-KR
ky-KG lo-LA lt lv mk-MK ml-IN mn-MN mr-IN ms ms-MY my-MM ne-NP nl-NL no-NO pl-PL pt-BR pt-PT rm ro ru-RU si-LK sk
sl sr sv-SE sw ta-IN te-IN th tr-TR uk vi zh-CN zh-HK zh-TW zu""".split())
APPSTORE_LOCALES = frozenset("""
ar-SA bn-BD ca cs da de-DE el en-AU en-CA en-GB en-US es-ES es-MX fi fr-CA fr-FR gu-IN he hi hr hu id it ja kn-IN
ko ml-IN mr-IN ms nl-NL no or-IN pa-IN pl pt-BR pt-PT ro ru sk sl-SI sv ta-IN te-IN th tr uk ur-PK vi zh-Hans
zh-Hant""".split())

ROWS = {"name": "App name (both stores)", "short": "Play — short description", "subtitle": "App Store — subtitle",
        "promo": "App Store — promotional text", "keywords": "App Store — keywords"}
# (label, field, limit, unit). App Store Connect counts keywords in UTF-8 bytes (a CJK or Devanagari character is 3,
# an Arabic one 2); every other field counts characters.
LIMITS = [("Play title", "name", 30, "chars"), ("Play short", "short", 80, "chars"),
          ("Play full", "full", 4000, "chars"), ("Play release notes", "notes", 500, "chars"),
          ("App Store name", "name", 30, "chars"), ("App Store subtitle", "subtitle", 30, "chars"),
          ("App Store promo", "promo", 170, "chars"), ("App Store keywords", "keywords", 100, "bytes"),
          ("App Store description", "full", 4000, "chars"), ("App Store release notes", "notes", 4000, "chars")]

# Never "TikTok"; reels are 30 seconds, so never "one minute" (or 60 seconds) in any language.
BANNED_ANY = [r"tik\s*-?\s*tok", r"\b(?:one|1)[\s-]*minutes?\b", r"\b60[\s-]*seconds?\b"]
BANNED = {
    "en": [],
    "es": [r"\b(?:un|1)\s+minuto\b", r"\b60\s+segundos\b"],
    "fr": [r"\b(?:une|1)\s+minute\b", r"\b60\s+secondes\b"],
    "pt": [r"\b(?:um|1)\s+minuto\b", r"\b60\s+segundos\b"],
    "it": [r"\b(?:un|1)\s+minuto\b", r"\b60\s+secondi\b"],
    "de": [r"\b(?:eine[rn]?|1)\s+minute\b", r"einminüt", r"\b60\s+sekunden\b", r"60-sekunden"],
    "hi": [r"एक\s*मिनट", r"1\s*मिनट", r"60\s*सेकंड"],
    "ja": [r"[1１一]\s*分", r"60\s*秒"],
    "zh": [r"[1１一]\s*分钟", r"60\s*秒"],
    "ar": [r"دقيقة\s+واحدة", r"الدقيقة\s+الواحدة", r"\b1\s+دقيقة", r"60\s+ثانية"],
}
# The six store screenshots (showcase/screenshots/store-wave8.mjs). Captions stay short: at most 6 words where words
# are spaced, at most 14 characters in Japanese and Chinese.
SHOTS = ("chart", "story", "dentistry", "all-topics", "for-you", "saved")
CAPTION_MAX_WORDS, CAPTION_MAX_CJK_CHARS = 6, 14


def _section(text, lang):
    """The part of the doc that holds one language: English before '## Translations', the rest by heading."""
    head, sep, tail = text.partition("\n## Translations\n")
    if lang == SOURCE:
        return head
    if not sep:
        raise ValueError("no '## Translations' section")
    m = re.search(r"^### " + re.escape(lang) + r" · .*?(?=^### |^## |\Z)", tail, re.M | re.S)
    if not m:
        raise ValueError(f"no '### {lang} · …' section under '## Translations'")
    return m.group(0)


def _block_after(sec, heading):
    """The first ``` block after the first heading line that contains `heading`."""
    m = re.search(r"^#+ [^\n]*" + heading + r"[^\n]*$", sec, re.M | re.I)
    b = m and re.search(r"^```\n(.*?)\n```$", sec[m.end():], re.M | re.S)
    if not b:
        raise ValueError(f"no ``` block after a '{heading}' heading")
    return b.group(1)


def parse(text, lang):
    """One language's fields from the doc: name, short, subtitle, promo, keywords, full, notes."""
    sec, d = _section(text, lang), {}
    for key, label in ROWS.items():
        m = re.search(r"^\| " + re.escape(label) + r" \| \d+ \| `(.+)` \|$", sec, re.M)
        if not m:
            raise ValueError(f"{lang}: no table row '{label}'")
        d[key] = m.group(1)
    d["full"] = _block_after(sec, "full description")
    d["notes"] = _block_after(sec, "release notes")
    return d


def listings(text=None):
    text = LISTING.read_text(encoding="utf-8") if text is None else text
    return {lang: parse(text, lang) for lang in LOCALES}


def listing():
    """The English listing (kept for callers of the one-language version)."""
    return listings()[SOURCE]


def measure(value, unit):
    return len(value.encode("utf-8")) if unit == "bytes" else len(value)


def limit_failures(d):
    """[(label, measured, limit, unit)] for every field over its limit."""
    return [(label, measure(d[f], unit), lim, unit) for label, f, lim, unit in LIMITS if measure(d[f], unit) > lim]


def banned_hits(lang, value):
    return [p for p in BANNED_ANY + BANNED[lang] if re.search(p, value, re.I)]


def wording_problems(lang, d):
    probs = [f"{f}: '{p}'" for f, v in d.items() for p in banned_hits(lang, v)]
    if d["name"] != "PaperReels":
        probs.append("name is not 'PaperReels'")
    for must in ("PaperReels", "arXiv", "paperreels.zadcode.com/dentistry", "30"):
        if must not in d["full"]:
            probs.append(f"full description does not mention '{must}'")
    kws = d["keywords"].split(",")
    if any(k != k.strip() or not k for k in kws):
        probs.append("keywords: empty or space-padded entry")
    if len({k.lower() for k in kws}) != len(kws):
        probs.append("keywords: duplicate entry")
    if "paperreels" in d["keywords"].lower():
        probs.append("keywords: repeats the app name")
    return probs


def text_files(all_listings, root=ROOT):
    """{path: text} for every generated text file of every locale."""
    out = {}
    for lang, (play, ios) in LOCALES.items():
        d = all_listings[lang]
        p = root / PLAY_ROOT.relative_to(ROOT) / play
        i = root / IOS_ROOT.relative_to(ROOT) / ios
        out.update({
            p / "title.txt": d["name"], p / "short_description.txt": d["short"],
            p / "full_description.txt": d["full"], p / "changelogs" / "default.txt": d["notes"],
            i / "name.txt": d["name"], i / "subtitle.txt": d["subtitle"], i / "description.txt": d["full"],
            i / "keywords.txt": d["keywords"], i / "promotional_text.txt": d["promo"],
            i / "release_notes.txt": d["notes"], i / "support_url.txt": SUPPORT_URL, i / "privacy_url.txt": PRIVACY_URL,
        })
    return out


def write_text_files(all_listings, root=ROOT):
    for path, text in text_files(all_listings, root).items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text + "\n", encoding="utf-8")


def stale_problems(all_listings, root=ROOT):
    """Generated text files that are missing, out of date, or left over (a file or locale folder nobody writes)."""
    want = text_files(all_listings, root)
    probs = []
    for path, text in want.items():
        if not path.exists():
            probs.append(f"missing {path.relative_to(root)}")
        elif path.read_text(encoding="utf-8") != text + "\n":
            probs.append(f"stale {path.relative_to(root)} (run: python3 tool/store_metadata.py build)")
    for base in (root / PLAY_ROOT.relative_to(ROOT), root / IOS_ROOT.relative_to(ROOT)):
        for path in sorted(base.rglob("*")) if base.exists() else []:
            rel = path.relative_to(base)
            if "images" in rel.parts or path.name.startswith("."):
                continue  # images are copied at build time and not committed
            if path.is_file() and path not in want:
                probs.append(f"left over {path.relative_to(root)}")
            elif path.is_dir() and len(rel.parts) == 1 and not any(p.is_relative_to(path) for p in want):
                probs.append(f"left over locale folder {path.relative_to(root)}")
    return probs


def locale_problems():
    probs = [f"Play locale {p} ({lang}) is not a fastlane supply language"
             for lang, (p, _) in LOCALES.items() if p not in PLAY_LOCALES]
    probs += [f"App Store locale {i} ({lang}) is not a fastlane deliver language"
              for lang, (_, i) in LOCALES.items() if i not in APPSTORE_LOCALES]
    for n, codes in (("Play", [p for p, _ in LOCALES.values()]), ("App Store", [i for _, i in LOCALES.values()])):
        if len(set(codes)) != len(codes):
            probs.append(f"{n} locale used twice")
    return probs


def caption_problems(captions):
    """store/screenshot-captions.json: {"shots": [...], "captions": {lang: {shot: text}}}."""
    probs = []
    if tuple(captions.get("shots", ())) != SHOTS:
        probs.append(f"shots must be {list(SHOTS)}")
    got = captions.get("captions", {})
    if set(got) != set(LOCALES):
        probs.append(f"languages {sorted(got)} != {sorted(LOCALES)}")
    for lang in LOCALES:
        caps = got.get(lang, {})
        for shot in SHOTS:
            c = caps.get(shot, "")
            if not c.strip():
                probs.append(f"{lang} {shot}: missing")
                continue
            if lang in ("ja", "zh"):
                if len(c) > CAPTION_MAX_CJK_CHARS:
                    probs.append(f"{lang} {shot}: {len(c)} characters > {CAPTION_MAX_CJK_CHARS}")
            elif len(c.split()) > CAPTION_MAX_WORDS:
                probs.append(f"{lang} {shot}: {len(c.split())} words > {CAPTION_MAX_WORDS}")
            probs += [f"{lang} {shot}: '{p}'" for p in banned_hits(lang, c)]
        if "30" not in caps.get("dentistry", ""):
            probs.append(f"{lang} dentistry: must say 30 (seconds)")
        if set(caps) - set(SHOTS):
            probs.append(f"{lang}: unknown shots {sorted(set(caps) - set(SHOTS))}")
    return probs


def image_plan():
    """(source, destination) pairs for every image the stores need."""
    out = ROOT / "showcase" / "out"
    plan = [(ROOT / "app/assets/brand/icon-1024.png", PLAY / "images/icon.png"),
            (out / "store/feature-graphic-1024x500.png", PLAY / "images/featureGraphic.png")]
    for src in sorted((out / "play").glob("*.png")):
        plan.append((src, PLAY / "images/phoneScreenshots" / src.name))
    for folder, prefix in (("appstore-6.9", "69"), ("appstore-6.5", "65")):
        for src in sorted((out / folder).glob("*.png")):
            plan.append((src, IOS_SHOTS / f"{prefix}-{src.name}"))
    return plan


def build():
    write_text_files(listings())
    for src, dst in image_plan():
        dst.parent.mkdir(parents=True, exist_ok=True)
        if dst.name == "icon.png":  # Play wants 512x512
            Image.open(src).convert("RGBA").resize((512, 512), Image.LANCZOS).save(dst)
        else:
            shutil.copyfile(src, dst)


def check():
    bad = 0

    def report(ok, msg):
        nonlocal bad
        bad += not ok
        print(("OK  " if ok else "BAD ") + msg)

    probs = locale_problems()
    report(not probs, "locale codes: Play " + " ".join(p for p, _ in LOCALES.values())
           + " · App Store " + " ".join(i for _, i in LOCALES.values()))
    for p in probs:
        report(False, p)
    try:
        all_listings = listings()
    except ValueError as e:
        report(False, f"{LISTING.relative_to(ROOT)}: {e}")
        return bad
    for lang, d in all_listings.items():
        fails = limit_failures(d)
        counts = " · ".join(f"{label} {measure(d[f], unit)}/{lim}{' B' if unit == 'bytes' else ''}"
                            for label, f, lim, unit in LIMITS)
        report(not fails, f"{lang} limits: {counts}")
        for label, n, lim, unit in fails:
            report(False, f"{lang} {label}: {n} {unit} > {lim}")
        probs = wording_problems(lang, d)
        report(not probs, f"{lang} wording: PaperReels, arXiv, /dentistry, 30 seconds; no TikTok, no one minute")
        for p in probs:
            report(False, f"{lang} {p}")
    probs = stale_problems(all_listings)
    report(not probs, f"text files up to date: {len(text_files(all_listings))} in {len(LOCALES)} Play "
                      f"and {len(LOCALES)} App Store locales, none left over")
    for p in probs:
        report(False, p)
    try:
        probs = caption_problems(json.loads(CAPTIONS.read_text(encoding="utf-8")))
    except (OSError, ValueError) as e:
        probs = [f"{CAPTIONS.relative_to(ROOT)}: {e}"]
    report(not probs, f"screenshot captions: {len(SHOTS)} shots x {len(LOCALES)} languages, short")
    for p in probs:
        report(False, p)
    for u in (PRIVACY_URL, SUPPORT_URL):
        report(re.fullmatch(r"https://paperreels\.zadcode\.com/(privacy|support)/", u) is not None, f"url {u}")
    shots = {"play": 0, "69": 0, "65": 0}
    for src, dst in image_plan():
        if not src.exists():
            report(False, f"missing source {src.relative_to(ROOT)}"); continue
        w, h = Image.open(src).size
        if dst.name == "icon.png":
            report(w == h and w >= 512, f"icon source {w}x{h} (resized to 512x512)")
        elif dst.name == "featureGraphic.png":
            report((w, h) == (1024, 500), f"feature graphic {w}x{h} == 1024x500")
        elif "phoneScreenshots" in str(dst):
            shots["play"] += 1
            report(320 <= min(w, h) and max(w, h) <= 3840 and max(w, h) <= 2 * min(w, h), f"play screenshot {src.name} {w}x{h}")
        else:
            key = dst.name[:2]; shots[key] += 1
            want = IOS_SIZES["appstore-6.9" if key == "69" else "appstore-6.5"]
            report((w, h) == want, f"app store {key} screenshot {src.name} {w}x{h} == {want[0]}x{want[1]}")
    report(2 <= shots["play"] <= 8, f"play phone screenshots: {shots['play']} (2-8)")
    for k in ("69", "65"):
        report(1 <= shots[k] <= 10, f"app store {k} screenshots: {shots[k]} (1-10)")
    return bad


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "check"
    if cmd in ("build", "write"):
        build()
    elif cmd != "check":
        sys.exit(__doc__)
    sys.exit(1 if check() else 0)
