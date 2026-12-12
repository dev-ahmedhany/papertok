"""Automatic reel writing with the Claude API (Message Batches), run hourly by a systemd timer.

    python -m backend.reels.auto              # one run: phase 1 collect, phase 2 submit
    python -m backend.reels.auto --dry-run    # build the requests, print one body + token estimate, NO network
    python -m backend.reels.auto --collect-only | --submit-only
    python -m backend.reels.auto --limit 10   # smaller batch (default REELS_BATCH_SIZE=50)

Phase 1  COLLECT  every unfinished batch whose processing_status is "ended": validate each reel
                  (backend/reels/validate.py + "stat numbers must appear in the abstract"),
                  write valid ones atomically to <data>/reels/, repair an invalid one ONCE with a
                  synchronous call, otherwise record the failure.
Phase 2  SUBMIT   one batch of papers without a reel, hottest first, with a per-archive quota
                  (round robin over cs, math, physics, ...), capped by REELS_DAILY_MAX (default 150).

State (batches, per-paper status, token usage, cost) lives in <data>/auto_reels.db.
Data folder: $REELS_DATA, else backend/data. Key: ANTHROPIC_API_KEY (env or ~/.papertok-reels.env).
Standard library + the official `anthropic` SDK (imported only when a real client is needed).
"""
import argparse
import datetime
import glob
import json
import os
import re
import sqlite3
import sys
import tempfile

from backend.reels import catalog as catalog_mod
from backend.reels import validate as V

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
MODEL = "claude-sonnet-5-5"
MAX_TOKENS = 16000
# $ per million tokens (Sonnet 5.5). Cache writes: 1.25x input (assumption). Batches: 50% off everything.
PRICE = {"input": 2.0, "output": 10.0, "cache_write": 2.5, "cache_read": 0.10}
BATCH_DISCOUNT = 0.5
DONE = {"ok", "invalid", "refused", "max_tokens"}      # never submitted again
RETRY = {"errored", "expired", "canceled"}             # may be submitted again (max 3 attempts)


def data_dir():
    return os.environ.get("REELS_DATA") or os.path.join(REPO, "backend", "data")


def env(name, default):
    try:
        return int(os.environ.get(name, default))
    except ValueError:
        return default


# --------------------------------------------------------------------------- catalog / schema
def load_catalog(max_level=None, base=None):
    """{type: definition} of the scenes the writer may use: the shared catalog (backend/reels/catalog.py reads
    catalog/scenes/*.json, the single source of truth, see ~/coord/wave5-catalog-spec.md), minus disabled
    scenes and scenes above REELS_MAX_LEVEL (default: the highest level in the catalog)."""
    if base is None:
        base = catalog_mod.get_catalog()
    if max_level is None:
        max_level = env("REELS_MAX_LEVEL", catalog_mod.max_level(base))
    cat = {t: d for t, d in base.items() if not d.get("disabled") and d.get("level", 0) <= max_level}
    if not cat:
        sys.exit("the scene catalog is empty (catalog/scenes/*.json); nothing to write with")
    return cat


def _field_schema(spec):
    k = spec["kind"]
    if k in ("text", "emoji", "paper_id", "url"):
        return {"type": "string"}
    if k == "role":
        return {"type": "string", "enum": list(V.ROLES)}
    if k == "object":
        return _object_schema(spec["fields"])
    if k == "number":
        return {"type": "number"}
    if k == "int":
        return {"type": "integer"}
    if k == "bool":
        return {"type": "boolean"}
    if k == "enum":
        return {"type": "string", "enum": list(spec["values"])}
    if k == "icon":
        return {"type": "string", "enum": sorted(V.ICONS)}
    if k == "list":
        item = spec["item"]
        if "kind" in item:
            return {"type": "array", "items": _field_schema(item)}
        return {"type": "array", "items": _object_schema(item)}
    raise ValueError(f"unknown field kind {k!r}")


def _object_schema(fields):
    props = {n: _field_schema(s) for n, s in fields.items()}
    req = [n for n, s in fields.items() if not s.get("optional")]
    return {"type": "object", "properties": props, "required": req, "additionalProperties": False}


