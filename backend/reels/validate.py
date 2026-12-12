"""Validate a reel JSON against SPEC section 4 (schema 1). Standard library only."""
import json
import math
import re
from pathlib import Path

from . import catalog

TRACKS = {"ai", "security", "cloud", "apps", "robotics", "science"}
ACCENTS = {"violet", "teal", "amber", "rose", "sky", "lime"}
ICONS = set(
    "psychology memory bolt speed security lock cloud hub science insights smart_toy "
    "visibility translate code bug_report rocket_launch savings eco health_and_safety "
    "school groups auto_graph functions image mic videocam public lightbulb warning "
    "check_circle".split()
)



def __getattr__(name):
    """SCENE_FIELDS = {type: {field: max length or None}} is derived from the catalog (catalog/scenes/*.json)."""
    if name == "SCENE_FIELDS":
        return {t: {k: f.get("max") for k, f in d["fields"].items()} for t, d in catalog.get_catalog().items()}
    raise AttributeError(name)


TOP_FIELDS = {
    "schema", "paper_id", "lang", "title", "authors", "more_authors", "track",
    "category", "published", "accent", "emoji", "scenes", "links",
}
# the API adds these on top of the stored reel; tolerate them (fixtures have them)
API_FIELDS = {"feed_rank", "upvotes"}

ID_RE = re.compile(r"^\d{4}\.\d{4,5}$")
# papers from other sources (interest links): medrxiv-<doi suffix>, openalex-W<number>
OTHER_ID_RE = re.compile(r"^(?:medrxiv|openalex)-[A-Za-z0-9][A-Za-z0-9._]{2,60}$")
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


def check_value(errs, where, spec, value):
    """One value against its catalog field spec ({"kind": ..., ...})."""
    kind = spec.get("kind")
    if kind == "text":
        _check_text(errs, where, value, spec.get("max"))
    elif kind == "number":
        if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value):
            errs.append(f"{where}: must be a number")
    elif kind == "int":
        if isinstance(value, bool) or not isinstance(value, int):
            errs.append(f"{where}: must be an int")
    elif kind == "bool":
        if not isinstance(value, bool):
            errs.append(f"{where}: must be true or false")
    elif kind == "enum":
        if value not in spec.get("values", []):
            errs.append(f"{where}: {value!r} not in {spec.get('values')}")
    elif kind == "icon":
        if value not in ICONS:
            errs.append(f"{where}: {value!r} not in the allowed icon list")
    elif kind == "emoji":
        if not _is_one_emoji(value):
            errs.append(f"{where}: {value!r} must be exactly one emoji")
    elif kind == "paper_id":
        if not isinstance(value, str) or not (ID_RE.match(value) or OTHER_ID_RE.match(value)):
            errs.append(f"{where}: {value!r} is not an arXiv id like 2612.12474")
    elif kind == "list":
        lo, hi, item = spec.get("min", 0), spec.get("max"), spec.get("item", {})
        if not isinstance(value, list) or len(value) < lo or (hi is not None and len(value) > hi):
            what = "strings" if item.get("kind") == "text" else "items"
            errs.append(f"{where}: must be a list of {lo}-{hi} {what}")
            return
        for j, it in enumerate(value):
            if "kind" in item:
                check_value(errs, f"{where}[{j}]", item, it)
            else:
                check_fields(errs, f"{where}[{j}]", item, it)
    else:
        errs.append(f"{where}: catalog has unknown field kind {kind!r}")


def check_fields(errs, where, fields, obj, extra=()):
    """An object against a {name: spec} map: no unknown keys, no missing required ones, every value valid."""
    if not isinstance(obj, dict):
        errs.append(f"{where}: must be an object")
        return
    for k in sorted(set(obj) - set(fields) - set(extra)):
        errs.append(f"{where}: unexpected field {k!r}")
    for k, spec in fields.items():
        if k not in obj:
            if not spec.get("optional"):
                errs.append(f"{where}: missing field {k!r}")
        else:
            check_value(errs, f"{where}.{k}", spec, obj[k])


