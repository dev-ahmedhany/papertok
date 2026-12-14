"""Interest catalog: one JSON file per interest in catalog/interests/ (https://paperreels.zadcode.com/<slug>).

  load()                          -> {slug: definition} (every file, disabled ones included; raises InterestError)
  get("Dentists")                 -> "dentistry"  (slug or alias, case-insensitive; None if unknown or disabled)
  match(title, abstract, categories) -> {"dentistry", ...}  slugs of the enabled interests the paper belongs to

Keywords match on word boundaries, so "dental" does not hit "accidental" and "tooth" does not hit "toothless".
A slug is permanent (it is printed on links people shared): retire an interest with "disabled": true.
Standard library only; ingest, API and accounts all import this module.
"""
import json
import logging
import re
from pathlib import Path

log = logging.getLogger("interests")

ROOT = Path(__file__).resolve().parents[1]
INTERESTS_DIR = ROOT / "catalog" / "interests"
SLUG_RE = re.compile(r"^[a-z][a-z0-9-]{1,30}$")
RESERVED = frozenset(
    "gallery privacy terms support delete-account v1 og well-known assets icons canvaskit favicon manifest index "
    "app api login signin me admin".split())
MAX_HEADLINE, MAX_DESCRIPTION = 60, 160


class InterestError(Exception):
    """An interest file is invalid or clashes with another one."""


def _strings(value, where, errs, allow_empty=True):
    if not isinstance(value, list) or not all(isinstance(v, str) and v.strip() for v in value) \
            or (not allow_empty and not value):
        errs.append(f"{where}: must be a list of non-empty strings")
        return []
    return value


def check_definition(d, name="interest") -> list:
    """Errors for one definition (without the cross-file uniqueness check)."""
    errs = []
    if not isinstance(d, dict):
        return [f"{name}: must be an object"]
    slug = d.get("slug")
    if not isinstance(slug, str) or not SLUG_RE.match(slug):
        errs.append(f"{name}: slug {slug!r} must match {SLUG_RE.pattern}")
    names = [slug] if isinstance(slug, str) else []
    for a in _strings(d.get("aliases", []), f"{name}.aliases", errs):
        names.append(a)
        if not SLUG_RE.match(a):
            errs.append(f"{name}: alias {a!r} must match {SLUG_RE.pattern}")
    for n in names:
        if n in RESERVED:
            errs.append(f"{name}: {n!r} is a reserved word and can never be a slug or alias")
    for key in ("title", "audience", "headline", "description"):
        if not isinstance(d.get(key), str) or not d[key].strip():
            errs.append(f"{name}.{key}: required text")
    if isinstance(d.get("headline"), str) and len(d["headline"]) > MAX_HEADLINE:
        errs.append(f"{name}.headline: {len(d['headline'])} chars, max {MAX_HEADLINE}")
    if isinstance(d.get("description"), str) and len(d["description"]) > MAX_DESCRIPTION:
        errs.append(f"{name}.description: {len(d['description'])} chars, max {MAX_DESCRIPTION}")
    match = d.get("match")
    if not isinstance(match, dict):
        errs.append(f"{name}.match: must be an object with categories and keywords")
    else:
        cats = _strings(match.get("categories", []), f"{name}.match.categories", errs)
        kws = _strings(match.get("keywords", []), f"{name}.match.keywords", errs)
        if not cats and not kws:
            errs.append(f"{name}.match: needs at least one category or keyword")
    if "sources" in d and not isinstance(d["sources"], dict):
        errs.append(f"{name}.sources: must be an object")
    elif "openalex_field" in d.get("sources", {}):
        f = d["sources"]["openalex_field"]     # OpenAlex field id, e.g. 35 = Dentistry
        if isinstance(f, bool) or not isinstance(f, int) or f <= 0:
            errs.append(f"{name}.sources.openalex_field: must be a positive int (an OpenAlex field id)")
    mr = d.get("min_reels", 10)
    if isinstance(mr, bool) or not isinstance(mr, int) or mr < 0:
        errs.append(f"{name}.min_reels: must be an int >= 0")
    if not isinstance(d.get("health", False), bool):
        errs.append(f"{name}.health: must be true or false")
    if not isinstance(d.get("disabled", False), bool):
        errs.append(f"{name}.disabled: must be true or false")
    tr = d.get("i18n", {})
    if not isinstance(tr, dict):
        errs.append(f"{name}.i18n: must be an object of language -> texts")
    else:
        from backend import i18n
        for code, texts in tr.items():
            if code not in i18n.TRANSLATED or not isinstance(texts, dict):
                errs.append(f"{name}.i18n.{code}: unknown language or not an object")
                continue
            for k, v in texts.items():
                if k not in ("title", "audience", "headline", "description") or not isinstance(v, str) or not v.strip():
                    errs.append(f"{name}.i18n.{code}.{k}: only non-empty title/audience/headline/description")
            if isinstance(texts.get("headline"), str) and len(texts["headline"]) > i18n.max_len(MAX_HEADLINE, code):
                errs.append(f"{name}.i18n.{code}.headline: too long")
            if isinstance(texts.get("description"), str) and len(texts["description"]) > i18n.max_len(MAX_DESCRIPTION, code):
                errs.append(f"{name}.i18n.{code}.description: too long")
    return errs