def reel_schema(catalog):
    """JSON schema of what the model writes: {accent, emoji, scenes[...]}. Length limits and counts
    (maxLength, minItems...) are NOT in the schema (structured outputs may reject them); the guide
    states them and validate.py enforces them."""
    scenes = []
    for t in sorted(catalog):
        fields = dict(catalog[t]["fields"])
        fields.setdefault("ms", {"kind": "int"})
        obj = _object_schema(fields)
        obj["properties"] = {"type": {"type": "string", "enum": [t]}, **obj["properties"]}
        obj["required"] = ["type"] + obj["required"]
        scenes.append(obj)
    return {"type": "object", "additionalProperties": False, "required": ["accent", "emoji", "scenes"],
            "properties": {"accent": {"type": "string", "enum": sorted(V.ACCENTS)},
                           "emoji": {"type": "string"},
                           "scenes": {"type": "array", "items": {"anyOf": scenes}}}}


def generic_schema():
    """Fallback when the API rejects the catalog schema: one loose scene shape, validator does the rest."""
    text = {"type": "string"}
    scene = {"type": "object", "additionalProperties": False, "required": ["type", "ms"],
             "properties": {"type": text, "ms": {"type": "integer"}, "text": text, "title": text, "icon": text,
                            "value": text, "label": text, "before_label": text, "before": text,
                            "after_label": text, "after": text, "items": {"type": "array", "items": text}}}
    return {"type": "object", "additionalProperties": False, "required": ["accent", "emoji", "scenes"],
            "properties": {"accent": text, "emoji": text, "scenes": {"type": "array", "items": scene}}}


# --------------------------------------------------------------------------- prompt
RULES = """You write 30-second vertical "reels" that explain one research paper to a curious non-expert.
You get only the paper's title, track, category and abstract. Reply with JSON only: {accent, emoji, scenes}.

ACCURACY (most important; the reels are shown to real people)
- Use ONLY what the abstract says. Never add facts, examples, motivations or numbers from your own knowledge.
- Every number you write must appear literally in the abstract. A "stat" value must be digits that appear in it;
  if no usable number exists, use a "point" instead of a stat.
- No hype ("revolutionary", "game-changing", "breakthrough"), no promises the abstract does not state,
  no "will change the world". Say "suggests" where the authors only suggest.
- The "why" scene restates a result or limitation the abstract itself reports. Do not invent benefits.
- If the abstract is cut off or thin, use only the visible text and write fewer, shorter scenes.
- Dangerous topics (attacks, weapons, jailbreaks): findings and defences only, never how-to detail.
- A "quote" scene must copy one sentence of the abstract word for word. Numbers in chart scenes must appear in the abstract.
- HEALTH and MEDICAL papers (medRxiv preprints, clinical or oral-health studies, anything about patients):
  it is a preprint, not peer reviewed, so write "the study found" or "a preprint reports". Never give treatment or
  clinical advice and never tell the reader what to do. State the design and the sample size when the abstract gives
  them, and at least one limitation the abstract mentions (in a point or the why scene). Numbers only from the abstract.
- Plain text only: no LaTeX, no markdown, no emoji except the single "emoji" field, never "this paper".

STRUCTURE
- 5 to 7 scenes. The first is a "hook", the last is an "outro"; neither appears anywhere else.
- Every scene has "ms" (display time, 2500-7000); all "ms" together must add up to 22000-38000.
- Vary the scene mix between papers; do not give every reel the same shape.
- accent is one of: @ACCENTS@. emoji is exactly one emoji that fits the topic.
- Icons (point scenes): @ICONS@.

SCENE TYPES (limits are maximum characters)
@CATALOG@
"""


def _fields_text(fields, top=True):
    parts = []
    for n, s in fields.items():
        k = s["kind"]
        if k == "text":
            parts.append(f"{n} (text, max {s.get('max')})")
        elif k == "list":
            item = s["item"]
            sub = f"text max {item['max']}" if item.get("kind") == "text" else (
                f"{item['kind']}s" if "kind" in item else "objects: " + _fields_text(item, False))
            parts.append(f"{n} (list of {s.get('min', 0)}-{s.get('max', '?')}, {sub})")
        elif k == "object":
            parts.append(f"{n} (object: {_fields_text(s['fields'], False)})")
        elif k == "enum":
            parts.append(f"{n} (one of {', '.join(s['values'])})")
        else:
            parts.append(f"{n} ({k})")
    return "; ".join(parts + (["ms (int)"] if top else []))


