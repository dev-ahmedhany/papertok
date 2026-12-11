#!/usr/bin/env python3
"""Store listing as code: docs/store-listing.md  ->  store/play and store/appstore (fastlane layout).

  tool/store_metadata.py build     write the text files (committed) and copy the images (not committed)
  tool/store_metadata.py check     validate limits, URLs, image sizes; fail if committed text is stale

Source of truth for the words: docs/store-listing.md. Images come from showcase/out (agent 6) and
app/assets/brand/icon-1024.png. Only needs Python 3 and Pillow.
"""
import re
import shutil
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
LISTING = ROOT / "docs" / "store-listing.md"
PLAY = ROOT / "store" / "play" / "metadata" / "android" / "en-US"
IOS = ROOT / "store" / "appstore" / "metadata" / "en-US"
IOS_SHOTS = ROOT / "store" / "appstore" / "screenshots" / "en-US"
PRIVACY_URL = "https://paperreels.zadcode.com/privacy/"
SUPPORT_URL = "https://paperreels.zadcode.com/support/"
IOS_SIZES = {"appstore-6.9": (1320, 2868), "appstore-6.5": (1284, 2778)}  # 6.9" and 6.5"


def listing():
    t = LISTING.read_text()
    row = lambda name: re.search(r"^\| " + re.escape(name) + r" \| \d+ \| `(.+)` \|$", t, re.M).group(1)
    full = re.search(r"full description.*?```\n(.*?)```", t, re.S | re.I).group(1).rstrip("\n")
    return {
        "name": row("App name (both stores)"), "short": row("Play — short description"),
        "subtitle": row("App Store — subtitle"), "promo": row("App Store — promotional text"),
        "keywords": row("App Store — keywords"), "full": full,
    }


def limits(d):
    return [("Play title", d["name"], 30), ("Play short description", d["short"], 80),
            ("Play full description", d["full"], 4000), ("App Store name", d["name"], 30),
            ("App Store subtitle", d["subtitle"], 30), ("App Store keywords", d["keywords"], 100),
            ("App Store promotional text", d["promo"], 170), ("App Store description", d["full"], 4000)]


def text_files(d):
    return {
        PLAY / "title.txt": d["name"], PLAY / "short_description.txt": d["short"],
        PLAY / "full_description.txt": d["full"],
        IOS / "name.txt": d["name"], IOS / "subtitle.txt": d["subtitle"], IOS / "description.txt": d["full"],
        IOS / "keywords.txt": d["keywords"], IOS / "promotional_text.txt": d["promo"],
        IOS / "support_url.txt": SUPPORT_URL, IOS / "privacy_url.txt": PRIVACY_URL,
    }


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
    d = listing()
    for path, text in text_files(d).items():
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text + "\n")
    for src, dst in image_plan():
        dst.parent.mkdir(parents=True, exist_ok=True)
        if dst.name == "icon.png":  # Play wants 512x512
            Image.open(src).convert("RGBA").resize((512, 512), Image.LANCZOS).save(dst)
        else:
            shutil.copyfile(src, dst)


def check():
    d, bad = listing(), 0
    def report(ok, msg):
        nonlocal bad
        bad += not ok
        print(("OK  " if ok else "BAD ") + msg)
    for name, text, lim in limits(d):
        report(len(text) <= lim, f"{len(text):4}/{lim:<4} {name}")
    for path, text in text_files(d).items():
        report(path.exists() and path.read_text() == text + "\n", f"file up to date: {path.relative_to(ROOT)}")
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
    if cmd == "build":
        build()
    elif cmd != "check":
        sys.exit(__doc__)
    sys.exit(1 if check() else 0)
