"""The scene catalog: one JSON file per family in catalog/scenes/, the single source of truth for scene types.

- load_catalog()/get_catalog(): {type: definition} (each definition also gets its "family").
- render_fallback(scene): the level-0 scene an old client gets instead of a newer/disabled type.
- downgrade_scenes(scenes, sv): what the API serves to a client that understands scene level `sv`.
Standard library only. The contract is ~/coord/wave5-catalog-spec.md.
"""
import json
import logging
import re
from pathlib import Path

log = logging.getLogger("catalog")

ROOT = Path(__file__).resolve().parents[2]
SCENES_DIR = ROOT / "catalog" / "scenes"
SAMPLES_DIR = ROOT / "catalog" / "samples"
KINDS = {"text", "number", "int", "bool", "enum", "icon", "emoji", "url", "role", "list", "object", "paper_id"}
TYPE_RE = re.compile(r"^[a-z][a-z0-9_]*$")
TOKEN_RE = re.compile(r"\{([^{}|]+)(?:\|([^{}]*))?\}")


class CatalogError(Exception):
    """A catalog file is unreadable or contradicts another one."""


def load_catalog(scenes_dir=None) -> dict:
    """Read every family file. Raises CatalogError (bad JSON, duplicate type, missing keys)."""
    scenes_dir = Path(scenes_dir or SCENES_DIR)
    catalog = {}
    for path in sorted(scenes_dir.glob("*.json")):
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
            family, scenes = data["family"], data["scenes"]
        except (OSError, ValueError, KeyError, TypeError) as e:
            raise CatalogError(f"{path.name}: {type(e).__name__}: {e}") from e
        for d in scenes:
            if not isinstance(d, dict) or not isinstance(d.get("type"), str) or not isinstance(d.get("fields"), dict) \
                    or not isinstance(d.get("level"), int) or isinstance(d.get("level"), bool):
                raise CatalogError(f"{path.name}: every scene needs type, level and fields: {str(d)[:80]}")
            if d["type"] in catalog:
                raise CatalogError(f"{path.name}: type {d['type']!r} is already defined in family "
                                   f"{catalog[d['type']]['family']!r}")
            catalog[d["type"]] = {**d, "family": family}
    return catalog


_cache = {"sig": None, "catalog": {}}


def get_catalog() -> dict:
    """The catalog, re-read when a family file changes. A broken edit keeps serving the last good one."""
    try:
        sig = tuple((p.name, p.stat().st_mtime_ns) for p in sorted(SCENES_DIR.glob("*.json")))
    except OSError:
        sig = ()
    if sig != _cache["sig"]:
        try:
            _cache.update(sig=sig, catalog=load_catalog())
        except CatalogError as e:
            log.error("catalog not reloaded: %s", e)
            if not _cache["catalog"]:
                raise
            _cache["sig"] = sig  # do not log again until the files change
    return _cache["catalog"]


def max_level(catalog=None) -> int:
    catalog = get_catalog() if catalog is None else catalog
    return max((d["level"] for d in catalog.values()), default=0)


# ---- fallback templates ---------------------------------------------------------------------------
def _lookup(scene, path: str):
    """'title' / 'bars.0.label' / 'items.1' -> a string, or None when it is missing or empty."""
    cur = scene
    for part in path.strip().split("."):
        if isinstance(cur, dict):
            cur = cur.get(part)
        elif isinstance(cur, list) and part.isdigit() and int(part) < len(cur):
            cur = cur[int(part)]
        else:
            return None
    if isinstance(cur, bool) or cur is None or isinstance(cur, (dict, list)):
        return None
    cur = str(cur).strip()
    return cur or None


def render_template(template: str, scene: dict) -> str:
    """{field} / {field|default} / {list.0.label}; missing or empty -> the default, else ''."""
    return TOKEN_RE.sub(lambda m: _lookup(scene, m.group(1)) or m.group(2) or "", template).strip()


