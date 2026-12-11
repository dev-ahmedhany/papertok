"""Force-update settings the app reads at start: GET /v1/app-config?platform=android|ios|web&build=N.

Stored in backend/data/app-config.json (per platform); anything missing falls back to DEFAULTS.
CLI:
  python -m backend.api.appconfig show [--platform P]
  python -m backend.api.appconfig set --platform P [--min-build N] [--latest-build M] [--title T] [--body B]
"""
import argparse
import json
import os
import sys
import tempfile
from pathlib import Path

PLATFORMS = ("android", "ios", "web")
DEFAULT_MESSAGE = {"title": "Update available", "body": "Please update PaperReels to keep going."}
URLS = {
    "android": "https://play.google.com/store/apps/details?id=com.zadcode.paperreels",
    "ios": "https://apps.apple.com/app/id6845496455",
    "web": "https://paperreels.zadcode.com/",
}
DEFAULT_PATH = Path(os.environ.get("PAPERTOK_DATA", Path(__file__).resolve().parents[1] / "data")) / "app-config.json"


def defaults(platform: str) -> dict:
    return {"min_build": 1, "latest_build": 1, "url": URLS[platform], "message": dict(DEFAULT_MESSAGE)}


def _read(path: Path) -> dict:
    try:
        data = json.loads(Path(path).read_text(encoding="utf-8"))
        return data if isinstance(data, dict) else {}
    except (OSError, ValueError):
        return {}


def _int(v, fallback):
    return v if isinstance(v, int) and not isinstance(v, bool) and v >= 0 else fallback


def effective(path: Path, platform: str) -> dict:
    """The file's values for `platform` over the defaults. A bad value in the file falls back to the default."""
    d, stored = defaults(platform), _read(path).get(platform)
    if not isinstance(stored, dict):
        return d
    msg = stored.get("message") if isinstance(stored.get("message"), dict) else {}
    out = {"min_build": _int(stored.get("min_build"), d["min_build"]),
           "latest_build": _int(stored.get("latest_build"), d["latest_build"]),
           "url": stored["url"] if isinstance(stored.get("url"), str) and stored["url"] else d["url"],
           "message": {k: msg[k] if isinstance(msg.get(k), str) and msg[k] else v for k, v in d["message"].items()}}
    if out["min_build"] > out["latest_build"]:   # a hand-edited file must never lock everybody out
        out["min_build"] = out["latest_build"]
    return out


def set_config(path: Path, platform, min_build=None, latest_build=None, title=None, body=None) -> dict:
    """Change one platform and write the file atomically. Raises ValueError (nothing is written) if min > latest."""
    if platform not in PLATFORMS:
        raise ValueError(f"platform must be one of {', '.join(PLATFORMS)}")
    cur = effective(path, platform)
    if min_build is not None:
        cur["min_build"] = min_build
    if latest_build is not None:
        cur["latest_build"] = latest_build
    if title is not None:
        cur["message"]["title"] = title
    if body is not None:
        cur["message"]["body"] = body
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
    st.add_argument("--title")
    st.add_argument("--body")
    a = ap.parse_args(argv)
    if a.cmd == "show":
        out = {p: effective(a.file, p) for p in ([a.platform] if a.platform else PLATFORMS)}
    else:
        try:
            out = {a.platform: set_config(a.file, a.platform, a.min_build, a.latest_build, a.title, a.body)}
        except ValueError as e:
            print(f"refused: {e}", file=sys.stderr)
            return 1
    print(json.dumps(out, indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
