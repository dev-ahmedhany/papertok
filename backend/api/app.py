"""PaperTok API — FastAPI app implementing SPEC §5.

Reads the SQLite db read-only and the reel JSON files; writes nothing.
"""
import hmac
import json
import os
import re
import sqlite3
import threading
import time
from collections import defaultdict, deque
from pathlib import Path

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import FileResponse, JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from backend import i18n
from backend import interests as interest_catalog
from backend.reels import catalog

from backend.ingest.config import ARXIV_TRACKS

from . import appconfig, chaos, voice

DATA_DIR = Path(os.environ.get("PAPERTOK_DATA", Path(__file__).resolve().parents[1] / "data"))
# Venue Wi-Fi: ~100 people share one public IP, so the per-IP default is generous.
RATE_LIMIT = int(os.environ.get("PAPERTOK_RATE_LIMIT", "3000"))         # per IP per window
GLOBAL_LIMIT = int(os.environ.get("PAPERTOK_GLOBAL_LIMIT", "30000"))    # all IPs together (safety cap)
RATE_WINDOW = 60.0        # seconds
# The notice under a reel (AI-made, preprint, not medical advice) comes from backend/i18n.py: fixed wording per language.
ID_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._\-]*$")
MAX_ID = 64     # longest paper id we accept in a URL; longer ones are 404 before any file is touched


def valid_id(value) -> bool:
    return isinstance(value, str) and len(value) <= MAX_ID and bool(ID_RE.match(value))

FEEDS = [
    {"id": "hot", "title": "Hot on alphaXiv", "subtitle": "Most discussed this month"},
    {"id": "trending", "title": "Trending today", "subtitle": "Hugging Face upvotes"},
    {"id": "new", "title": "New", "subtitle": "Submitted this week"},
]
ARCHIVES = [{"id": i, "title": t} for i, t, _ in ARXIV_TRACKS]  # arXiv archives; papers.arxiv_track holds the id
TRACKS = [
    {"id": "ai", "title": "AI"},
    {"id": "security", "title": "Security"},
    {"id": "cloud", "title": "Cloud"},
    {"id": "apps", "title": "Apps & Software"},
    {"id": "robotics", "title": "Robotics"},
    {"id": "science", "title": "Science"},
]


def _minimal_errors(reel: dict) -> list:
    """Fallback check used only while agent 2's validator is not importable."""
    scenes = reel.get("scenes")
    if reel.get("schema") != 1 or not isinstance(scenes, list) or not 5 <= len(scenes) <= 7:
        return ["bad schema or scene count"]
    if scenes[0].get("type") != "hook" or scenes[-1].get("type") != "outro":
        return ["first must be hook, last must be outro"]
    return []


def _load_validator():
    """Use backend.reels.validate when it exists. Returns f(reel) -> list of errors."""
    try:
        from backend.reels import validate as v
    except Exception:
        return _minimal_errors
    for name in ("validate_reel", "validate", "check_reel", "errors_for"):
        fn = getattr(v, name, None)
        if callable(fn):
            def run(reel, fn=fn):
                try:
                    res = fn(reel)
                except Exception as e:  # validator rejects by raising
                    return [str(e)]
                if isinstance(res, tuple):  # (ok, errors)
                    res = res[1] if res[0] is False else []
                if res is True or res is None:
                    return []
                if res is False:
                    return ["invalid"]
                return list(res)  # list of error strings
            return run
    return _minimal_errors