def truncate(text: str, limit) -> str:
    """Cut at a word boundary and end with '…' (the result is never longer than `limit`)."""
    if limit is None or len(text) <= limit:
        return text
    cut = text[:limit - 1]
    if " " in cut[limit // 2:]:
        cut = cut.rsplit(" ", 1)[0]
    return cut.rstrip(" ,;:.-") + "…"


def _render(value, scene, spec):
    """Render one fallback value against the target field spec (None when the field is unknown)."""
    if isinstance(value, str):
        text = render_template(value, scene)
        return truncate(text, spec.get("max")) if spec and spec.get("kind") == "text" else text
    if isinstance(value, list):
        item = (spec or {}).get("item")
        out = [_render(v, scene, item if isinstance(item, dict) and "kind" in item else None) for v in value]
        return [v for v in out if v != ""]      # a template for an item the scene does not have just disappears
    return value


def render_fallback(scene: dict, catalog=None):
    """The level-0 scene for `scene`, or None when its type has no fallback (or is unknown)."""
    catalog = get_catalog() if catalog is None else catalog
    d = catalog.get(scene.get("type"))
    fb = d.get("fallback") if d else None
    if not fb or fb.get("type") not in catalog:
        return None
    target = catalog[fb["type"]]["fields"]
    out = {"type": fb["type"]}
    for key, value in fb.items():
        if key != "type":
            out[key] = _render(value, scene, target.get(key))
    out["ms"] = scene["ms"] if isinstance(scene.get("ms"), int) else 4000
    return out


MAX_HOPS = 5


def usable(d, sv: int) -> bool:
    """A client with scene level `sv` can draw a type of definition `d`."""
    return bool(d) and d["level"] <= sv and not d.get("disabled")


def downgrade_scene(scene: dict, sv: int, catalog=None):
    """The scene a client with scene level `sv` can show: itself, or its fallback, or the fallback's fallback...
    (at most MAX_HOPS hops; a fallback may be ANY type of a lower level, the chain ends at level 0).
    None when the type is unknown, a link has no fallback, or the chain is too long. audio/audio_ms stay."""
    catalog = get_catalog() if catalog is None else catalog
    cur = scene
    for _ in range(MAX_HOPS + 1):
        d = catalog.get(cur.get("type")) if isinstance(cur, dict) else None
        if d is None:
            return None
        if usable(d, sv):
            if cur is scene:
                return scene
            return {**cur, **{k: scene[k] for k in ("audio", "audio_ms") if k in scene}}
        cur = render_fallback(cur, catalog)
        if cur is None:
            return None
    return None


def downgrade_scenes(scenes: list, sv: int, catalog=None) -> list:
    """Scenes a client with scene level `sv` can show. A type that is newer than sv, disabled or unknown is
    replaced by its fallback chain (unknown or without fallback: dropped). audio/audio_ms stay on the replacement."""
    catalog = get_catalog() if catalog is None else catalog
    out = []
    for s in scenes:
        r = downgrade_scene(s, sv, catalog) if isinstance(s, dict) else None
        if r is not None:
            out.append(r)
    return out


# ---- "update required": a reel the client is too old to show ----------------------------------------------
UPDATE_TEXT = {"title": "This reel needs the latest PaperReels",
               "text": "Update the app to watch this reel. Saving and sharing still work.",
               "caption": "This reel needs the latest PaperReels. Update the app to watch it."}


def needs_update(reel: dict, sv: int, catalog=None) -> bool:
    """True when a client with scene level `sv` is too old for this reel: sv < reel['min_sv'], or a scene whose type
    has old_client == "update" and a level above sv."""
    catalog = get_catalog() if catalog is None else catalog
    ms = reel.get("min_sv")
    if isinstance(ms, int) and not isinstance(ms, bool) and sv < ms:
        return True
    for s in reel.get("scenes", []):
        d = catalog.get(s.get("type")) if isinstance(s, dict) else None
        if d and d.get("old_client") == "update" and d["level"] > sv:
            return True
    return False


def update_reel(reel: dict, catalog=None) -> dict:
    """The reel as an old client sees it: hook, one update_required scene, outro (audio of those two stays).
    paper_id, title, links and everything else stay, so Save and Share still work."""
    scenes = reel.get("scenes", [])
    hook = next((s for s in scenes if s.get("type") == "hook"), None)
    outro = next((s for s in reversed(scenes) if s.get("type") == "outro"), None)
    new = [s for s in (hook, {"type": "update_required", **UPDATE_TEXT, "ms": 5000}, outro) if s]
    return {**reel, "scenes": new}