def gold_examples():
    out = []
    for path in sorted(glob.glob(os.path.join(HERE, "gold", "*.json"))):
        with open(path, encoding="utf-8") as f:
            g = json.load(f)
        out.append(f"--- EXAMPLE {g['paper_id']}\nTitle: {g['title']}\nAbstract: {g['abstract']}\n"
                   f"Reel JSON: {json.dumps(g['reel'], ensure_ascii=False)}")
    return "\n\n".join(out)


def system_prompt(catalog):
    """Frozen and deterministic (sorted, no dates): the same bytes every call, so the prompt cache hits."""
    cat = "\n".join(f"- {t}: {c['summary']}. Use when: {c['use_when']}. Fields: {_fields_text(c['fields'])}"
                    for t, c in sorted(catalog.items()))
    rules = (RULES.replace("@ACCENTS@", ", ".join(sorted(V.ACCENTS)))
             .replace("@ICONS@", " ".join(sorted(V.ICONS))).replace("@CATALOG@", cat))
    return rules + "\nGOLD EXAMPLES (accurate, simple, no invented numbers):\n\n" + gold_examples() + "\n"


def user_turn(p):
    src = p.get("source")
    src_line = f"Source: {src} preprint\n" if src and src != "arxiv" else ""
    return (f"Paper {p['id']}\nTitle: {' '.join(p['title'].split())}\nTrack: {p['track']}\n"
            f"Category: {p['category']}\n{src_line}Abstract: {' '.join(p['abstract'].split())}")


def build_params(paper, catalog, schema):
    return {
        "model": MODEL,
        "max_tokens": MAX_TOKENS,
        "system": [{"type": "text", "text": system_prompt(catalog), "cache_control": {"type": "ephemeral"}}],
        "messages": [{"role": "user", "content": user_turn(paper)}],
        "output_config": {"effort": "medium", "format": {"type": "json_schema", "schema": schema}},
    }


def build_requests(papers, catalog, schema):
    return [{"custom_id": p["id"], "params": build_params(p, catalog, schema)} for p in papers]


# --------------------------------------------------------------------------- state
def open_state(data, create=True):
    path = os.path.join(data, "auto_reels.db")
    if not create and not os.path.exists(path):
        con = sqlite3.connect(":memory:")  # dry run: look, never write
    else:
        os.makedirs(data, exist_ok=True)
        con = sqlite3.connect(path)
    con.row_factory = sqlite3.Row
    con.executescript("""
    CREATE TABLE IF NOT EXISTS batches (id TEXT PRIMARY KEY, submitted_at TEXT, n INTEGER,
        status TEXT, collected_at TEXT);
    CREATE TABLE IF NOT EXISTS papers (paper_id TEXT PRIMARY KEY, status TEXT, batch_id TEXT,
        attempts INTEGER DEFAULT 0, submitted_at TEXT, detail TEXT, updated_at TEXT);
    CREATE TABLE IF NOT EXISTS usage (id INTEGER PRIMARY KEY AUTOINCREMENT, at TEXT, day TEXT, paper_id TEXT,
        kind TEXT, input INTEGER, cache_write INTEGER, cache_read INTEGER, output INTEGER, cost REAL);
    CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT);
    """)
    return con


def now():
    return datetime.datetime.now(datetime.timezone.utc)


def stamp():
    return now().isoformat(timespec="seconds")


def today():
    return now().strftime("%Y-%m-%d")


def get_meta(st, k, default=None):
    r = st.execute("SELECT v FROM meta WHERE k=?", (k,)).fetchone()
    return r["v"] if r else default


def set_meta(st, k, v):
    st.execute("INSERT INTO meta(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v", (k, v))
    st.commit()


def set_paper(st, pid, status, detail="", batch_id=None):
    st.execute("INSERT INTO papers(paper_id,status,batch_id,attempts,submitted_at,detail,updated_at) "
               "VALUES(?,?,?,0,?,?,?) ON CONFLICT(paper_id) DO UPDATE SET status=excluded.status, "
               "detail=excluded.detail, updated_at=excluded.updated_at, "
               "batch_id=COALESCE(excluded.batch_id, batch_id)",
               (pid, status, batch_id, stamp(), detail[:500], stamp()))
    st.commit()