class Store:
    """Read-only access to the db and the reel files, with a tiny per-file cache."""

    def __init__(self, data_dir: Path):
        self.db_path = data_dir / "papertok.db"
        self.reels_dir = data_dir / "reels"
        self.chaos_path = data_dir / "chaos.json"
        self.audio_dir = data_dir / "audio"
        self._playable = {}
        self._swr = {}
        self.cache_on = os.environ.get("PAPERTOK_API_CACHE", "1") != "0"  # tests turn the short caches off
        self._audio_index = {}  # lang -> (mtime_ns, {paper_id: {"<i>": ms}})
        self._voice_name = {}   # lang -> (mtime_ns, voice name)
        self.validate = _load_validator()
        self._cache = {}  # path -> (mtime_ns, reel or None)

    def db(self):
        con = sqlite3.connect(f"file:{self.db_path}?mode=ro", uri=True, timeout=5)
        con.row_factory = sqlite3.Row
        return con

    def query(self, sql, args=()):
        try:
            con = self.db()
        except sqlite3.Error:
            return []
        try:
            return con.execute(sql, args).fetchall()
        except sqlite3.Error:
            return []
        finally:
            con.close()

    def reel_path(self, paper_id: str, lang: str = i18n.SOURCE) -> Path:
        """English: reels/<id>.json; a translation: reels/<lang>/<id>.json."""
        return self.reels_dir / f"{paper_id}.json" if lang == i18n.SOURCE else self.reels_dir / lang / f"{paper_id}.json"

    def audio_root(self, lang: str = i18n.SOURCE) -> Path:
        """English: audio/<id>/...; a translation: audio/<lang>/<id>/..."""
        return self.audio_dir if lang == i18n.SOURCE else self.audio_dir / lang

    def voice_name(self, lang: str) -> str:
        """The voice the job used for this language: audio/<lang>/voice.txt (English: PAPERTOK_VOICE)."""
        if lang == i18n.SOURCE:
            return voice.VOICE
        path = self.audio_root(lang) / "voice.txt"
        mtime = self._mtime(path)
        hit = self._voice_name.get(lang)
        if hit and hit[0] == mtime:
            return hit[1]
        try:
            name = path.read_text().strip()
        except OSError:
            name = ""
        self._voice_name[lang] = (mtime, name)
        return name

    def reel(self, paper_id: str, lang: str = i18n.SOURCE):
        """The stored reel (in `lang`) if the file exists and is valid, else None. A translation must say its
        own language and keep its English source's scene types in the same order."""
        if not valid_id(paper_id) or lang not in i18n.LANGUAGES:
            return None
        path = self.reel_path(paper_id, lang)
        try:
            mtime = path.stat().st_mtime_ns
        except OSError:
            return None
        hit = self._cache.get(path)
        if hit and hit[0] == mtime:
            return hit[1]
        try:
            reel = json.loads(path.read_text())
            if not isinstance(reel, dict) or reel.get("lang") != lang or self.validate(reel):
                reel = None
            elif lang != i18n.SOURCE:
                src = self.reel(paper_id)
                if src is None or [x.get("type") for x in src["scenes"]] != [x.get("type") for x in reel["scenes"]]:
                    reel = None     # no source, or the translation drifted from it: never serve it
        except (OSError, ValueError):
            reel = None
        self._cache[path] = (mtime, reel)
        return reel

    def audio_index(self, lang: str = i18n.SOURCE) -> dict:
        """audio[/<lang>]/index.json, re-read whenever its mtime changes. Missing/broken -> {}."""
        path = self.audio_root(lang) / "index.json"
        try:
            mtime = path.stat().st_mtime_ns
        except OSError:
            self._audio_index[lang] = (None, {})
            return {}
        hit = self._audio_index.get(lang)
        if not hit or hit[0] != mtime:
            try:
                data = json.loads(path.read_text())
                if not isinstance(data, dict):
                    data = {}
            except (OSError, ValueError):
                data = {}
            hit = self._audio_index[lang] = (mtime, data)
        return hit[1]

    def clip_hashes(self, paper_id: str, lang: str = i18n.SOURCE) -> dict:
        """audio[/<lang>]/<id>/hashes.json: {"<scene i>": hash of the text that clip was made from}. Missing -> {}."""
        try:
            data = json.loads((self.audio_root(lang) / paper_id / "hashes.json").read_text())
            return data if isinstance(data, dict) else {}
        except (OSError, ValueError):
            return {}

    def voiced(self, reel: dict, lang: str = None) -> tuple:
        """(reel with audio fields, complete). A scene gets `audio` only when its clip FILE exists, the index
        lists it, and the clip was made from the scene's current text (a re-written scene has no clip until it
        is re-voiced). The URL ends in ?v=<hash of the text>, so a re-voiced clip never collides with a copy
        that a browser or the edge cached for a year. `complete` = every scene that is spoken has a clip."""
        lang = lang or reel.get("lang") or i18n.SOURCE
        pid = reel.get("paper_id")
        root = self.audio_root(lang)
        entry = self.audio_index(lang).get(pid)
        entry = entry if isinstance(entry, dict) else {}
        hashes = self.clip_hashes(pid, lang) if entry else {}
        vname = self.voice_name(lang)
        prefix = "audio" if lang == i18n.SOURCE else f"audio/{lang}"
        scenes, complete = [], True
        for i, scene in enumerate(reel["scenes"]):
            text = voice.speakable(scene, lang)
            ms = entry.get(str(i))
            if text and vname and isinstance(ms, int) and not isinstance(ms, bool) \
                    and (root / pid / f"{i}.mp3").is_file():
                now = voice.text_hash(text, vname, lang)
                # an English clip from before hashes existed is trusted; a translation's clip must carry its hash
                made_from = hashes.get(str(i), now if lang == i18n.SOURCE else None)
                if made_from == now or made_from in voice.older_hashes(text, vname, lang):
                    # ?v= is the hash the clip was MADE from: a re-voiced clip always gets a new URL
                    scene = {**scene, "audio": f"{prefix}/{pid}/{i}.mp3?v={made_from}", "audio_ms": ms}
                else:
                    complete = False
            elif text:
                complete = False
            scenes.append(scene)
        return {**reel, "scenes": scenes}, complete

    def add_audio(self, reel: dict) -> dict:
        """Give each original scene its audio path + duration (before chaos inserts anything)."""
        return self.voiced(reel)[0]

    def swr(self, key, ttl: float, compute):
        """Cache `compute()` for `ttl` seconds. When it is older, the stale value is returned at once and ONE
        background thread recomputes it, so no visitor waits for a walk over every reel. First call computes inline."""
        if not self.cache_on:
            return compute()
        now = time.monotonic()
        hit = self._swr.get(key)
        if hit is None:
            value = compute()
            self._swr[key] = (now, value, False)
            return value
        stamp, value, busy = hit
        if now - stamp > ttl and not busy:
            self._swr[key] = (stamp, value, True)

            def refresh():
                try:
                    self._swr[key] = (time.monotonic(), compute(), False)
                except Exception:
                    self._swr[key] = (stamp, value, False)
            threading.Thread(target=refresh, daemon=True).start()
        return value

    def _mtime(self, path) -> int:
        try:
            return path.stat().st_mtime_ns
        except OSError:
            return 0

    def playable(self, reel: dict) -> bool:
        """Feeds serve a reel only when every spoken scene has its clip, so the app never has to fall back to
        a robot voice. With no audio/index.json at all (no voice job yet, e.g. a dev checkout) nothing is
        held back. The answer is cached per reel and recomputed when the reel, the index, the clip folder
        (a clip added or removed) or hashes.json changes, so a feed does not stat every clip on every request."""
        lang = reel.get("lang") or i18n.SOURCE
        root = self.audio_root(lang)
        index = root / "index.json"
        if not index.is_file():
            # English with no voice job yet (a dev checkout): nothing is held back. A language with no voice at
            # all is not playable: its feeds use English until its clips exist.
            return lang == i18n.SOURCE
        pid = reel.get("paper_id")
        sig = (self._mtime(self.reel_path(pid, lang)), self._mtime(index), self._mtime(root / str(pid)),
               self._mtime(root / str(pid) / "hashes.json"), self._mtime(root / "voice.txt"))
        key = (lang, pid)
        hit = self._playable.get(key)
        if hit and hit[0] == sig:
            return hit[1]
        ok = self.voiced(reel, lang)[1]
        self._playable[key] = (sig, ok)
        return ok

    def serve(self, reel: dict, abstract: str, sv: int = 0, source: str = None, paper_url: str = None,
              lang: str = i18n.SOURCE) -> dict:
        """What clients get: the stored reel + audio, plus the chaos scene when the switch is on, then every
        scene the client (scene level `sv`) cannot show is swapped for its fallback. Every reel also says where
        the paper comes from (`source`, `paper_url`) and a `notice`: every reel says its summary and voice are AI-made,
        then by source: arXiv and medRxiv are preprints, OpenAlex papers in a health interest say "Not medical advice."."""
        reel = self.add_audio(reel)
        if catalog.needs_update(reel, sv):
            reel = catalog.update_reel(reel)
        elif chaos.is_on(self.chaos_path):
            reel = chaos.add_quote_scene(reel, abstract)
        source = source or "arxiv"
        extra = {"source": source,
                 "paper_url": paper_url or (f"https://arxiv.org/abs/{reel['paper_id']}" if source == "arxiv" else None)}
        # the notice is app chrome: it follows the reader's language even when the reel falls back to English
        notice = i18n.notice(source, reel.get("paper_id") in self.health_papers(), lang)
        if notice:
            extra["notice"] = notice
        return {**reel, **extra, "scenes": catalog.downgrade_scenes(reel["scenes"], sv)}

    def health_papers(self) -> set:
        """Ids of papers tagged with an interest marked `"health": true` in its catalog file (cached)."""
        return self.swr("health_papers", 30, self._health_papers_now)

    def _health_papers_now(self) -> set:
        slugs = [d["slug"] for d in interest_catalog.enabled() if d.get("health")]
        if not slugs:
            return set()
        try:
            marks = ",".join("?" * len(slugs))
            return {r["paper_id"] for r in self.query(f"SELECT DISTINCT paper_id FROM paper_interests WHERE slug IN ({marks})", slugs)}
        except sqlite3.Error:      # db not migrated yet: no interest tags
            return set()

    def has_columns(self, *names) -> bool:
        """True when `papers` already has these columns (the db is migrated by the ingest agent, not by us)."""
        have = {r["name"] for r in self.query("PRAGMA table_info(papers)")}
        return all(n in have for n in names)

    def source_cols(self) -> str:
        """SQL to add to a SELECT over `papers p`: the source columns, when they exist."""
        return ", p.source AS source, p.paper_url AS paper_url" if self.has_columns("source", "paper_url") else ""

    def paper_info(self, paper_id: str) -> dict:
        rows = self.query(f"SELECT p.abstract AS abstract{self.source_cols()} FROM papers p WHERE p.id = ?", (paper_id,))
        return dict(rows[0]) if rows else {}

    def reel_stats(self) -> dict:
        """{reels, voiced_reels, unvoiced_reels}: valid stored reels, how many of them feeds would serve (fully
        voiced), and the rest. It looks at every reel, so it is cached (see swr)."""
        return self.swr("reel_stats", 30, self._reel_stats_now)

    def _reel_stats_now(self) -> dict:
        reels = voiced = 0
        if self.reels_dir.is_dir():
            for path in self.reels_dir.glob("*.json"):
                reel = self.reel(path.stem)
                if reel is not None:
                    reels += 1
                    voiced += self.playable(reel)
        return {"reels": reels, "voiced_reels": voiced, "unvoiced_reels": reels - voiced}

    def archive_counts(self) -> dict:
        """{archive id: papers with a servable (valid, fully voiced) reel}. Walks every reel, so it is cached."""
        return self.swr("archive_counts", 30, self._archive_counts_now)

    def _archive_counts_now(self) -> dict:
        counts: dict = {}
        if self.has_columns("arxiv_track"):
            for row in self.query("SELECT id, arxiv_track FROM papers WHERE arxiv_track IS NOT NULL AND arxiv_track != ''"):
                if self.servable(row["id"]) is not None:
                    counts[row["arxiv_track"]] = counts.get(row["arxiv_track"], 0) + 1
        return counts

    def servable(self, paper_id: str, lang: str = i18n.SOURCE):
        """The reel for feeds: stored, valid and fully voiced (in `lang`); else None."""
        reel = self.reel(paper_id, lang)
        return reel if reel is not None and self.playable(reel) else None

    def localized(self, paper_id: str, lang: str):
        """The servable reel in the reader's language, else the English one (its `lang` says "en"), else None."""
        if lang != i18n.SOURCE:
            reel = self.servable(paper_id, lang)
            if reel is not None:
                return reel
        return self.servable(paper_id)

    def in_language_first(self, rows: list, lang: str) -> list:
        """[(row, reel)] for feeds: the reels translated into `lang` first (in feed order), then the English rest.
        `rows` are already the servable English pairs."""
        if lang == i18n.SOURCE:
            return rows
        mine, rest = [], []
        for row, reel in rows:
            tr = self.servable(row["paper_id"], lang)
            (mine if tr is not None else rest).append((row, tr if tr is not None else reel))
        return mine + rest

    def language_stats(self) -> list:
        """[{code, name, rtl, reels, voiced}] for every language (walks the translation folders, so cached)."""
        return self.swr("language_stats", 30, self._language_stats_now)

    def _language_stats_now(self) -> list:
        out = []
        for code, (name, rtl) in i18n.LANGUAGES.items():
            if code == i18n.SOURCE:
                st = self.reel_stats()
                reels, voiced = st["reels"], st["voiced_reels"]
            else:
                reels = voiced = 0
                folder = self.reels_dir / code
                if folder.is_dir():
                    for path in folder.glob("*.json"):
                        r = self.reel(path.stem, code)
                        if r is not None:
                            reels += 1
                            voiced += self.playable(r)
            out.append({"code": code, "name": name, "rtl": rtl, "reels": reels, "voiced": voiced})
        return out

    def interest_rows(self, slug: str) -> list:
        """Papers tagged with this interest, newest first (the reel may still be missing: check store.reel)."""
        return self.query(f"SELECT p.id AS paper_id, p.abstract AS abstract{self.source_cols()} FROM paper_interests pi "
                          "JOIN papers p ON p.id = pi.paper_id WHERE pi.slug = ? ORDER BY p.published DESC, p.id DESC", (slug,))

    def interest_info(self, d: dict, lang: str = i18n.SOURCE) -> dict:
        info = self.swr(("interest", d["slug"]), 30, lambda: self._interest_info_now(d))
        if lang == i18n.SOURCE:
            return info
        tr = (d.get("i18n") or {}).get(lang) or {}
        return {**info, **{k: tr[k] for k in ("title", "audience", "headline", "description") if tr.get(k)}, "lang": lang}

    def _interest_info_now(self, d: dict) -> dict:
        reels = sum(1 for r in self.interest_rows(d["slug"]) if self.servable(r["paper_id"]))
        return {"slug": d["slug"], "aliases": d.get("aliases", []), "title": d["title"], "audience": d["audience"],
                "headline": d["headline"], "description": d["description"], "reels": reels,
                "ready": not d.get("disabled") and reels >= d.get("min_reels", 10)}

    def abstract(self, paper_id: str) -> str:
        return self.paper_info(paper_id).get("abstract", "")


