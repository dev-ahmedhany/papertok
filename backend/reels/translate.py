"""Translate reels into the nine other languages, safely.

Translators (people, agents, or the Claude batch API) never touch reel JSON: they get a *packet* of the text
fields only, and the tool puts the translations back into a copy of the English reel. So the structure, the
numbers in number fields, the scene types and their order, the timings and every non-text value cannot change.
Before a translation is written it must pass:
  - the reel validator in its language (backend/reels/validate.py: per-language text limits),
  - the same numbers in every text field as the English source (backend/i18n.numbers),
  - no field left empty or still identical to a long English sentence (an untranslated field).

  python -m backend.reels.translate packet <lang> <id ...|--hot N|--interest SLUG:N> --out packet.json
  python -m backend.reels.translate apply  <lang> packet.json       # writes reels/<lang>/<id>.json + log
  python -m backend.reels.translate check  <lang> [id ...]          # re-check stored translations
  python -m backend.reels.translate status                          # translated / valid per language

Data: PAPERTOK_DATA (default backend/data). Log: PAPERTOK_TRANSLATE_LOG (default ~/coord/wave9/translate).
Paper titles stay in their original language, and so do author names, emoji, icons, URLs and model names.
"""
import argparse
import copy
import json
import os
import sqlite3
import sys
import time
from pathlib import Path

from backend import i18n
from backend.reels import catalog
from backend.reels.validate import validate_reel

DATA = Path(os.environ.get("PAPERTOK_DATA", Path(__file__).resolve().parents[1] / "data"))
LOG_DIR = Path(os.environ.get("PAPERTOK_TRANSLATE_LOG", Path.home() / "coord" / "wave9" / "translate"))
# a field that is still this English text in a translation was not translated (short labels such as "AI",
# "LoRA" or "98.5%" legitimately stay the same)
UNTRANSLATED_MIN = 24


# ---- the text fields of a reel ------------------------------------------------------------------------------
def _text_paths(spec: dict, value, path: str, out: list):
    kind = spec.get("kind")
    if kind == "text":
        if isinstance(value, str) and value.strip():
            out.append((path, value))
    elif kind == "object" and isinstance(value, dict):
        for k, sub in spec.get("fields", {}).items():
            if k in value:
                _text_paths(sub, value[k], f"{path}.{k}", out)
    elif kind == "list" and isinstance(value, list):
        item = spec.get("item", {})
        for j, it in enumerate(value):
            if "kind" in item:
                _text_paths(item, it, f"{path}[{j}]", out)
            elif isinstance(it, dict):
                for k, sub in item.items():
                    if k in it:
                        _text_paths(sub, it[k], f"{path}[{j}].{k}", out)


def text_fields(reel: dict) -> dict:
    """{"scenes[3].items[1]": "English text", ...}: every translatable string of the reel, by path."""
    cat = catalog.get_catalog()
    out = []
    for i, scene in enumerate(reel.get("scenes", [])):
        d = cat.get(scene.get("type"))
        if not d:
            continue
        for k, spec in d["fields"].items():
            if k in scene:
                _text_paths(spec, scene[k], f"scenes[{i}].{k}", out)
    return dict(out)


def _set(obj, path: str, value):
    """Set obj at a path like scenes[3].items[1].label."""
    parts = []
    for chunk in path.split("."):
        name, _, rest = chunk.partition("[")
        if name:
            parts.append(name)
        while rest:
            idx, _, rest = rest.partition("]")
            parts.append(int(idx))
            rest = rest[1:] if rest.startswith("[") else rest
    cur = obj
    for p in parts[:-1]:
        cur = cur[p]
    cur[parts[-1]] = value


def merge(en: dict, lang: str, texts: dict) -> dict:
    """A copy of the English reel in `lang` with the translated texts put back by path."""
    out = copy.deepcopy(en)
    out["lang"] = lang
    for path, value in texts.items():
        _set(out, path, value)
    return out


