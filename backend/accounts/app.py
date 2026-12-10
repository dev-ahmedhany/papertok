"""PaperReels accounts API.

Run (later, port 8791):
  backend/.venv/bin/uvicorn backend.accounts.app:create_app --factory --host 127.0.0.1 --port 8791
Sign-in three ways (email code, Google, Apple) -> our own session token "pr_...", sent as a Bearer header.
"""
import hmac
import logging
import os
import re
import secrets
import time
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

import httpx
import numpy as np

from fastapi import FastAPI, Request
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from . import db as dbm
from . import foryou
from .db import Db, sha256
from .embeddings import FastEmbedder, embed_missing, from_blob
from .mail import mailer_from_env, mask_email
from .papers import PapersDb, papers_db_path
from .oidc import APPLE_JWKS, GOOGLE_JWKS, JwksKeyProvider, TokenError, verify_apple, verify_google

log = logging.getLogger("accounts")
EMAIL_RE = re.compile(r"^[^@\s]{1,64}@[^@\s]{1,255}\.[^@\s]{2,}$")
PAPER_ID_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._\-]{0,31}$")
MAX_SAVED = 500
MAX_LIKES = 2000
TRACKS = ["ai", "security", "cloud", "apps", "robotics", "science"]
EMBED_ON_REQUEST_CAP = 64   # new papers embedded inside a request; the backfill command does the bulk


def _csv(name: str) -> list:
    return [x.strip() for x in os.environ.get(name, "").split(",") if x.strip()]


@dataclass
class Config:
    data_dir: Path = Path(__file__).resolve().parents[1] / "data"
    google_client_ids: list = field(default_factory=lambda: _csv("GOOGLE_CLIENT_IDS"))
    apple_audiences: list = field(default_factory=lambda: _csv("APPLE_AUDIENCES"))
    edge_secret: str = field(default_factory=lambda: os.environ.get("ACCOUNTS_EDGE_SECRET", ""))
    codes_per_email_hour: int = 3
    codes_per_ip_hour: int = 20
    papers_db: Path = field(default_factory=papers_db_path)   # env PAPERTOK_DB
    api_base: str = field(default_factory=lambda: os.environ.get("PAPERTOK_API_BASE", "http://127.0.0.1:8787/v1"))


def default_config() -> Config:
    cfg = Config()
    if os.environ.get("ACCOUNTS_DATA_DIR"):
        cfg.data_dir = Path(os.environ["ACCOUNTS_DATA_DIR"])
    return cfg


def date_of(iso: str):
    try:
        return datetime.strptime(iso[:10], "%Y-%m-%d").date()
    except (TypeError, ValueError):
        return None


def err(status: int, error: str, **extra) -> JSONResponse:
    return JSONResponse({"error": error, **extra}, status_code=status)


def client_ip(request: Request, edge_secret: str) -> str:
    """X-Client-IP (set by our Cloudflare Worker) only counts with a valid edge secret; else X-Forwarded-For / peer."""
    if edge_secret and hmac.compare_digest(request.headers.get("x-edge-secret", "").encode(), edge_secret.encode()):
        ip = request.headers.get("x-client-ip", "").strip()
        if ip:
            return ip
    fwd = request.headers.get("x-forwarded-for")
    if fwd:
        return fwd.split(",")[0].strip()
    return request.client.host if request.client else "?"


class HttpReelSource:
    """The reel JSON exactly as the public API serves it (audio fields and chaos included)."""

    def __init__(self, api_base: str):
        self.base = api_base.rstrip("/")
        self.http = httpx.Client(timeout=10, headers={"User-Agent": "PaperReels-accounts/0.1"})

    def get(self, paper_id: str):
        try:
            r = self.http.get(f"{self.base}/reel/{paper_id}")
            return r.json() if r.status_code == 200 else None
        except (httpx.HTTPError, ValueError):
            return None