class RateLimiter:
    """Sliding window per IP, shared by all uvicorn workers through a tiny SQLite file.

    (Separate from papertok.db, which the API only reads.)
    """

    def __init__(self, path: Path, limit=RATE_LIMIT, window=RATE_WINDOW, global_limit=GLOBAL_LIMIT):
        self.path, self.limit, self.window = path, limit, window
        self.global_limit = global_limit
        path.parent.mkdir(parents=True, exist_ok=True)
        con = self._connect()
        con.execute("PRAGMA journal_mode=WAL")
        con.execute("CREATE TABLE IF NOT EXISTS hits (ip TEXT NOT NULL, ts REAL NOT NULL)")
        con.execute("CREATE INDEX IF NOT EXISTS hits_ip ON hits (ip, ts)")
        con.execute("CREATE INDEX IF NOT EXISTS hits_ts ON hits (ts)")
        con.close()

    def _connect(self):
        con = sqlite3.connect(self.path, timeout=5, isolation_level=None)
        con.execute("PRAGMA synchronous=OFF")  # disposable counters: skip the fsync per request
        return con

    def allow(self, ip: str, now: float = None) -> bool:
        now = time.time() if now is None else now
        con = self._connect()
        try:
            con.execute("BEGIN IMMEDIATE")  # one worker at a time, so the count is exact
            con.execute("DELETE FROM hits WHERE ts <= ?", (now - self.window,))
            (n,) = con.execute("SELECT COUNT(*) FROM hits WHERE ip = ?", (ip,)).fetchone()
            (total,) = con.execute("SELECT COUNT(*) FROM hits").fetchone()
            ok = n < self.limit and total < self.global_limit
            if ok:
                con.execute("INSERT INTO hits VALUES (?, ?)", (ip, now))
            con.execute("COMMIT")
            return ok
        except sqlite3.Error:
            return True  # never take the API down because of the limiter
        finally:
            con.close()