# --------------------------------------------------------------------------- cost
def cost_of(u, batch):
    """u: dict(input, cache_write, cache_read, output) token counts -> dollars."""
    usd = (u["input"] * PRICE["input"] + u["cache_write"] * PRICE["cache_write"]
           + u["cache_read"] * PRICE["cache_read"] + u["output"] * PRICE["output"]) / 1e6
    return usd * (BATCH_DISCOUNT if batch else 1.0)


def usage_of(message):
    u = getattr(message, "usage", None)
    g = lambda n: int(getattr(u, n, 0) or 0)
    return {"input": g("input_tokens"), "cache_write": g("cache_creation_input_tokens"),
            "cache_read": g("cache_read_input_tokens"), "output": g("output_tokens")}


def log_usage(st, pid, kind, u):
    st.execute("INSERT INTO usage(at,day,paper_id,kind,input,cache_write,cache_read,output,cost) "
               "VALUES(?,?,?,?,?,?,?,?,?)",
               (stamp(), today(), pid, kind, u["input"], u["cache_write"], u["cache_read"], u["output"],
                cost_of(u, kind == "batch")))
    st.commit()


def day_totals(st):
    r = st.execute("SELECT COALESCE(SUM(input),0) i, COALESCE(SUM(cache_write),0) cw, COALESCE(SUM(cache_read),0) cr, "
                   "COALESCE(SUM(output),0) o, COALESCE(SUM(cost),0) c, COUNT(*) n FROM usage WHERE day=?",
                   (today(),)).fetchone()
    return dict(r)


# --------------------------------------------------------------------------- papers
def archive_of(category):
    return (category or "other").split(".")[0]


def load_interests():
    """Enabled interests from catalog/interests/*.json: [{slug, min_reels}] (see ~/coord/wave5-interest-links.md)."""
    out = []
    for path in sorted(glob.glob(os.path.join(REPO, "catalog", "interests", "*.json"))):
        with open(path, encoding="utf-8") as f:
            d = json.load(f)
        if not d.get("disabled"):
            out.append({"slug": d["slug"], "min_reels": int(d.get("min_reels", 0))})
    return out


def _columns(con, table):
    return {r[1] for r in con.execute(f"PRAGMA table_info({table})")}


def candidates(data, st, reels_dir):
    """Papers without a reel and not already handled, with a hotness score and their interest slugs."""
    db = os.path.join(data, "papertok.db")
    con = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    try:
        pcols = _columns(con, "papers")
        src = "p.source" if "source" in pcols else "'arxiv'"
        url = "p.paper_url" if "paper_url" in pcols else "NULL"
        rows = con.execute(
            "SELECT p.id, p.title, p.authors, p.abstract, p.primary_category AS category, p.track, p.published, "
            f"{src} AS source, {url} AS paper_url, COALESCE(p.hf_upvotes,0) AS up, "
            "(SELECT MIN(rank) FROM feed_entries f WHERE f.paper_id=p.id AND f.feed='hot') AS hot, "
            "(SELECT MIN(rank) FROM feed_entries f WHERE f.paper_id=p.id AND f.feed='new') AS new_ "
            "FROM papers p").fetchall()
        tags = {}
        if _columns(con, "paper_interests"):
            for r in con.execute("SELECT paper_id, slug FROM paper_interests"):
                tags.setdefault(r["paper_id"], set()).add(r["slug"])
    finally:
        con.close()
    known = {r["paper_id"]: r for r in st.execute("SELECT paper_id,status,attempts FROM papers")}
    out = []
    for r in rows:
        if os.path.exists(os.path.join(reels_dir, r["id"] + ".json")):
            continue
        k = known.get(r["id"])
        if k and (k["status"] in DONE or k["status"] == "submitted" or
                  (k["status"] in RETRY and k["attempts"] >= 3)):
            continue
        # hotness: HF upvotes + alphaXiv hot rank (100 for #1 ... 0) + a little for the "new" feed
        score = r["up"] + (max(0, 100 - r["hot"]) if r["hot"] is not None else 0) \
            + (max(0, 50 - r["new_"]) / 5 if r["new_"] is not None else 0)
        out.append({**dict(r), "score": score, "archive": archive_of(r["category"]),
                    "interests": tags.get(r["id"], set())})
    return out


