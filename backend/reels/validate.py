"""Validate a reel JSON against SPEC section 4 (schema 1). Standard library only."""
import json
import re

TRACKS = {"ai", "security", "cloud", "apps", "robotics", "science"}
ACCENTS = {"violet", "teal", "amber", "rose", "sky", "lime"}
ICONS = set(
    "psychology memory bolt speed security lock cloud hub science insights smart_toy "
    "visibility translate code bug_report rocket_launch savings eco health_and_safety "
    "school groups auto_graph functions image mic videocam public lightbulb warning "
    "check_circle".split()
)

# scene type -> {field: max length}; "ms" is added to all; "items" is special.
SCENE_FIELDS = {
    "hook": {"text": 90},
    "point": {"icon": None, "title": 28, "text": 120},
    "stat": {"value": 10, "label": 60},
    "compare": {"before_label": 12, "before": 70, "after_label": 12, "after": 70},
    "steps": {"title": 28},  # + items
    "why": {"text": 140},
    "outro": {"text": 40},
}

TOP_FIELDS = {
    "schema", "paper_id", "lang", "title", "authors", "more_authors", "track",
    "category", "published", "accent", "emoji", "scenes", "links",
}
# the API adds these on top of the stored reel; tolerate them (fixtures have them)
API_FIELDS = {"feed_rank", "upvotes"}

ID_RE = re.compile(r"^\d{4}\.\d{4,5}$")
DATE_RE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
MARKUP_RE = re.compile(r"\\\(|\\\[|\$\$|\\[a-zA-Z]+\{|\*\*|`|^#+\s|\]\(")


def _is_str(v):
    return isinstance(v, str) and v.strip() != ""


def _is_one_emoji(s):
    """Exactly one emoji: a symbol, a ZWJ sequence (family), or a flag; modifiers allowed."""
    if not _is_str(s):
        return False
    core = "".join(c for c in s if c != "\ufe0f" and not 0x1F3FB <= ord(c) <= 0x1F3FF)
    if "\u200d" in core:
        parts = core.split("\u200d")
        return all(len(p) == 1 and ord(p) >= 0x2190 for p in parts)
    if len(core) == 2 and all(0x1F1E6 <= ord(c) <= 0x1F1FF for c in core):
        return True  # flag
    return len(core) == 1 and ord(core) >= 0x2190


def _check_text(errs, where, value, max_len):
    if not _is_str(value):
        errs.append(f"{where}: must be a non-empty string")
        return
    if max_len is not None and len(value) > max_len:
        errs.append(f"{where}: {len(value)} chars, max {max_len}")
    if MARKUP_RE.search(value):
        errs.append(f"{where}: contains LaTeX/markdown")
    if "this paper" in value.lower():
        errs.append(f"{where}: must not say 'this paper'")


def validate_scene(s, i):
    errs = []
    w = f"scenes[{i}]"
    if not isinstance(s, dict):
        return [f"{w}: must be an object"]
    t = s.get("type")
    if t not in SCENE_FIELDS:
        return [f"{w}: unknown type {t!r} (allowed: {', '.join(SCENE_FIELDS)})"]
    w = f"scenes[{i}] ({t})"
    allowed = set(SCENE_FIELDS[t]) | {"type", "ms"}
    if t == "steps":
        allowed.add("items")
    for k in sorted(set(s) - allowed):
        errs.append(f"{w}: unexpected field {k!r}")
    for k in sorted(allowed - set(s)):
        errs.append(f"{w}: missing field {k!r}")
    ms = s.get("ms")
    if isinstance(ms, bool) or not isinstance(ms, int):
        errs.append(f"{w}.ms: must be an int")
    elif not 2500 <= ms <= 7000:
        errs.append(f"{w}.ms: {ms} not in 2500..7000")
    for k, mx in SCENE_FIELDS[t].items():
        if k not in s:
            continue
        if k == "icon":
            if s[k] not in ICONS:
                errs.append(f"{w}.icon: {s[k]!r} not in the allowed icon list")
        else:
            _check_text(errs, f"{w}.{k}", s[k], mx)
    if t == "steps" and "items" in s:
        items = s["items"]
        if not isinstance(items, list) or not 2 <= len(items) <= 4:
            errs.append(f"{w}.items: must be a list of 2-4 strings")
        else:
            for j, it in enumerate(items):
                _check_text(errs, f"{w}.items[{j}]", it, 24)
    return errs


def numbers_in(text):
    """Digit groups of a string, e.g. '98.5%' -> ['98.5']; '1,000' -> ['1000']."""
    return re.findall(r"\d+(?:\.\d+)?", text.replace(",", ""))