def edge_secret_ok(request: Request) -> bool:
    """True when the request carries our edge secret (env PAPERTOK_EDGE_SECRET, constant-time compare). Unset = never."""
    secret = os.environ.get("PAPERTOK_EDGE_SECRET", "")
    return bool(secret) and hmac.compare_digest(request.headers.get("x-edge-secret", "").encode(), secret.encode())


def client_ip(request: Request) -> str:
    """Who is calling, for the rate limit. X-Client-IP (set by our Cloudflare Worker) counts ONLY with a valid edge
    secret. Otherwise the peer address; behind Caddy on this machine (peer = loopback) the first X-Forwarded-For entry.
    A missing or wrong secret never refuses a request: the API stays reachable directly (old workshop kits)."""
    if edge_secret_ok(request):
        ip = request.headers.get("x-client-ip", "").strip()
        if ip:
            return ip[:64]
    peer = request.client.host if request.client else "?"
    # Behind Caddy on the same machine the real IP is in X-Forwarded-For.
    if peer in ("127.0.0.1", "::1"):
        fwd = request.headers.get("x-forwarded-for")
        if fwd:
            return fwd.split(",")[0].strip()
    return peer


def parse_sv(value) -> int:
    """The client's scene level from ?sv=. Absent, invalid or negative = 0 (the oldest clients)."""
    try:
        return max(0, int(value))
    except (TypeError, ValueError):
        return 0