def check(en: dict, tr: dict, lang: str, abstract: str = None) -> list:
    """Errors for a translation (empty = good to write)."""
    errs = []
    if tr.get("lang") != lang:
        errs.append(f"lang is {tr.get('lang')!r}, want {lang!r}")
    src, dst = text_fields(en), text_fields(tr)
    missing = sorted(set(src) - set(dst))
    if missing:
        errs.append(f"empty or missing fields: {missing[:5]}")
    for path, text in src.items():
        t = dst.get(path)
        if t is None:
            continue
        if sorted(i18n.numbers(text)) != sorted(i18n.numbers(t)):
            errs.append(f"{path}: numbers changed {i18n.numbers(text)} -> {i18n.numbers(t)}")
        if len(text) >= UNTRANSLATED_MIN and t.strip() == text.strip():
            errs.append(f"{path}: not translated")
    # everything that is not text must be identical
    if _strip_text(en) != _strip_text(tr):
        errs.append("structure or a non-text value changed")
    errs += validate_reel(tr, abstract)
    return errs


def _strip_text(reel: dict) -> dict:
    r = copy.deepcopy(reel)
    r.pop("lang", None)
    for path in text_fields(reel):
        _set(r, path, "")
    return r


# ---- files --------------------------------------------------------------------------------------------------
def en_reel(pid: str):
    try:
        return json.loads((DATA / "reels" / f"{pid}.json").read_text())
    except (OSError, ValueError):
        return None


def abstract_of(pid: str):
    try:
        con = sqlite3.connect(f"file:{DATA / 'papertok.db'}?mode=ro", uri=True)
        row = con.execute("SELECT abstract FROM papers WHERE id = ?", (pid,)).fetchone()
        con.close()
        return row[0] if row else None
    except sqlite3.Error:
        return None


def write_atomic(path: Path, data: dict):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".json.tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    os.replace(tmp, path)


def log(lang: str, line: str):
    try:
        LOG_DIR.mkdir(parents=True, exist_ok=True)
        with open(LOG_DIR / f"{lang}.log", "a", encoding="utf-8") as f:
            f.write(f"{time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} {line}\n")
    except OSError:
        pass


# ---- commands -----------------------------------------------------------------------------------------------
def ids_hot(n: int) -> list:
    con = sqlite3.connect(f"file:{DATA / 'papertok.db'}?mode=ro", uri=True)
    rows = con.execute("SELECT paper_id FROM feed_entries WHERE feed = 'hot' ORDER BY rank").fetchall()
    con.close()
    return [r[0] for r in rows if en_reel(r[0]) and not validate_reel(en_reel(r[0]))][:n]


def ids_interest(slug: str, n: int) -> list:
    con = sqlite3.connect(f"file:{DATA / 'papertok.db'}?mode=ro", uri=True)
    rows = con.execute("SELECT pi.paper_id FROM paper_interests pi JOIN papers p ON p.id = pi.paper_id "
                       "WHERE pi.slug = ? ORDER BY p.published DESC, p.id DESC", (slug,)).fetchall()
    con.close()
    return [r[0] for r in rows if en_reel(r[0]) and not validate_reel(en_reel(r[0]))][:n]


def cmd_packet(lang: str, ids: list, out: str, skip_done: bool = True):
    items = []
    for pid in ids:
        if skip_done and (DATA / "reels" / lang / f"{pid}.json").exists():
            continue
        en = en_reel(pid)
        if en is None:
            continue
        items.append({"id": pid, "title": en.get("title"), "fields": text_fields(en)})
    packet = {"lang": lang, "language": i18n.LANGUAGES[lang][0], "rules": RULES, "items": items}
    Path(out).write_text(json.dumps(packet, ensure_ascii=False, indent=1), encoding="utf-8")
    print(f"{len(items)} reels -> {out}")


