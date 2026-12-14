"""Force-update settings the app reads at start: GET /v1/app-config?platform=android|ios|web&build=N&lang=xx.

The app gets {"min_build", "latest_build", "url", "store_live", "message"}:
- message: the operator's note for the app's language as plain text, or "" when none is set for that language.
  On "" the app shows its own default sentence in the user's language, so a note never appears in another
  language than the app's.
- store_live: true once the store listings are public (the web app then offers "Get the app").

Stored per platform in backend/data/app-config.json as {"min_build", "latest_build", "url", "store_live",
"message": {"<lang>": "text"}}. Anything missing or bad falls back to the defaults (a plain-string message counts
as English; anything else in "message" that is not a language code is ignored).
CLI:
  python -m backend.api.appconfig show [--platform P]
  python -m backend.api.appconfig set --platform P [--min-build N] [--latest-build M] [--store-live yes|no]
                                      [--message TEXT [--lang L]] [--clear-message [--lang L]]
"""
import argparse
import json
import os
import sys
import tempfile
from pathlib import Path

from backend import i18n

PLATFORMS = ("android", "ios", "web")
URLS = {
    "android": "https://play.google.com/store/apps/details?id=com.zadcode.paperreels",
    "ios": "https://apps.apple.com/app/id6845496455",
    "web": "https://paperreels.zadcode.com/",
}
DEFAULT_PATH = Path(os.environ.get("PAPERTOK_DATA", Path(__file__).resolve().parents[1] / "data")) / "app-config.json"
MAX_MESSAGE = 200


def defaults(platform: str) -> dict:
    return {"min_build": 1, "latest_build": 1, "url": URLS[platform], "store_live": False, "message": {}}


def _read(path: Path) -> dict:
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def _int(v, fallback):
    return v if isinstance(v, int) and not isinstance(v, bool) and v >= 0 else fallback


def _messages(v) -> dict:
    """{"<lang>": "text"} from what the file holds; a plain string is the English note."""
    if isinstance(v, str):
        v = {i18n.SOURCE: v}
    if not isinstance(v, dict):
        return {}
    return {k: t.strip()[:MAX_MESSAGE] for k, t in v.items()
            if k in i18n.LANGUAGES and isinstance(t, str) and t.strip()}


def effective(path: Path, platform: str) -> dict:
    """The file's values for `platform` over the defaults. A bad value in the file falls back to the default."""
    d, stored = defaults(platform), _read(path).get(platform)
    if not isinstance(stored, dict):
        return d
    out = {"min_build": _int(stored.get("min_build"), d["min_build"]),
           "latest_build": _int(stored.get("latest_build"), d["latest_build"]),
           "url": stored["url"] if isinstance(stored.get("url"), str) and stored["url"] else d["url"],
           "store_live": stored.get("store_live") is True,
           "message": _messages(stored.get("message"))}
    if out["min_build"] > out["latest_build"]:   # a hand-edited file must never lock everybody out
        out["min_build"] = out["latest_build"]
    return out


def for_app(path: Path, platform: str, lang: str = i18n.SOURCE) -> dict:
    """What GET /v1/app-config returns: the note in the app's language only ("" = the app's own default)."""
    cfg = effective(path, platform)
    return {**cfg, "message": cfg["message"].get(i18n.parse_lang(lang), "")}


def set_config(path: Path, platform, min_build=None, latest_build=None, message=None, lang=i18n.SOURCE,
               clear_message=False, store_live=None) -> dict:
    """Change one platform and write the file atomically. Raises ValueError (nothing is written) if min > latest."""
    if platform not in PLATFORMS:
        raise ValueError(f"platform must be one of {', '.join(PLATFORMS)}")
    if lang not in i18n.LANGUAGES:
        raise ValueError(f"lang must be one of {', '.join(i18n.LANGUAGES)}")
    cur = effective(path, platform)
    if min_build is not None:
        cur["min_build"] = min_build
    if latest_build is not None:
        cur["latest_build"] = latest_build
    if store_live is not None:
        cur["store_live"] = bool(store_live)
    if clear_message:
        cur["message"].pop(lang, None)
    if message is not None:
        if not message.strip() or len(message.strip()) > MAX_MESSAGE:
            raise ValueError(f"message must be 1 to {MAX_MESSAGE} characters")
        cur["message"][lang] = message.strip()
    if cur["min_build"] < 0 or cur["latest_build"] < 0:
        raise ValueError("builds must be >= 0")
    if cur["min_build"] > cur["latest_build"]:
        raise ValueError(f"min_build {cur['min_build']} is higher than latest_build {cur['latest_build']}")
    data = _read(path)
    data[platform] = cur
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=path.parent, prefix=".app-config.", suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(data, f, indent=2, ensure_ascii=False)
            f.write("\n")
            f.flush()
            os.fsync(f.fileno())
        os.chmod(tmp, 0o644)
        os.replace(tmp, path)       # readers see the old file or the new one, never half of it
    except BaseException:
        os.unlink(tmp)
        raise
    return cur


def main(argv: list) -> int:
    ap = argparse.ArgumentParser(prog="python -m backend.api.appconfig")
    ap.add_argument("--file", type=Path, default=DEFAULT_PATH)
    sub = ap.add_subparsers(dest="cmd", required=True)
    show = sub.add_parser("show")
    show.add_argument("--platform", choices=PLATFORMS)
    st = sub.add_parser("set")
    st.add_argument("--platform", choices=PLATFORMS, required=True)
    st.add_argument("--min-build", type=int)
    st.add_argument("--latest-build", type=int)
    st.add_argument("--store-live", choices=("yes", "no"))
    st.add_argument("--message", help="a note shown on the update page and banner, in --lang")
    st.add_argument("--lang", default=i18n.SOURCE, help="language of --message / --clear-message (default en)")
    st.add_argument("--clear-message", action="store_true")
    a = ap.parse_args(argv)
    if a.cmd == "show":
        out = {p: effective(a.file, p) for p in ([a.platform] if a.platform else PLATFORMS)}
    else:
        live = None if a.store_live is None else a.store_live == "yes"
        try:
            out = {a.platform: set_config(a.file, a.platform, a.min_build, a.latest_build, a.message, a.lang,
                                          a.clear_message, live)}
        except ValueError as e:
            print(f"refused: {e}", file=sys.stderr)
            return 1
    print(json.dumps(out, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