def create_app(data_dir: Path = DATA_DIR, rate_limit: int = RATE_LIMIT, global_limit: int = GLOBAL_LIMIT) -> FastAPI:
    app = FastAPI(title="PaperTok API", docs_url=None, redoc_url=None, openapi_url=None)
    store = Store(Path(data_dir))
    app.state.store = store
    limiter = RateLimiter(Path(data_dir) / "ratelimit.db", limit=rate_limit, global_limit=global_limit)

    @app.on_event("startup")
    def warm_cache():
        # Validate every reel once now, so the first visitors do not pay for it.
        if store.reels_dir.is_dir():
            for path in store.reels_dir.glob("*.json"):
                store.reel(path.stem)
        store.reel_stats()
        store.archive_counts()

    @app.middleware("http")
    async def common(request: Request, call_next):
        if not limiter.allow(client_ip(request)):
            resp = JSONResponse({"error": "rate_limited"}, status_code=429)
            resp.headers["Retry-After"] = "60"
        else:
            resp = await call_next(request)
        resp.headers["Access-Control-Allow-Origin"] = "*"      # public read-only data and no cookies: * is safe
        resp.headers["X-Content-Type-Options"] = "nosniff"
        path = request.url.path
        if resp.status_code == 200 and (path.startswith(("/v1/reel/", "/v1/feed/"))
                                        or (path.startswith("/v1/interest/") and path.endswith("/feed"))):
            resp.headers["X-Scene-Level"] = str(min(parse_sv(request.query_params.get("sv")), catalog.max_level()))
        if resp.status_code not in (200, 206) or (resp.status_code == 206 and not path.startswith("/v1/audio/")):
            resp.headers["Cache-Control"] = "no-store"     # errors are never cached (a 404 clip must not stick for a year)
        elif request.url.path.startswith("/v1/audio/"):
            resp.headers["Cache-Control"] = "public, max-age=31536000, immutable"
        elif request.url.path.startswith("/v1/reel/"):
            resp.headers["Cache-Control"] = "public, max-age=3600"  # a reel never changes
        else:
            resp.headers["Cache-Control"] = "public, max-age=60"
        return resp

    @app.exception_handler(StarletteHTTPException)
    async def http_error(request, exc):
        return JSONResponse({"error": "not_found" if exc.status_code == 404 else "error"},
                            status_code=exc.status_code)

    @app.exception_handler(RequestValidationError)
    async def bad_request(request, exc):
        return JSONResponse({"error": "bad_request"}, status_code=400)

    def not_found():
        return JSONResponse({"error": "not_found"}, status_code=404)

    def source_of(row) -> tuple:
        keys = row.keys()
        return (row["source"] if "source" in keys else None, row["paper_url"] if "paper_url" in keys else None)

    @app.get("/v1/healthz")
    def healthz():
        papers = store.query("SELECT COUNT(*) AS n FROM papers")
        stats = store.reel_stats()
        last = store.query("SELECT MAX(fetched_at) AS t FROM papers")
        return {"ok": True, "papers": papers[0]["n"] if papers else 0, **stats,
                "last_ingest": last[0]["t"] if last else None, "chaos": chaos.is_on(store.chaos_path),
                "languages": {x["code"]: {"reels": x["reels"], "voiced": x["voiced"]} for x in store.language_stats()}}

    @app.get("/v1/languages")
    def languages():
        """The ten languages: native name, right-to-left, and how many reels are translated / fully voiced."""
        return store.language_stats()

    @app.get("/v1/feeds")
    def feeds():
        return FEEDS

    @app.get("/v1/archives")
    def archives():
        """The arXiv archives (cs, math, physics, ...) with how many papers have a reel the feeds would serve."""
        counts = store.archive_counts()
        return [{**a, "reels": counts.get(a["id"], 0)} for a in ARCHIVES]

    @app.get("/v1/tracks")
    def tracks():
        return TRACKS

    @app.get("/v1/feed/{feed}")
    def feed(feed: str, track: str = None, archive: str = None, cursor: int = 0, limit: int = 10, sv: str = None,
             lang: str = None):
        sv, lang = parse_sv(sv), i18n.parse_lang(lang)
        if feed not in {f["id"] for f in FEEDS}:
            return not_found()
        if archive is not None and archive not in {a["id"] for a in ARCHIVES}:
            return not_found()
        limit = max(1, min(limit, 20))
        cursor = max(0, cursor)
        sql = (f"SELECT f.paper_id, f.rank, p.hf_upvotes, p.abstract{store.source_cols()} FROM feed_entries f "
               "JOIN papers p ON p.id = f.paper_id WHERE f.feed = ?")
        args = [feed]
        if track:
            sql += " AND p.track = ?"
            args.append(track)
        if archive:
            if not store.has_columns("arxiv_track"):
                return {"items": [], "next_cursor": None}
            sql += " AND p.arxiv_track = ?"
            args.append(archive)
        def servable_rows():
            return [(row, reel) for row in store.query(sql + " ORDER BY f.rank", args)
                    if (reel := store.servable(row["paper_id"])) is not None]
        rows = store.swr(("feed", feed, track, archive), 10, servable_rows)
        if lang != i18n.SOURCE:     # this language's reels first, then English (never an empty feed)
            rows = store.swr(("feed", feed, track, archive, lang), 10, lambda: store.in_language_first(rows, lang))
        items, updates = [], 0
        for row, reel in rows[cursor:cursor + limit]:       # only the page is built (adds audio, downgrades)
            if catalog.needs_update(reel, sv):              # at most one "update required" reel per page
                updates += 1
                if updates > 1:
                    continue
            item = {**store.serve(reel, row["abstract"], sv, *source_of(row), lang=lang), "feed_rank": row["rank"]}
            if feed == "trending":
                item["upvotes"] = row["hf_upvotes"]
            items.append(item)
        more = cursor + limit < len(rows)
        return {"items": items, "next_cursor": cursor + limit if more else None}

    @app.get("/v1/reel/{paper_id}")
    def reel(paper_id: str, sv: str = None, lang: str = None):
        if not valid_id(paper_id):
            return not_found()
        lang = i18n.parse_lang(lang)
        found = store.reel(paper_id)
        if found is None:
            return not_found()
        if lang != i18n.SOURCE:                         # the translation when it is complete (voiced), else English
            found = store.servable(paper_id, lang) or found
        info = store.paper_info(paper_id)
        return store.serve(found, info.get("abstract", ""), parse_sv(sv), *source_of(info), lang=lang)

    @app.get("/v1/interests")
    def interests_list(lang: str = None):
        lang = i18n.parse_lang(lang)
        return [store.interest_info(d, lang) for d in interest_catalog.enabled()]

    @app.get("/v1/interest/{slug}")
    def interest(slug: str, lang: str = None):
        d = interest_catalog.definition(slug)
        return store.interest_info(d, i18n.parse_lang(lang)) if d else not_found()

    @app.get("/v1/interest/{slug}/feed")
    def interest_feed(slug: str, cursor: int = 0, limit: int = 10, sv: str = None, lang: str = None):
        d = interest_catalog.definition(slug)
        if not d:
            return not_found()
        sv, limit, cursor, lang = parse_sv(sv), max(1, min(limit, 20)), max(0, cursor), i18n.parse_lang(lang)
        rows = [(row, reel) for row in store.interest_rows(d["slug"])
                if (reel := store.servable(row["paper_id"])) is not None]
        rows = store.in_language_first(rows, lang)
        items, updates = [], 0
        for row, reel in rows[cursor:cursor + limit]:
            if catalog.needs_update(reel, sv):              # at most one "update required" reel per page
                updates += 1
                if updates > 1:
                    continue
            items.append(store.serve(reel, row["abstract"], sv, *source_of(row), lang=lang))
        more = cursor + limit < len(rows)
        return {"items": items, "next_cursor": cursor + limit if more else None}

    @app.get("/v1/app-config")
    def app_config(platform: str = None, build: int = 0, lang: str = None):
        """Force-update info for the app: it compares its own build number with min_build / latest_build.
        `message` is the operator's note in the app's language, or "" (the app then shows its own default)."""
        if platform not in appconfig.PLATFORMS:
            return JSONResponse({"error": "bad_request"}, status_code=400)
        return appconfig.for_app(Path(data_dir) / "app-config.json", platform, i18n.parse_lang(lang))

    @app.get("/v1/audio/{lang}/{paper_id}/{name}")
    def audio_lang(lang: str, paper_id: str, name: str):
        if lang not in i18n.TRANSLATED:
            return not_found()
        return audio_file(store.audio_root(lang), paper_id, name)

    @app.get("/v1/audio/{paper_id}/{name}")
    def audio(paper_id: str, name: str):
        return audio_file(store.audio_dir, paper_id, name)

    def audio_file(base: Path, paper_id: str, name: str):
        # name must be exactly "<scene index>.mp3": no slashes, dots or leading zeros
        if not valid_id(paper_id) or not re.fullmatch(r"(0|[1-9]\d{0,2})\.mp3", name):
            return not_found()
        try:
            root = base.resolve()
            path = (root / paper_id / name).resolve()
            if not path.is_relative_to(root) or not path.is_file():
                return not_found()
        except (OSError, ValueError):
            return not_found()
        return FileResponse(path, media_type="audio/mpeg")

    return app


app = create_app()