def create_app(config: Config = None, mailer=None, google_keys=None, apple_keys=None,
               embedder=None, reel_source=None, clock=time.time) -> FastAPI:
    cfg = config or default_config()
    db = Db(cfg.data_dir / "accounts.db")
    mailer = mailer if mailer is not None else mailer_from_env()
    google_keys = google_keys or JwksKeyProvider(GOOGLE_JWKS)
    apple_keys = apple_keys or JwksKeyProvider(APPLE_JWKS)

    papers = PapersDb(cfg.papers_db)
    embedder = embedder or FastEmbedder()
    reel_source = reel_source or HttpReelSource(cfg.api_base)

    app = FastAPI(title="PaperReels accounts", docs_url=None, redoc_url=None, openapi_url=None)

    @app.middleware("http")
    async def cors(request: Request, call_next):
        resp = JSONResponse(None, status_code=204) if request.method == "OPTIONS" else await call_next(request)
        resp.headers["Access-Control-Allow-Origin"] = "*"
        resp.headers["Access-Control-Allow-Headers"] = "Authorization, Content-Type"
        resp.headers["Access-Control-Allow-Methods"] = "GET, POST, PUT, DELETE, OPTIONS"
        resp.headers["Cache-Control"] = "no-store"
        return resp

    @app.exception_handler(StarletteHTTPException)
    async def http_error(request, exc):
        return err(exc.status_code, {404: "not_found", 405: "method_not_allowed"}.get(exc.status_code, "error"))

    # ---- helpers ------------------------------------------------------------------------------
    async def json_body(request: Request):
        try:
            body = await request.json()
        except Exception:
            return None
        return body if isinstance(body, dict) else None

    def new_session(account) -> JSONResponse:
        token = "pr_" + secrets.token_urlsafe(32)
        expires = db.create_session(account["id"], sha256(token))
        return JSONResponse({"token": token, "expires_at": expires, "account": public(account)})

    def public(account) -> dict:
        return {"id": account["id"], "email": account["email"], "name": account["name"]}

    def authed(request: Request):
        """(account, None) or (None, error response)."""
        auth = request.headers.get("authorization", "")
        token = auth[7:].strip() if auth.lower().startswith("bearer ") else ""
        account = db.account_for_session(sha256(token)) if token.startswith("pr_") else None
        return (account, None) if account else (None, err(401, "bad_session"))

    def normalize_email(value):
        if not isinstance(value, str):
            return None
        email = value.strip().lower()
        return email if len(email) <= 254 and EMAIL_RE.match(email) else None

    # ---- email one-time code --------------------------------------------------------------------
    @app.post("/v1/auth/email/start")
    async def email_start(request: Request):
        body = await json_body(request)
        email = normalize_email((body or {}).get("email"))
        if not email:
            return err(400, "bad_email")
        if mailer is None:
            return err(503, "mail_not_configured")
        ip_ok = db.hit(f"ip:{client_ip(request, cfg.edge_secret)}", cfg.codes_per_ip_hour, 3600)
        email_ok = db.hit(f"mail:{sha256(email)}", cfg.codes_per_email_hour, 3600)
        if not (ip_ok and email_ok):
            return err(429, "rate_limited", retry_after=3600)
        code = f"{secrets.randbelow(1_000_000):06d}"
        db.put_code(sha256(email), sha256(f"{email}|{code}"))
        try:
            mailer.send_code(email, code)
        except Exception as e:
            log.warning("mail send failed for %s: %s", mask_email(email), type(e).__name__)
            return err(502, "mail_failed")
        log.info("code sent to %s", mask_email(email))
        return {"ok": True, "expires_in": dbm.CODE_TTL}

    @app.post("/v1/auth/email/verify")
    async def email_verify(request: Request):
        body = await json_body(request) or {}
        email, code = normalize_email(body.get("email")), body.get("code")
        if not email or not isinstance(code, str) or not re.fullmatch(r"\d{6}", code.strip()):
            return err(400, "bad_request")
        result = db.check_code(sha256(email), sha256(f"{email}|{code.strip()}"))
        if result == "too_many_tries":
            return err(429, result)
        if result != "ok":
            return err(400, result)
        account = db.resolve_account("email", sha256(email), email)
        return new_session(account)

    # ---- Google / Apple ---------------------------------------------------------------------------
    @app.post("/v1/auth/google")
    async def google(request: Request):
        body = await json_body(request) or {}
        token = body.get("id_token")
        if not isinstance(token, str) or not token:
            return err(400, "bad_request")
        if not cfg.google_client_ids:
            return err(503, "google_not_configured")
        try:
            ident = verify_google(token, google_keys, cfg.google_client_ids)
        except TokenError as e:
            log.info("google token rejected: %s", e)
            return err(401, "bad_token")
        return new_session(db.resolve_account("google", ident.subject, ident.email, ident.name))

    @app.post("/v1/auth/apple")
    async def apple(request: Request):
        body = await json_body(request) or {}
        token, name = body.get("identity_token"), body.get("name")
        if not isinstance(token, str) or not token:
            return err(400, "bad_request")
        if not cfg.apple_audiences:
            return err(503, "apple_not_configured")
        try:
            ident = verify_apple(token, apple_keys, cfg.apple_audiences, name if isinstance(name, str) else "")
        except TokenError as e:
            log.info("apple token rejected: %s", e)
            return err(401, "bad_token")
        account = db.resolve_account("apple", ident.subject, ident.email, ident.name)
        if account is None:  # new Apple user whose token carries no email: we cannot create an account
            return err(400, "no_email")
        return new_session(account)

    # ---- me ---------------------------------------------------------------------------------------
    @app.get("/v1/me")
    def me(request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        return {**public(account), "created_at": account["created_at"], "providers": db.providers(account["id"]),
                "private_relay_email": account["email"].endswith("@privaterelay.appleid.com")}

    @app.delete("/v1/me")
    def delete_me(request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        db.delete_account(account["id"], sha256(account["email"]))
        log.info("account deleted: %s", account["id"][:6])
        return {"ok": True, "deleted": True}

    # ---- saved papers -----------------------------------------------------------------------------
    @app.get("/v1/me/saved")
    def saved_get(request: Request):
        account, bad = authed(request)
        return bad or {"paper_ids": db.get_saved(account["id"])}

    @app.put("/v1/me/saved")
    async def saved_put(request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        ids = (await json_body(request) or {}).get("paper_ids")
        if not isinstance(ids, list) or len(ids) > MAX_SAVED or \
                not all(isinstance(p, str) and PAPER_ID_RE.match(p) for p in ids):
            return err(400, "bad_paper_ids", max=MAX_SAVED)
        ids = list(dict.fromkeys(ids))  # drop duplicates, keep the order
        db.set_saved(account["id"], ids)
        return {"paper_ids": ids}

    # ---- likes + topics -----------------------------------------------------------------------------
    def valid_paper_id(paper_id: str) -> bool:
        return bool(PAPER_ID_RE.match(paper_id))

    @app.get("/v1/me/likes")
    def likes_get(request: Request):
        account, bad = authed(request)
        return bad or {"paper_ids": [p for p, _ in db.get_likes(account["id"])]}   # newest first

    @app.post("/v1/me/likes/{paper_id}")
    def like_add(paper_id: str, request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        if not valid_paper_id(paper_id):
            return err(400, "bad_paper_id")
        if not db.like(account["id"], paper_id, clock(), MAX_LIKES):
            return err(429, "too_many_likes", max=MAX_LIKES)
        return {"ok": True}

    @app.delete("/v1/me/likes/{paper_id}")
    def like_remove(paper_id: str, request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        db.unlike(account["id"], paper_id)   # idempotent
        return {"ok": True}

    @app.get("/v1/me/topics")
    def topics_get(request: Request):
        account, bad = authed(request)
        return bad or {"tracks": db.get_topics(account["id"])}

    @app.put("/v1/me/topics")
    async def topics_put(request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        tracks = (await json_body(request) or {}).get("tracks")
        if not isinstance(tracks, list) or not all(isinstance(t, str) and t in TRACKS for t in tracks):
            return err(400, "bad_tracks", tracks=TRACKS)
        tracks = list(dict.fromkeys(tracks))
        db.set_topics(account["id"], tracks)
        return {"tracks": tracks}

    # ---- For you ------------------------------------------------------------------------------------
    @app.get("/v1/me/for-you")
    def for_you(request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        try:
            limit = max(1, min(int(request.query_params.get("limit", 10)), 20))
            cursor = max(0, int(request.query_params.get("cursor") or 0))
        except ValueError:
            return err(400, "bad_request")

        now = clock()
        today = datetime.fromtimestamp(now, timezone.utc).date()
        likes = db.get_likes(account["id"])
        skip = {p for p, _ in likes} | set(db.get_saved(account["id"]))
        rows = [r for r in papers.recent((today - timedelta(days=foryou.WINDOW_DAYS)).isoformat()) if r["id"] not in skip]
        ranks = papers.ranks()

        # Vectors: embed what is new (bounded), then load what we have.
        embed_missing(db, papers, embedder, [r["id"] for r in rows] + [p for p, _ in likes], cap=EMBED_ON_REQUEST_CAP)
        vecs = db.get_embeddings(embedder.model, [r["id"] for r in rows] + [p for p, _ in likes])
        vec = lambda pid: from_blob(vecs[pid][1]) if pid in vecs else None

        taste = foryou.taste_vector([(vec(p), t) for p, t in likes if vec(p) is not None], now)
        cands = [foryou.Candidate(r["id"], r["track"], date_of(r["published"]), vec(r["id"]),
                                  ranks["hot"].get(r["id"]), ranks["trending"].get(r["id"]))
                 for r in rows if date_of(r["published"])]
        ranked = foryou.rank_for_you(cands, taste, db.get_topics(account["id"]), today)

        # Fetch the reels; a paper whose reel is not servable is skipped and the page is topped up.
        items, pos = [], cursor
        while pos < len(ranked) and len(items) < limit:
            reel = reel_source.get(ranked[pos])
            pos += 1
            if reel:
                items.append(reel)
        return {"items": items, "next_cursor": pos if pos < len(ranked) else None}

    # ---- push devices -----------------------------------------------------------------------------
    @app.post("/v1/me/devices")
    async def device_add(request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        body = await json_body(request) or {}
        token, platform, tz = body.get("fcm_token"), body.get("platform"), body.get("tz")
        if not isinstance(token, str) or not 20 <= len(token) <= 4096 or platform not in ("android", "ios"):
            return err(400, "bad_device")
        try:
            ZoneInfo(tz)
        except Exception:
            return err(400, "bad_tz")
        db.upsert_device(account["id"], token, platform, tz)
        return {"ok": True}

    @app.delete("/v1/me/devices/{token:path}")
    def device_delete(token: str, request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        db.delete_device(account["id"], token)  # idempotent: unknown token is fine
        return {"ok": True}

    return app