def validate_reel(reel, abstract=None):
    """Return a list of error strings (empty = valid).

    If `abstract` is given, also check each stat's number literally appears in it.
    """
    errs = []
    if not isinstance(reel, dict):
        return ["reel: must be a JSON object"]
    for k in sorted(set(reel) - TOP_FIELDS - API_FIELDS):
        errs.append(f"unexpected top-level field {k!r}")
    for k in sorted(TOP_FIELDS - set(reel)):
        errs.append(f"missing top-level field {k!r}")

    if reel.get("schema") != 1 or isinstance(reel.get("schema"), bool):
        errs.append("schema: must be 1")
    pid = reel.get("paper_id")
    if not isinstance(pid, str) or not ID_RE.match(pid):
        errs.append(f"paper_id: {pid!r} is not an arXiv id like 2612.12474")
    if reel.get("lang") != "en":
        errs.append("lang: must be 'en'")
    _check_text(errs, "title", reel.get("title"), None)
    if reel.get("track") not in TRACKS:
        errs.append(f"track: {reel.get('track')!r} not in {sorted(TRACKS)}")
    if not _is_str(reel.get("category")):
        errs.append("category: must be a non-empty string")
    pub = reel.get("published")
    if not isinstance(pub, str) or not DATE_RE.match(pub):
        errs.append("published: must be YYYY-MM-DD")
    if reel.get("accent") not in ACCENTS:
        errs.append(f"accent: {reel.get('accent')!r} not in {sorted(ACCENTS)}")
    if not _is_one_emoji(reel.get("emoji")):
        errs.append(f"emoji: {reel.get('emoji')!r} must be exactly one emoji")

    authors, more = reel.get("authors"), reel.get("more_authors")
    if not isinstance(authors, list) or not 1 <= len(authors) <= 3 or not all(_is_str(a) for a in authors):
        errs.append("authors: must be a list of 1-3 names (first 3 authors)")
    if isinstance(more, bool) or not isinstance(more, int) or more < 0:
        errs.append("more_authors: must be an int >= 0")
    elif isinstance(authors, list) and len(authors) < 3 and more != 0:
        errs.append("more_authors: must be 0 when there are fewer than 3 authors")

    links = reel.get("links")
    if isinstance(pid, str):
        want = {
            "arxiv": f"https://arxiv.org/abs/{pid}",
            "pdf": f"https://arxiv.org/pdf/{pid}",
            "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}",
        }
        if links != want:
            errs.append(f"links: must be exactly {want}")

    scenes = reel.get("scenes")
    if not isinstance(scenes, list):
        errs.append("scenes: must be a list")
        return errs
    if not 5 <= len(scenes) <= 7:
        errs.append(f"scenes: {len(scenes)} scenes, need 5-7")
    if scenes and isinstance(scenes[0], dict) and scenes[0].get("type") != "hook":
        errs.append("scenes[0]: first scene must be 'hook'")
    if scenes and isinstance(scenes[-1], dict) and scenes[-1].get("type") != "outro":
        errs.append("scenes[-1]: last scene must be 'outro'")
    for i, s in enumerate(scenes):
        errs += validate_scene(s, i)
        if isinstance(s, dict) and s.get("type") in ("hook", "outro") and 0 < i < len(scenes) - 1:
            errs.append(f"scenes[{i}]: '{s['type']}' only allowed at its own end of the reel")
    total = sum(s["ms"] for s in scenes if isinstance(s, dict) and isinstance(s.get("ms"), int))
    if not 22000 <= total <= 38000:
        errs.append(f"scenes: total {total} ms not in 22000..38000")

    if abstract is not None:
        pool = set(numbers_in(abstract))
        for i, s in enumerate(scenes):
            if isinstance(s, dict) and s.get("type") == "stat" and isinstance(s.get("value"), str):
                nums = numbers_in(s["value"])
                if not nums:
                    errs.append(f"scenes[{i}].value: has no number")
                for n in nums:
                    if n not in pool:
                        errs.append(f"scenes[{i}].value: number {n} is not in the abstract")
    return errs


def validate_file(path, abstract=None):
    try:
        with open(path, encoding="utf-8") as f:
            reel = json.load(f)
    except (OSError, ValueError) as e:
        return [f"cannot read JSON: {e}"]
    errs = validate_reel(reel, abstract)
    stem = str(path).rsplit("/", 1)[-1]
    if stem.endswith(".json") and isinstance(reel, dict) and reel.get("paper_id") != stem[:-5]:
        errs.append(f"paper_id {reel.get('paper_id')!r} does not match file name {stem!r}")
    return errs