def interest_deficits(data, st, reels_dir, interests):
    """{slug: reels still missing to reach min_reels}. A paper with a reel or a batch in flight counts as covered."""
    if not interests:
        return {}
    con = sqlite3.connect(f"file:{os.path.join(data, 'papertok.db')}?mode=ro", uri=True)
    try:
        if "paper_interests" not in {r[0] for r in con.execute("SELECT name FROM sqlite_master")}:
            return {}
        tagged = {}
        for pid, slug in con.execute("SELECT paper_id, slug FROM paper_interests"):
            tagged.setdefault(slug, set()).add(pid)
    finally:
        con.close()
    inflight = {r["paper_id"] for r in st.execute("SELECT paper_id FROM papers WHERE status='submitted'")}
    out = {}
    for i in interests:
        mine = tagged.get(i["slug"], set())
        have = sum(1 for pid in mine if pid in inflight or os.path.exists(os.path.join(reels_dir, pid + ".json")))
        if have < i["min_reels"]:
            out[i["slug"]] = i["min_reels"] - have
    return out


def pick(cands, n, deficits=None):
    """Interest papers first (until every enabled interest has min_reels reels), then the normal queue:
    per-archive quota, round robin over archives (hottest archive first), hottest paper of each first."""
    chosen, left = [], list(sorted(cands, key=lambda c: (-c["score"], c["id"])))
    deficits = dict(deficits or {})
    while deficits and len(chosen) < n:
        progressed = False
        for slug in sorted(deficits):
            hit = next((c for c in left if slug in c.get("interests", ())), None)
            if hit and len(chosen) < n:
                chosen.append(hit)
                left.remove(hit)
                deficits[slug] -= 1
                progressed = True
            if deficits[slug] <= 0 or hit is None:
                deficits.pop(slug)
        if not progressed:
            break
    by = {}
    for c in left:
        by.setdefault(c["archive"], []).append(c)
    order = sorted(by, key=lambda a: (-by[a][0]["score"], a))
    while len(chosen) < n and any(by.values()):
        for a in order:
            if by[a] and len(chosen) < n:
                chosen.append(by[a].pop(0))
    return chosen


def submitted_today(st):
    return st.execute("SELECT COUNT(*) FROM papers WHERE substr(submitted_at,1,10)=? AND status!='pending'",
                      (today(),)).fetchone()[0]


# --------------------------------------------------------------------------- reel assembly
def plain_title(t):
    """arXiv titles can hold LaTeX ($...$); the reel title must be plain text."""
    t = re.sub(r"\\(?:rm|mathrm|mathbb|text|emph|textbf|mathcal)\s*\{([^{}]*)\}", r"\1", t)
    t = t.replace("$", "").replace("\\", "").replace("{", "").replace("}", "")
    return " ".join(t.split())


def build_reel(paper, llm):
    names = [a.strip() for a in json.loads(paper["authors"]) if re.search(r"\w", a)]
    pid = paper["id"]
    if V.ID_RE.match(pid):
        links = {"arxiv": f"https://arxiv.org/abs/{pid}", "pdf": f"https://arxiv.org/pdf/{pid}",
                 "alphaxiv": f"https://www.alphaxiv.org/abs/{pid}"}
    else:  # medrxiv / openalex: the paper's own page
        links = {"paper": paper.get("paper_url") or ""}
    return {"schema": 1, "paper_id": pid, "lang": "en", "title": plain_title(paper["title"]),
            "authors": names[:3], "more_authors": max(0, len(names) - 3), "track": paper["track"],
            "category": paper["category"], "published": paper["published"][:10],
            "accent": llm.get("accent"), "emoji": llm.get("emoji"), "scenes": llm.get("scenes"),
            "links": links}


def _numbers(value, spec):
    """Every number-kind value of a scene field map (recursing into lists)."""
    out = []
    if spec.get("kind") in ("number", "int") and isinstance(value, (int, float)) and not isinstance(value, bool):
        out.append(value)
    elif spec.get("kind") == "list" and isinstance(value, list):
        item = spec.get("item", {})
        for v in value:
            if "kind" in item:
                out += _numbers(v, item)
            elif isinstance(v, dict):
                for k, sp in item.items():
                    out += _numbers(v.get(k), sp)
    return out