def load(interests_dir=None) -> dict:
    """Read and validate every interest file. Raises InterestError with all problems listed."""
    interests_dir = Path(interests_dir or INTERESTS_DIR)
    found, errs, owner = {}, [], {}
    for path in sorted(interests_dir.glob("*.json")):
        try:
            d = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, ValueError) as e:
            errs.append(f"{path.name}: {type(e).__name__}: {e}")
            continue
        problems = check_definition(d, path.name)
        if not problems and path.stem != d["slug"]:
            problems.append(f"{path.name}: file name must be the slug ({d['slug']}.json)")
        errs += problems
        if problems:
            continue
        for n in [d["slug"], *d.get("aliases", [])]:
            if n in owner:
                errs.append(f"{path.name}: {n!r} is already used by {owner[n]}")
            owner[n] = path.name
        found[d["slug"]] = d
    if errs:
        raise InterestError("; ".join(errs))
    return found


_cache = {"sig": None, "all": {}, "names": {}, "rules": []}


def _compile(d) -> tuple:
    m = d["match"]
    words = [re.compile(r"\b" + r"\s+".join(re.escape(w) for w in kw.split()) + r"\b", re.I) for kw in m.get("keywords", [])]
    return d["slug"], {c.strip().lower() for c in m.get("categories", [])}, words


def _current():
    """The catalog, re-read when a file changes. A broken edit keeps serving the last good one."""
    try:
        sig = tuple((p.name, p.stat().st_mtime_ns) for p in sorted(INTERESTS_DIR.glob("*.json")))
    except OSError:
        sig = ()
    if sig != _cache["sig"]:
        try:
            everything = load()
            enabled = {s: d for s, d in everything.items() if not d.get("disabled")}
            names = {n.lower(): s for s, d in enabled.items() for n in [s, *d.get("aliases", [])]}
            _cache.update(sig=sig, all=everything, names=names, rules=[_compile(d) for d in enabled.values()])
        except InterestError as e:
            log.error("interests not reloaded: %s", e)
            _cache["sig"] = sig
    return _cache


def get(slug_or_alias):
    """Canonical slug for a slug or alias (case-insensitive), None when unknown or disabled."""
    if not isinstance(slug_or_alias, str):
        return None
    return _current()["names"].get(slug_or_alias.strip().lower())


def definition(slug_or_alias):
    """The full definition of an enabled interest, or None."""
    slug = get(slug_or_alias)
    return _current()["all"].get(slug) if slug else None


def enabled() -> list:
    """Definitions of all enabled interests, sorted by slug."""
    return [d for s, d in sorted(_current()["all"].items()) if not d.get("disabled")]


def _as_list(categories) -> list:
    if not categories:
        return []
    if isinstance(categories, str):
        try:
            parsed = json.loads(categories)
            categories = parsed if isinstance(parsed, list) else [categories]
        except ValueError:
            categories = [categories]
    return [str(c).strip().lower() for c in categories]


def match(title, abstract, categories=None) -> set:
    """Slugs of the enabled interests this paper belongs to: a listed category, or a keyword (whole words) in
    the title or abstract. `categories` may be a list or a JSON list string."""
    text = f"{title or ''}\n{abstract or ''}"
    cats = set(_as_list(categories))
    return {slug for slug, wanted, words in _current()["rules"]
            if cats & wanted or any(w.search(text) for w in words)}
