"""Chaos switch (SPEC §4): `python -m backend.api.chaos on|off|status`.

When on, the API adds one `quote` scene (a scene type app v1 does not know)
before `why` in every reel it serves. The switch is just a tiny JSON file.
"""
import json
import os
import re
import sys
from pathlib import Path

DATA_DIR = Path(os.environ.get("PAPERTOK_DATA", Path(__file__).resolve().parents[1] / "data"))
CHAOS_FILE = DATA_DIR / "chaos.json"


def is_on(path: Path = CHAOS_FILE) -> bool:
    try:
        return json.loads(path.read_text()).get("new_scene_type") is True
    except (OSError, ValueError, AttributeError):
        return False


def set_chaos(on: bool, path: Path = CHAOS_FILE) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps({"new_scene_type": on}))
    tmp.replace(path)  # atomic: the API never reads half a file


def pick_sentence(abstract: str, limit: int = 120) -> str:
    """A real sentence from the abstract, at most `limit` chars."""
    text = re.sub(r"\s+", " ", abstract or "").strip()
    # Split after . ! ? before a capital letter, but not after abbreviations like "vs." or "e.g."
    sentences, start = [], 0
    for m in re.finditer(r"[.!?]\s+(?=[A-Z])", text):
        if re.search(r"\b(vs|e\.g|i\.e|et al|Fig|Eq|approx|cf|Dr|No)\.$", text[start:m.start() + 1]):
            continue
        sentences.append(text[start:m.start() + 1].strip())
        start = m.end()
    sentences.append(text[start:].strip())
    sentences = [s for s in sentences if s and s[0].isalpha()]  # drop fragments like "41.73) and ..."
    fits = [s for s in sentences if 25 <= len(s) <= limit]
    if fits:
        return fits[0]
    # No short sentence: cut the first one at a word boundary.
    first = sentences[0] if sentences else text
    if len(first) <= limit:
        return first
    return first[: limit - 1].rsplit(" ", 1)[0].rstrip(",;: ") + "…"


def add_quote_scene(reel: dict, abstract: str) -> dict:
    """Return a copy of `reel` with a `quote` scene inserted before `why`."""
    authors = reel.get("authors") or [""]
    quote = {"type": "quote", "text": pick_sentence(abstract), "by": authors[0], "ms": 4000}
    scenes = list(reel.get("scenes", []))
    idx = next((i for i, s in enumerate(scenes) if s.get("type") == "why"), max(len(scenes) - 1, 0))
    scenes.insert(idx, quote)
    return {**reel, "scenes": scenes}


def main(argv: list) -> int:
    cmd = argv[0] if argv else "status"
    if cmd in ("on", "off"):
        set_chaos(cmd == "on")
    elif cmd != "status":
        print("usage: python -m backend.api.chaos on|off|status", file=sys.stderr)
        return 2
    print("chaos: " + ("ON (quote scene added to every reel)" if is_on() else "off"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