def extra_checks(reel, abstract, catalog):
    """Beyond validate.py: chart numbers must be in the abstract, a quote must be copied from it."""
    errs, pool = [], set(V.numbers_in(abstract))
    flat = " ".join(abstract.split())
    for i, sc in enumerate(reel.get("scenes") or []):
        d = catalog.get(sc.get("type")) if isinstance(sc, dict) else None
        if not d:
            continue
        for name, spec in d["fields"].items():
            for n in _numbers(sc.get(name), spec):
                txt = f"{n:g}" if isinstance(n, float) else str(n)
                if txt not in pool:
                    errs.append(f"scenes[{i}].{name}: number {txt} is not in the abstract")
        if sc["type"] == "quote" and " ".join(str(sc.get("text", "")).split()).strip(" .") not in flat:
            errs.append(f"scenes[{i}].text: a quote must be copied word for word from the abstract")
    return errs


def check(paper, text):
    """Parse the model's JSON text -> (reel or None, errors)."""
    try:
        llm = json.loads(text)
    except (TypeError, ValueError) as e:
        return None, [f"reply is not valid JSON: {e}"]
    if not isinstance(llm, dict):
        return None, ["reply must be a JSON object {accent, emoji, scenes}"]
    reel = build_reel(paper, llm)
    errs = V.validate_reel(reel, paper["abstract"])
    if not errs:
        errs = extra_checks(reel, paper["abstract"], catalog_mod.get_catalog())
    return reel, errs


def write_atomic(reels_dir, pid, reel):
    os.makedirs(reels_dir, exist_ok=True)
    final = os.path.join(reels_dir, pid + ".json")
    fd, tmp = tempfile.mkstemp(prefix=f".{pid}.", suffix=".tmp", dir=reels_dir)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            json.dump(reel, f, ensure_ascii=False, indent=2)
            f.write("\n")
        os.replace(tmp, final)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def text_of(message):
    return "".join(getattr(b, "text", "") or "" for b in getattr(message, "content", []) if getattr(b, "type", "") == "text")


# --------------------------------------------------------------------------- phase 1: collect
def paper_row(data, pid):
    con = sqlite3.connect(f"file:{os.path.join(data, 'papertok.db')}?mode=ro", uri=True)
    con.row_factory = sqlite3.Row
    try:
        cols = _columns(con, "papers")
        extra = "".join(f", {c}" for c in ("source", "paper_url") if c in cols)
        r = con.execute("SELECT id,title,authors,abstract,primary_category AS category,track,published" + extra +
                        " FROM papers WHERE id=?", (pid,)).fetchone()
    finally:
        con.close()
    return dict(r) if r else None


def repair(client, st, paper, raw, errors, catalog, schema):
    """ONE synchronous call: show the model its reply and the validator errors."""
    params = build_params(paper, catalog, schema)
    params["messages"] += [{"role": "assistant", "content": raw},
                           {"role": "user", "content": "The validator rejected your reel:\n- " + "\n- ".join(errors[:12])
                            + "\nReturn the corrected JSON only. Keep every claim inside the abstract."}]
    msg = client.messages.create(**params)
    log_usage(st, paper["id"], "repair", usage_of(msg))
    if getattr(msg, "stop_reason", None) in ("refusal", "max_tokens"):
        return None, [f"repair stopped: {msg.stop_reason}"]
    return check(paper, text_of(msg))


def handle_success(client, st, data, reels_dir, paper, message, catalog, schema, counts):
    pid = paper["id"]
    log_usage(st, pid, "batch", usage_of(message))
    stop = getattr(message, "stop_reason", None)
    if stop == "refusal":
        cat = getattr(getattr(message, "stop_details", None), "category", None)
        set_paper(st, pid, "refused", f"refusal category={cat}")
        print(f"  {pid}: refused ({cat}), skipped")
        counts["refused"] += 1
        return
    if stop == "max_tokens":
        set_paper(st, pid, "max_tokens", "hit max_tokens")
        print(f"  {pid}: max_tokens, skipped")
        counts["max_tokens"] += 1
        return
    raw = text_of(message)
    reel, errs = check(paper, raw)
    how = "ok"
    if errs:
        try:
            reel, errs2 = repair(client, st, paper, raw, errs, catalog, schema)
        except Exception as e:  # one failed repair must not stop the run
            reel, errs2 = None, [f"repair call failed: {type(e).__name__}: {e}"]
        errs, how = errs2, "repaired"
    if errs:
        set_paper(st, pid, "invalid", "; ".join(errs)[:500])
        print(f"  {pid}: invalid after repair: {errs[0]}")
        counts["invalid"] += 1
        return
    write_atomic(reels_dir, pid, reel)
    set_paper(st, pid, "ok", how)
    counts["ok"] += 1
    counts["repaired"] += how == "repaired"