def validate_scene(s, i, cat=None):
    cat = catalog.get_catalog() if cat is None else cat
    w = f"scenes[{i}]"
    if not isinstance(s, dict):
        return [f"{w}: must be an object"]
    t = s.get("type")
    if t not in cat:
        return [f"{w}: unknown type {t!r} (allowed: {', '.join(cat)})"]
    w = f"scenes[{i}] ({t})"
    errs = []
    check_fields(errs, w, cat[t]["fields"], s, extra=("type", "ms"))
    ms = s.get("ms")
    if isinstance(ms, bool) or not isinstance(ms, int):
        errs.append(f"{w}.ms: must be an int")
    elif not 2500 <= ms <= 7000:
        errs.append(f"{w}.ms: {ms} not in 2500..7000")
    return errs


def check_catalog(cat=None, samples_dir=None):
    """Self-test of the catalog files (run by the tests): definitions, captions, samples and fallback templates."""
    cat = catalog.get_catalog() if cat is None else cat
    samples_dir = samples_dir or catalog.SAMPLES_DIR
    errs = []
    for t, d in cat.items():
        w = f"catalog {t}"
        if not catalog.TYPE_RE.match(t):
            errs.append(f"{w}: type must be snake_case")
        if d["level"] < 0:
            errs.append(f"{w}: level must be >= 0")
        for key in ("summary", "use_when"):
            if not _is_str(d.get(key)):
                errs.append(f"{w}: {key} is required")
        for k, spec in d["fields"].items():
            if spec.get("kind") not in catalog.KINDS:
                errs.append(f"{w}.{k}: unknown kind {spec.get('kind')!r}")
            elif spec["kind"] == "text" and not isinstance(spec.get("max"), int):
                errs.append(f"{w}.{k}: text needs max")
            elif spec["kind"] == "list" and not isinstance(spec.get("item"), dict):
                errs.append(f"{w}.{k}: list needs item")
            elif spec["kind"] == "enum" and not spec.get("values"):
                errs.append(f"{w}.{k}: enum needs values")
        if d["level"] >= 2:
            cap = d["fields"].get("caption", {})
            if cap.get("kind") != "text" or cap.get("optional") or not (isinstance(cap.get("max"), int) and cap["max"] <= 120):
                errs.append(f"{w}: level >= 2 needs a required text field 'caption' with max <= 120")
        fb = d.get("fallback")
        if d["level"] >= 1 and not fb:
            errs.append(f"{w}: level >= 1 needs a fallback")
        if fb and (fb.get("type") not in cat or cat[fb.get("type")]["level"] != 0):
            errs.append(f"{w}: fallback type must be a level-0 type, got {fb.get('type')!r}")
        # the sample, and the fallback it renders
        try:
            sample = json.loads((Path(samples_dir) / f"{t}.json").read_text(encoding="utf-8"))
        except (OSError, ValueError):
            errs.append(f"{w}: missing or unreadable sample catalog/samples/{t}.json")
            continue
        errs += [f"sample {t}: {e}" for e in validate_scene(sample, 0, cat)]
        if fb:
            out = catalog.render_fallback(sample, cat)
            if out is None:
                errs.append(f"{w}: fallback does not render")
            else:
                errs += [f"fallback of {t}: {e}" for e in validate_scene(out, 0, cat)]
        if d.get("voice") and not catalog.render_template(d["voice"], sample):
            errs.append(f"{w}: voice template renders empty for the sample")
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
    if not isinstance(pid, str) or not (ID_RE.match(pid) or OTHER_ID_RE.match(pid)):
        errs.append(f"paper_id: {pid!r} is not an arXiv id like 2612.12474 (or medrxiv-..., openalex-W...)")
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
    if isinstance(pid, str) and not ID_RE.match(pid):
        # not an arXiv paper: the only link is the paper's own page (apps fall back to paper_url)
        url = links.get("paper") if isinstance(links, dict) else None
        if not (isinstance(links, dict) and set(links) == {"paper"} and isinstance(url, str)
                and url.startswith("https://") and " " not in url):
            errs.append('links: a non-arXiv paper needs exactly {"paper": "https://..."}')
        elif pid.startswith("medrxiv-") and not url.startswith("https://www.medrxiv.org/"):
            errs.append('links: a medRxiv paper must link to https://www.medrxiv.org/...')
    elif isinstance(pid, str):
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
