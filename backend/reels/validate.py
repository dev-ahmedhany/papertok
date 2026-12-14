"""Validate a reel JSON against SPEC section 4 (schema 1). Standard library only."""
import contextvars
import json
import math
import re
from pathlib import Path

from backend import i18n

from . import catalog

# The language of the reel being validated: text limits scale per language (backend/i18n.py LENGTH_FACTOR).
# A ContextVar, not a global, because the API validates reels from several threads at once.
_LANG = contextvars.ContextVar("reel_lang", default=i18n.SOURCE)

TRACKS = {"ai", "security", "cloud", "apps", "robotics", "science"}
ACCENTS = {"violet", "teal", "amber", "rose", "sky", "lime"}
ICONS = set(
    "psychology memory bolt speed security lock cloud hub science insights smart_toy "
    "visibility translate code bug_report rocket_launch savings eco health_and_safety "
    "school groups auto_graph functions image mic videocam public lightbulb warning "
    "check_circle system_update".split()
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
# optional in a stored reel: the lowest scene level (sv) that may see it; below it clients get the update treatment
OPTIONAL_TOP = {"min_sv"}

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
    lang = _LANG.get()
    max_len = i18n.max_len(max_len, lang)
    if max_len is not None and len(value) > max_len:
        errs.append(f"{where}: {len(value)} chars, max {max_len}")
    if MARKUP_RE.search(value):
        errs.append(f"{where}: contains LaTeX/markdown")
    if lang == i18n.SOURCE and "this paper" in value.lower():
        errs.append(f"{where}: must not say 'this paper'")


URL_RE = re.compile(r"^https://[^\s/$.?#][^\s]*$")
ROLES = ("accent", "positive", "negative", "neutral", "muted")   # colour ROLES, never raw colours


def check_value(errs, where, spec, value):
    """One value against its catalog field spec ({"kind": ..., ...}). Kinds: see catalog/FIELD-KINDS.md."""
    kind = spec.get("kind")
    if kind == "text":
        _check_text(errs, where, value, spec.get("max"))
    elif kind in ("number", "int"):
        if isinstance(value, bool) or not isinstance(value, (int, float)) or not math.isfinite(value):
            errs.append(f"{where}: must be a number" if kind == "number" else f"{where}: must be an int")
        elif kind == "int" and not isinstance(value, int):
            errs.append(f"{where}: must be an int")
        else:
            if spec.get("min") is not None and value < spec["min"]:
                errs.append(f"{where}: {value} is below the minimum {spec['min']}")
            if spec.get("max") is not None and value > spec["max"]:
                errs.append(f"{where}: {value} is above the maximum {spec['max']}")
    elif kind == "bool":
        if not isinstance(value, bool):
            errs.append(f"{where}: must be true or false")
    elif kind == "enum":
        if value not in spec.get("values", []):
            errs.append(f"{where}: {value!r} not in {spec.get('values')}")
    elif kind == "role":
        if value not in ROLES:
            errs.append(f"{where}: {value!r} is not a colour role ({'|'.join(ROLES)})")
    elif kind == "icon":
        if value not in ICONS:
            errs.append(f"{where}: {value!r} not in the allowed icon list")
    elif kind == "emoji":
        if not _is_one_emoji(value):
            errs.append(f"{where}: {value!r} must be exactly one emoji")
    elif kind == "url":
        if not isinstance(value, str) or len(value) > spec.get("max", 300) or not URL_RE.match(value):
            errs.append(f"{where}: must be an https URL (max {spec.get('max', 300)} chars)")
    elif kind == "paper_id":
        if not isinstance(value, str) or not (ID_RE.match(value) or OTHER_ID_RE.match(value)):
            errs.append(f"{where}: {value!r} is not a paper id like 2612.12474")
    elif kind == "object":
        check_fields(errs, where, spec.get("fields", {}), value)
    elif kind == "list":
        lo, hi, item = spec.get("min", 0), spec.get("max"), spec.get("item", {})
        if not isinstance(value, list) or len(value) < lo or (hi is not None and len(value) > hi):
            what = "strings" if item.get("kind") == "text" else "items"
            errs.append(f"{where}: must be a list of {lo}-{hi} {what}")
            return
        for j, it in enumerate(value):
            if "kind" in item:
                check_value(errs, f"{where}[{j}]", item, it)
            else:                       # shorthand: item = a map of fields
                check_fields(errs, f"{where}[{j}]", item, it)
    else:
        errs.append(f"{where}: catalog has unknown field kind {kind!r}")


def _num_str(v) -> str:
    return str(int(v)) if float(v).is_integer() else repr(abs(float(v)))


def check_numbers(errs, where, spec, value, pool):
    """Every number a scene shows must be in the abstract. `pool` = set of floats from the abstract.
    number/int fields are checked unless the spec says "free": true (axis scales and other decoration);
    text fields only when the spec says "numeric": true (the text must then contain a number) or
    "check_numbers": true (any numbers in it must be in the abstract; captions and table cells use this)."""
    kind = spec.get("kind")
    if kind in ("number", "int") and not spec.get("free"):
        if isinstance(value, (int, float)) and not isinstance(value, bool) and abs(float(value)) not in pool:
            errs.append(f"{where}: number {_num_str(value)} is not in the abstract")
    elif kind == "text" and (spec.get("numeric") or spec.get("check_numbers")) and isinstance(value, str):
        nums = numbers_in(value)
        if not nums and spec.get("numeric"):
            errs.append(f"{where}: has no number")
        errs += [f"{where}: number {n} is not in the abstract" for n in nums if float(n) not in pool]
    elif kind == "object" and isinstance(value, dict):
        check_number_fields(errs, where, spec.get("fields", {}), value, pool)
    elif kind == "list" and isinstance(value, list):
        item = spec.get("item", {})
        for j, it in enumerate(value):
            if "kind" in item:
                check_numbers(errs, f"{where}[{j}]", item, it, pool)
            elif isinstance(it, dict):
                check_number_fields(errs, f"{where}[{j}]", item, it, pool)


def check_number_fields(errs, where, fields, obj, pool):
    for k, spec in fields.items():
        if k in obj:
            check_numbers(errs, f"{where}.{k}", spec, obj[k], pool)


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


def check_spec(errs, where, spec):
    """A field spec in a catalog file must itself be well formed (recursively for lists and objects)."""
    kind = spec.get("kind") if isinstance(spec, dict) else None
    if kind not in catalog.KINDS:
        errs.append(f"{where}: unknown kind {kind!r}")
    elif kind == "text" and not isinstance(spec.get("max"), int):
        errs.append(f"{where}: text needs max")
    elif kind == "enum" and not spec.get("values"):
        errs.append(f"{where}: enum needs values")
    elif kind in ("number", "int") and any(k in spec and not isinstance(spec[k], (int, float)) for k in ("min", "max")):
        errs.append(f"{where}: min/max must be numbers")
    elif kind == "object":
        if not isinstance(spec.get("fields"), dict) or not spec["fields"]:
            errs.append(f"{where}: object needs fields")
        else:
            for k, sub in spec["fields"].items():
                check_spec(errs, f"{where}.{k}", sub)
    elif kind == "list":
        item = spec.get("item")
        if not isinstance(item, dict):
            errs.append(f"{where}: list needs item")
        elif "kind" in item:
            check_spec(errs, f"{where}[]", item)
        else:
            for k, sub in item.items():
                check_spec(errs, f"{where}[].{k}", sub)
        if isinstance(spec.get("min", 0), int) and isinstance(spec.get("max"), int) and spec.get("min", 0) > spec["max"]:
            errs.append(f"{where}: min is above max")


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
            check_spec(errs, f"{w}.{k}", spec)
        if d["level"] >= 2:
            cap = d["fields"].get("caption", {})
            if cap.get("kind") != "text" or cap.get("optional") or not (isinstance(cap.get("max"), int) and cap["max"] <= 120):
                errs.append(f"{w}: level >= 2 needs a required text field 'caption' with max <= 120")
        if d.get("old_client", "fallback") not in ("fallback", "update"):
            errs.append(f"{w}: old_client must be 'fallback' or 'update'")
        fb = d.get("fallback")
        if d["level"] >= 1 and not fb:
            errs.append(f"{w}: level >= 1 needs a fallback")
        if fb and (fb.get("type") not in cat or cat[fb.get("type")]["level"] >= d["level"]):
            errs.append(f"{w}: fallback type must exist and have a strictly lower level than {d['level']}, "
                        f"got {fb.get('type')!r}")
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
                errs += _check_chain(t, sample, cat)
        if d.get("voice") and not catalog.render_template(d["voice"], sample):
            errs.append(f"{w}: voice template renders empty for the sample")
    return errs


def _check_chain(t, sample, cat):
    """Follow the fallbacks of a type's sample: every hop renders a valid scene of a strictly lower level, there is no
    cycle, and the chain ends at level 0 within MAX_HOPS (so apps that send no sv keep working forever)."""
    errs, cur, seen = [], sample, [t]
    for _ in range(catalog.MAX_HOPS):
        cur = catalog.render_fallback(cur, cat)
        if cur is None:
            break
        nxt = cur["type"]
        if nxt in seen:
            return errs + [f"chain of {t}: cycle {' -> '.join(seen + [nxt])}"]
        seen.append(nxt)
        errs += [f"chain of {t} at {nxt}: {e}" for e in validate_scene(cur, 0, cat)]
        if cat[nxt]["level"] == 0:
            return errs
    if cur is not None:
        return errs + [f"chain of {t}: longer than {catalog.MAX_HOPS} hops ({' -> '.join(seen)})"]
    return errs + [f"chain of {t}: does not end at level 0 ({' -> '.join(seen)})"]


def numbers_in(text):
    """Digit groups of a string, e.g. '98.5%' -> ['98.5']; '1,000' -> ['1000']."""
    return re.findall(r"\d+(?:\.\d+)?", text.replace(",", ""))


def validate_reel(reel, abstract=None):
    """Return a list of error strings (empty = valid).

    If `abstract` is given, also check that every number a scene shows (number/int fields, and text fields marked
    "numeric") literally appears in it. A translated reel (`lang` other than "en") gets its language's text
    limits; its numbers keep the English format, so the same abstract check applies.
    """
    if not isinstance(reel, dict):
        return ["reel: must be a JSON object"]
    lang = reel.get("lang")
    token = _LANG.set(lang if lang in i18n.LANGUAGES else i18n.SOURCE)
    try:
        return _validate_reel(reel, abstract)
    finally:
        _LANG.reset(token)


def _validate_reel(reel, abstract=None):
    errs = []
    for k in sorted(set(reel) - TOP_FIELDS - API_FIELDS - OPTIONAL_TOP):
        errs.append(f"unexpected top-level field {k!r}")
    for k in sorted(TOP_FIELDS - set(reel)):
        errs.append(f"missing top-level field {k!r}")

    ms = reel.get("min_sv")
    if "min_sv" in reel and (not isinstance(ms, int) or isinstance(ms, bool) or not 1 <= ms <= 99):
        errs.append("min_sv: must be an integer 1..99")
    if reel.get("schema") != 1 or isinstance(reel.get("schema"), bool):
        errs.append("schema: must be 1")
    pid = reel.get("paper_id")
    if not isinstance(pid, str) or not (ID_RE.match(pid) or OTHER_ID_RE.match(pid)):
        errs.append(f"paper_id: {pid!r} is not an arXiv id like 2612.12474 (or medrxiv-..., openalex-W...)")
    if reel.get("lang") not in i18n.LANGUAGES:
        errs.append(f"lang: must be one of {list(i18n.LANGUAGES)}")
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
        # a journal article (OpenAlex) is peer reviewed: its venue card must never call it a preprint
        if isinstance(s, dict) and s.get("type") == "venue" and isinstance(pid, str) and pid.startswith("openalex-") \
                and s.get("kind") == "preprint":
            errs.append(f"scenes[{i}] (venue).kind: an OpenAlex journal article is not a preprint")
        if isinstance(s, dict) and s.get("type") in ("hook", "outro") and 0 < i < len(scenes) - 1:
            errs.append(f"scenes[{i}]: '{s['type']}' only allowed at its own end of the reel")
    total = sum(s["ms"] for s in scenes if isinstance(s, dict) and isinstance(s.get("ms"), int))
    if not 22000 <= total <= 38000:
        errs.append(f"scenes: total {total} ms not in 22000..38000")

    if abstract is not None:
        pool = {float(n) for n in numbers_in(abstract)}
        cat = catalog.get_catalog()
        for i, sc in enumerate(scenes):
            if isinstance(sc, dict) and sc.get("type") in cat and not validate_scene(sc, i, cat):
                check_number_fields(errs, f"scenes[{i}]", cat[sc["type"]]["fields"], sc, pool)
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