def collect(client, st, data, catalog, schema):
    reels_dir = os.path.join(data, "reels")
    counts = {"ok": 0, "repaired": 0, "invalid": 0, "refused": 0, "max_tokens": 0, "errored": 0, "batches": 0}
    for b in st.execute("SELECT id FROM batches WHERE status='in_progress' ORDER BY submitted_at").fetchall():
        info = client.messages.batches.retrieve(b["id"])
        if getattr(info, "processing_status", None) != "ended":
            print(f"batch {b['id']}: {info.processing_status}, later")
            continue
        print(f"batch {b['id']}: ended, collecting")
        counts["batches"] += 1
        for entry in client.messages.batches.results(b["id"]):
            pid, res = entry.custom_id, entry.result
            row = st.execute("SELECT status FROM papers WHERE paper_id=?", (pid,)).fetchone()
            if row is None or row["status"] != "submitted":
                continue  # already handled in an earlier, interrupted pass
            paper = paper_row(data, pid)
            if paper is None:
                set_paper(st, pid, "errored", "paper not in the database")
                continue
            if res.type == "succeeded":
                handle_success(client, st, data, reels_dir, paper, res.message, catalog, schema, counts)
            else:  # errored | canceled | expired
                detail = res.type
                if res.type == "errored":
                    err = getattr(getattr(res, "error", None), "error", None) or getattr(res, "error", None)
                    detail = f"errored: {getattr(err, 'type', '')} {getattr(err, 'message', '')}".strip()
                    if "schema" in detail.lower():
                        set_meta(st, "schema_mode", "generic")
                        detail += " (next batch uses the generic schema)"
                st.execute("UPDATE papers SET attempts=attempts+1 WHERE paper_id=?", (pid,))
                set_paper(st, pid, res.type if res.type in RETRY else "errored", detail)
                print(f"  {pid}: {detail}")
                counts["errored"] += 1
        st.execute("UPDATE batches SET status='ended', collected_at=? WHERE id=?", (stamp(), b["id"]))
        st.commit()
    return counts


# --------------------------------------------------------------------------- phase 2: submit
def active_schema(st, catalog):
    return generic_schema() if get_meta(st, "schema_mode") == "generic" else reel_schema(catalog)


def submit(client, st, data, catalog, limit=None):
    reels_dir = os.path.join(data, "reels")
    cap = env("REELS_DAILY_MAX", 150)
    room = cap - submitted_today(st)
    if room <= 0:
        print(f"daily cap reached ({cap}), not submitting")
        return []
    n = min(limit or env("REELS_BATCH_SIZE", 50), room)
    interests = load_interests()
    chosen = pick(candidates(data, st, reels_dir), n, interest_deficits(data, st, reels_dir, interests))
    if not chosen:
        print("no papers without a reel")
        return []
    schema = active_schema(st, catalog)
    try:
        batch = client.messages.batches.create(requests=build_requests(chosen, catalog, schema))
    except Exception as e:
        if type(e).__name__ == "BadRequestError" and get_meta(st, "schema_mode") != "generic":
            print("API rejected the catalog schema, retrying with the generic schema:", str(e)[:200])
            set_meta(st, "schema_mode", "generic")
            batch = client.messages.batches.create(requests=build_requests(chosen, catalog, generic_schema()))
        else:
            raise
    st.execute("INSERT INTO batches(id,submitted_at,n,status) VALUES(?,?,?, 'in_progress')",
               (batch.id, stamp(), len(chosen)))
    for p in chosen:
        st.execute("INSERT INTO papers(paper_id,status,batch_id,attempts,submitted_at,detail,updated_at) "
                   "VALUES(?,?,?,0,?,?,?) ON CONFLICT(paper_id) DO UPDATE SET status='submitted', batch_id=?, "
                   "submitted_at=?, updated_at=?", (p["id"], "submitted", batch.id, stamp(), "", stamp(),
                                                    batch.id, stamp(), stamp()))
    st.commit()
    arch = {}
    for p in chosen:
        arch[p["archive"]] = arch.get(p["archive"], 0) + 1
    print(f"  {sum(1 for p in chosen if p['interests'])} of them are interest papers")
    print(f"submitted batch {batch.id}: {len(chosen)} papers, archives {dict(sorted(arch.items()))}")
    return chosen