def cmd_apply(lang: str, packet_path: str) -> int:
    packet = json.loads(Path(packet_path).read_text(encoding="utf-8"))
    if packet.get("lang") != lang:
        sys.exit(f"packet is for {packet.get('lang')!r}, not {lang!r}")
    ok = bad = 0
    for item in packet.get("items", []):
        pid, texts = item.get("id"), item.get("translated") or {}
        en = en_reel(pid)
        if en is None or not texts:
            bad += 1
            log(lang, f"{pid} skipped (no source or no translation)")
            continue
        tr = merge(en, lang, texts)
        errs = check(en, tr, lang, abstract_of(pid))
        if errs:
            bad += 1
            log(lang, f"{pid} REJECTED {errs[:3]}")
            print(f"REJECTED {pid}: {errs[:3]}")
            continue
        write_atomic(DATA / "reels" / lang / f"{pid}.json", tr)
        ok += 1
        log(lang, f"{pid} ok")
    print(f"{lang}: {ok} written, {bad} rejected")
    return 0 if bad == 0 else 1


def cmd_check(lang: str, ids: list) -> int:
    folder = DATA / "reels" / lang
    ids = ids or [p.stem for p in folder.glob("*.json")]
    bad = 0
    for pid in ids:
        try:
            tr = json.loads((folder / f"{pid}.json").read_text(encoding="utf-8"))
        except (OSError, ValueError) as e:
            print(f"{pid}: {e}")
            bad += 1
            continue
        errs = check(en_reel(pid) or {}, tr, lang, abstract_of(pid))
        if errs:
            bad += 1
            print(f"{pid}: {errs[:3]}")
    print(f"{lang}: {len(ids) - bad}/{len(ids)} valid")
    return 1 if bad else 0


def cmd_status():
    for code in i18n.TRANSLATED:
        folder = DATA / "reels" / code
        n = len(list(folder.glob("*.json"))) if folder.is_dir() else 0
        print(f"{code}: {n} translated")


RULES = """Translate each field's English text into the target language for a short narrated science reel.
- Write what a careful science journalist who is a native speaker would write: natural, plain, accurate.
- Keep EVERY number exactly as written, in English format (3.4%, 1,204, 2x, p<0.05). Never convert units.
- Keep qualifiers exactly ("up to", "about", "at least", "may").
- Keep names of models, methods, datasets and products in their original form (GPT-4, LoRA, ImageNet).
- Use the standard scientific term of the field in the target language; for dentistry, the term dentists use.
- Never add advice, claims or words that are not in the English. Never drop a fact.
- Stay within the length: about the same length as English (shorter for Japanese and Chinese).
- Captions are spoken aloud: they must read naturally as one sentence.
- Return the same JSON keys (the field paths) with the translated text as values, in "translated"."""


def main(argv=None) -> int:
    p = argparse.ArgumentParser(prog="translate")
    sub = p.add_subparsers(dest="cmd", required=True)
    a = sub.add_parser("packet")
    a.add_argument("lang", choices=i18n.TRANSLATED)
    a.add_argument("ids", nargs="*")
    a.add_argument("--hot", type=int, default=0)
    a.add_argument("--interest", default=None, help="slug:N")
    a.add_argument("--out", required=True)
    a.add_argument("--redo", action="store_true", help="include reels already translated")
    b = sub.add_parser("apply")
    b.add_argument("lang", choices=i18n.TRANSLATED)
    b.add_argument("packet")
    c = sub.add_parser("check")
    c.add_argument("lang", choices=i18n.TRANSLATED)
    c.add_argument("ids", nargs="*")
    sub.add_parser("status")
    args = p.parse_args(argv)
    if args.cmd == "packet":
        ids = list(args.ids)
        if args.hot:
            ids += ids_hot(args.hot)
        if args.interest:
            slug, _, n = args.interest.partition(":")
            ids += ids_interest(slug, int(n or 20))
        cmd_packet(args.lang, list(dict.fromkeys(ids)), args.out, skip_done=not args.redo)
        return 0
    if args.cmd == "apply":
        return cmd_apply(args.lang, args.packet)
    if args.cmd == "check":
        return cmd_check(args.lang, args.ids)
    cmd_status()
    return 0


if __name__ == "__main__":
    sys.exit(main())