# --------------------------------------------------------------------------- dry run
def estimate_tokens(obj):
    """No network, no tokenizer: ~4 characters per token (rough; real counts come back in usage)."""
    return len(json.dumps(obj, ensure_ascii=False)) // 4


def dry_run(data, limit, paper_id=None):
    st = open_state(data, create=False)
    catalog = load_catalog()
    schema = active_schema(st, catalog)
    cands = candidates(data, st, os.path.join(data, "reels"))
    if paper_id:
        cands = [c for c in cands if c["id"] == paper_id] or \
                [dict(paper_row(data, paper_id), score=0, archive=archive_of(paper_row(data, paper_id)["category"]))]
    chosen = pick(cands, limit or env("REELS_BATCH_SIZE", 50),
                  interest_deficits(data, st, os.path.join(data, "reels"), load_interests()))
    if not chosen:
        print("dry run: no papers without a reel")
        return 0
    reqs = build_requests(chosen, catalog, schema)
    print(f"# dry run: {len(chosen)} requests would be sent, no network used")
    print("# first request (complete body):")
    print(json.dumps(reqs[0], ensure_ascii=False, indent=2))
    sys_t = estimate_tokens(reqs[0]["params"]["system"])
    sch_t = estimate_tokens(schema)
    per = estimate_tokens(reqs[0]["params"]["messages"])
    print(f"# token estimate (chars/4): system {sys_t} (cached after the first call), schema {sch_t}, "
          f"this user turn {per}, expected output ~900")
    u = {"input": per * len(chosen) + sch_t * len(chosen), "cache_write": sys_t, "cache_read": sys_t * (len(chosen) - 1),
         "output": 900 * len(chosen)}
    print(f"# estimated batch cost: ${cost_of(u, True):.3f} for {len(chosen)} reels "
          f"(Sonnet 5.5, batch -50%, cache reads assumed)")
    arch = {}
    for p in chosen:
        arch[p["archive"]] = arch.get(p["archive"], 0) + 1
    print(f"# picked by hotness with an archive quota: {dict(sorted(arch.items()))}")
    return 0


# --------------------------------------------------------------------------- main
def load_env_file():
    path = os.path.expanduser("~/.papertok-reels.env")
    if os.environ.get("ANTHROPIC_API_KEY") or not os.path.exists(path):
        return
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#") and "=" in line:
            k, v = line.split("=", 1)
            os.environ.setdefault(k.strip(), v.strip().strip('"').strip("'"))


def make_client():
    load_env_file()
    if not os.environ.get("ANTHROPIC_API_KEY"):
        sys.exit("ANTHROPIC_API_KEY is not set (put it in ~/.papertok-reels.env); nothing done")
    import anthropic  # pip install anthropic (only needed for real runs)
    return anthropic.Anthropic()


def run(client, data, collect_phase=True, submit_phase=True, limit=None):
    st = open_state(data)
    catalog = load_catalog()
    if collect_phase:
        schema = active_schema(st, catalog)
        c = collect(client, st, data, catalog, schema)
        print(f"collected {c['batches']} batches: {c['ok']} ok ({c['repaired']} repaired), {c['invalid']} invalid, "
              f"{c['refused']} refused, {c['max_tokens']} max_tokens, {c['errored']} errored/expired/canceled")
    if submit_phase:
        submit(client, st, data, catalog, limit)
    t = day_totals(st)
    print(f"today {today()}: {t['n']} calls, tokens in {t['i']} / cache write {t['cw']} / cache read {t['cr']} / "
          f"out {t['o']}, cost ~${t['c']:.3f}")
    return st


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--dry-run", action="store_true", help="print one request body + token estimate, no network")
    ap.add_argument("--collect-only", action="store_true")
    ap.add_argument("--submit-only", action="store_true")
    ap.add_argument("--limit", type=int, help="papers per batch (default REELS_BATCH_SIZE=50)")
    ap.add_argument("--paper", help="with --dry-run: show the request for this paper id")
    a = ap.parse_args(argv)
    data = data_dir()
    if a.dry_run:
        return dry_run(data, a.limit, a.paper)
    client = make_client()
    run(client, data, not a.submit_only, not a.collect_only, a.limit)
    return 0


if __name__ == "__main__":
    sys.exit(main())
