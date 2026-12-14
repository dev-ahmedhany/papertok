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
from starlette.concurrency import run_in_threadpool
from starlette.exceptions import HTTPException as StarletteHTTPException

from . import db as dbm
from backend import i18n

from . import foryou
from backend import interests as interest_catalog
from .apple_revoke import AppleAuth
from .db import Db, sha256
from .embeddings import FastEmbedder, embed_missing, from_blob
from .mail import mailer_from_env, mask_email
from .papers import PapersDb, papers_db_path
from .oidc import APPLE_JWKS, GOOGLE_JWKS, JwksKeyProvider, TokenError, verify_apple, verify_google

log = logging.getLogger("accounts")
EMAIL_RE = re.compile(r"^[^@\s]{1,64}@[^@\s]{1,255}\.[^@\s]{2,}$")
PAPER_ID_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._\-]{0,31}$")
BUNDLE_ID = "com.zadcode.paperreels"          # the native iOS app; Android's intent package is the same id
APPLE_FORM_RE = re.compile(r"^[A-Za-z0-9%&=._~+*\-]{0,16384}$")   # a urlencoded form body: safe to put in a URL
MAX_LIKED, MAX_SEEN, MAX_RECOMMEND = 50, 300, 30
MAX_INTERESTS = 10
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
    apple_services_id: str = field(default_factory=lambda: os.environ.get("APPLE_SERVICES_ID", "").strip())  # Android + web
    apple_web_return_url: str = field(default_factory=lambda: safe_return_url(os.environ.get("APPLE_WEB_RETURN_URL", "").strip()))
    edge_secret: str = field(default_factory=lambda: os.environ.get("ACCOUNTS_EDGE_SECRET", ""))
    codes_per_email_hour: int = 3
    codes_per_ip_hour: int = 20
    recommend_per_ip_minute: int = 60
    auth_per_ip_minute: int = 60            # google / apple / email verify / logout, per client IP
    papers_db: Path = field(default_factory=papers_db_path)   # env PAPERTOK_DB
    api_base: str = field(default_factory=lambda: os.environ.get("PAPERTOK_API_BASE", "http://127.0.0.1:8787/v1"))


def default_config() -> Config:
    cfg = Config()
    if os.environ.get("ACCOUNTS_DATA_DIR"):
        cfg.data_dir = Path(os.environ["ACCOUNTS_DATA_DIR"])
    return cfg


def parse_sv(value) -> int:
    """The client's scene level (?sv=): absent, invalid or negative = 0."""
    try:
        return max(0, int(value))
    except (TypeError, ValueError):
        return 0


def date_of(iso: str):
    try:
        return datetime.strptime(iso[:10], "%Y-%m-%d").date()
    except (TypeError, ValueError):
        return None


def err(status: int, error: str, **extra) -> JSONResponse:
    return JSONResponse({"error": error, **extra}, status_code=status)


def edge_ok(request: Request, edge_secret: str) -> bool:
    """True when the request carries our edge secret (constant-time compare). Only the Cloudflare Worker has it."""
    return bool(edge_secret) and hmac.compare_digest(request.headers.get("x-edge-secret", "").encode(), edge_secret.encode())


def is_local_direct(request: Request) -> bool:
    """A call made on this machine without any proxy in between (health checks, an operator with curl)."""
    return bool(request.client) and request.client.host in ("127.0.0.1", "::1") and "x-forwarded-for" not in request.headers


def client_ip(request: Request, edge_secret: str) -> str:
    """X-Client-IP (set by our Cloudflare Worker) counts ONLY with a valid edge secret. With a secret configured,
    X-Forwarded-For is never trusted (anyone can write it): the peer address is used. Without a secret (dev, tests)
    the old X-Forwarded-For / peer logic applies."""
    if edge_ok(request, edge_secret):
        ip = request.headers.get("x-client-ip", "").strip()
        if ip:
            return ip[:64]
    elif not edge_secret:
        fwd = request.headers.get("x-forwarded-for")
        if fwd:
            return fwd.split(",")[0].strip()[:64]
    return request.client.host if request.client else "?"


def safe_return_url(url: str) -> str:
    """APPLE_WEB_RETURN_URL must be a plain https URL without a fragment, spaces or control characters (it is put in
    a Location header); anything else counts as unset so the web flow answers 503 instead of redirecting somewhere odd."""
    ok = url.startswith("https://") and "#" not in url and not any(c.isspace() or ord(c) < 32 or c in '"<>\\' for c in url)
    return url if ok and len(url) <= 300 else ""


MAX_BODY = 64 * 1024            # every endpoint takes small JSON; the Apple form is capped lower below


class BodyLimit:
    """ASGI middleware: a request body over MAX_BODY bytes is refused (413) before it is read into memory, both by its
    Content-Length and while streaming (chunked bodies have none). While streaming, the app is handed an empty end of
    body (so nothing is parsed) and whatever it answers is replaced by the 413."""

    def __init__(self, app, limit: int = MAX_BODY):
        self.app, self.limit = app, limit

    async def __call__(self, scope, receive, send):
        if scope["type"] != "http":
            return await self.app(scope, receive, send)
        for k, v in scope["headers"]:
            if k == b"content-length":
                try:
                    if int(v) > self.limit:
                        return await self.refuse(send)
                except ValueError:
                    return await self.refuse(send)
        seen, over = 0, False

        async def limited():
            nonlocal seen, over
            if over:
                return {"type": "http.request", "body": b"", "more_body": False}
            msg = await receive()
            if msg["type"] == "http.request":
                seen += len(msg.get("body", b""))
                if seen > self.limit:
                    over = True
                    return {"type": "http.request", "body": b"", "more_body": False}
            return msg

        async def guarded(msg):
            if not over:
                await send(msg)
            elif msg["type"] == "http.response.start":
                await self.refuse(send)          # the app's own answer is dropped; its body message is ignored below
        await self.app(scope, limited, guarded)

    async def refuse(self, send):
        body = b'{"error":"payload_too_large"}'
        await send({"type": "http.response.start", "status": 413, "headers": [
            (b"content-type", b"application/json"), (b"content-length", str(len(body)).encode()),
            (b"access-control-allow-origin", b"*"), (b"cache-control", b"no-store")]})
        await send({"type": "http.response.body", "body": body})




class HttpReelSource:
    """The reel JSON exactly as the public API serves it (audio fields and chaos included)."""

    def __init__(self, api_base: str):
        self.base = api_base.rstrip("/")
        self.http = httpx.Client(timeout=10, headers={"User-Agent": "PaperReels-accounts/0.1"})

    def get(self, paper_id: str, sv: int = 0, lang: str = "en"):
        params = {k: v for k, v in (("sv", sv), ("lang", lang)) if v and v != "en"}
        try:
            r = self.http.get(f"{self.base}/reel/{paper_id}", params=params or None)
            return r.json() if r.status_code == 200 else None
        except (httpx.HTTPError, ValueError):
            return None


def create_app(config: Config = None, mailer=None, google_keys=None, apple_keys=None, apple_auth=None,
               embedder=None, reel_source=None, clock=time.time) -> FastAPI:
    cfg = config or default_config()
    db = Db(cfg.data_dir / "accounts.db")
    mailer = mailer if mailer is not None else mailer_from_env()
    apple_all = cfg.apple_audiences + ([cfg.apple_services_id] if cfg.apple_services_id else [])
    google_keys = google_keys or JwksKeyProvider(GOOGLE_JWKS)
    apple_keys = apple_keys or JwksKeyProvider(APPLE_JWKS)

    apple_auth = apple_auth if apple_auth is not None else AppleAuth.from_env()   # None: revocation is off
    papers = PapersDb(cfg.papers_db)
    embedder = embedder or FastEmbedder()
    reel_source = reel_source or HttpReelSource(cfg.api_base)

    cfg.apple_web_return_url = safe_return_url(cfg.apple_web_return_url or "")
    if not cfg.edge_secret:
        log.warning("ACCOUNTS_EDGE_SECRET is not set: the service accepts calls that bypass the Cloudflare Worker "
                    "and trusts X-Forwarded-For. Fine for development, never in production.")

    app = FastAPI(title="PaperReels accounts", docs_url=None, redoc_url=None, openapi_url=None)
    app.add_middleware(BodyLimit)

    @app.middleware("http")
    async def cors(request: Request, call_next):
        # The service is only meant to be reached through our Worker, which adds X-Edge-Secret. Everything else
        # (the public Caddy name called directly, a spoofed X-Forwarded-For) is refused. Local direct calls pass.
        if cfg.edge_secret and not edge_ok(request, cfg.edge_secret) and not is_local_direct(request):
            resp = err(403, "forbidden")
        else:
            resp = JSONResponse(None, status_code=204) if request.method == "OPTIONS" else await call_next(request)
        resp.headers["Access-Control-Allow-Origin"] = "*"      # no cookies anywhere: the session is a Bearer header
        resp.headers["X-Content-Type-Options"] = "nosniff"
        resp.headers["Referrer-Policy"] = "no-referrer"
        resp.headers["Access-Control-Allow-Headers"] = "Authorization, Content-Type"
        resp.headers["Access-Control-Allow-Methods"] = "GET, POST, PUT, DELETE, OPTIONS"
        resp.headers.setdefault("Cache-Control", "no-store")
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

    def auth_limited(request: Request):
        """A 429 response when this client IP made too many sign-in calls (verify, google, apple, logout) this minute."""
        if db.hit(f"auth:{sha256(client_ip(request, cfg.edge_secret))}", cfg.auth_per_ip_minute, 60, clock()):
            return None
        return err(429, "rate_limited", retry_after=60)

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
        if (limited := auth_limited(request)):
            return limited
        body = await json_body(request) or {}
        email, code = normalize_email(body.get("email")), body.get("code")
        if not email or not isinstance(code, str) or not re.fullmatch(r"[0-9]{6}", code.strip()):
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
        if (limited := auth_limited(request)):
            return limited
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
        if (limited := auth_limited(request)):
            return limited
        body = await json_body(request) or {}
        token, name, nonce = body.get("identity_token"), body.get("name"), body.get("nonce")
        code = body.get("authorization_code")
        if not isinstance(token, str) or not token or not (nonce is None or (isinstance(nonce, str) and 8 <= len(nonce) <= 256)):
            return err(400, "bad_request")
        if not apple_all:
            return err(503, "apple_not_configured")
        try:
            ident = verify_apple(token, apple_keys, apple_all, name if isinstance(name, str) else "", nonce)
        except TokenError as e:
            log.info("apple token rejected: %s", e)
            return err(401, "bad_token")
        account = db.resolve_account("apple", ident.subject, ident.email, ident.name)
        if account is None:  # new Apple user whose token carries no email: we cannot create an account
            return err(400, "no_email")
        if isinstance(code, str) and 0 < len(code) <= 2048 and apple_auth and apple_auth.can_store and ident.audience:
            await run_in_threadpool(keep_apple_token, account["id"], code, ident.audience)
        return new_session(account)

    def keep_apple_token(account_id: str, code: str, client_id: str):
        """Exchange the authorization code and keep the refresh token (encrypted) for revocation at deletion.
        Best effort: any failure is logged by AppleAuth and the sign-in carries on."""
        try:
            refresh = apple_auth.exchange(code, client_id)
            if refresh:
                db.put_apple_token(account_id, client_id, apple_auth.encrypt(refresh))
        except Exception as e:      # never fail a sign-in because of this
            log.warning("apple token keep failed: %s", type(e).__name__)

    @app.get("/v1/auth/providers")
    def providers():
        """Which sign-in buttons work on this server (the app shows only those)."""
        return JSONResponse({"email": mailer is not None, "google": bool(cfg.google_client_ids),
                             "apple_native": BUNDLE_ID in cfg.apple_audiences,
                             "apple_web": bool(cfg.apple_services_id)},
                            headers={"Cache-Control": "public, max-age=60"})

    @app.post("/v1/auth/apple/callback")
    async def apple_callback(request: Request):
        """Apple posts its result here (response_mode=form_post) for the Android and web flows."""
        if not cfg.apple_services_id:
            return err(404, "not_found")
        body = await request.body()          # BodyLimit already refused anything over 64 KB
        if len(body) > 16384:
            return err(413, "payload_too_large")
        raw = body.decode("utf-8", "replace")
        if not APPLE_FORM_RE.match(raw):
            return err(400, "bad_request")
        state = dict(p.split("=", 1) for p in raw.split("&") if "=" in p).get("state", "")
        if state.startswith("web"):     # the web app starts its state with "web"; Android's plugin does not
            if not cfg.apple_web_return_url:
                return err(503, "apple_not_configured")
            return JSONResponse(None, status_code=303, headers={"Location": f"{cfg.apple_web_return_url}#{raw}"})
        return JSONResponse(None, status_code=303, headers={
            "Location": f"intent://callback?{raw}#Intent;package={BUNDLE_ID};scheme=signinwithapple;end"})

    @app.post("/v1/auth/logout")
    def logout(request: Request):
        """Revoke THIS session (the token stops working at once). Other sessions of the account stay."""
        if (limited := auth_limited(request)):
            return limited
        account, bad = authed(request)
        if bad:
            return bad
        auth = request.headers.get("authorization", "")
        db.delete_session(sha256(auth[7:].strip()))
        return {"ok": True}

    def revoke_apple_token(account_id: str):
        """Revoke the user's Sign in with Apple token at Apple before the rows are deleted. Best effort: the deletion
        always goes on (missing config or key, no stored token, Apple down: logged and skipped)."""
        try:
            row = db.get_apple_token(account_id)
            if row is None:
                return
            if not (apple_auth and apple_auth.can_store):
                log.info("apple token not revoked: revocation is not configured")
                return
            token = apple_auth.decrypt(row["token_enc"])
            if token:
                apple_auth.revoke(token, row["client_id"])
            else:
                log.warning("apple token not revoked: it can not be decrypted (data key changed?)")
        except Exception as e:
            log.warning("apple revoke skipped: %s", type(e).__name__)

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
        revoke_apple_token(account["id"])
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
    def interest_seed(slugs: list):
        """Unit centroid of the vectors of the newest papers tagged with these interests (None if there are none)."""
        ids = [i for slug in slugs for i in papers.interest_paper_ids(slug)]
        if not ids:
            return None
        embed_missing(db, papers, embedder, ids, cap=EMBED_ON_REQUEST_CAP)
        vecs = db.get_embeddings(embedder.model, ids)
        if not vecs:
            return None
        total = np.sum([from_blob(v[1]) for v in vecs.values()], axis=0)
        norm = np.linalg.norm(total)
        return total / norm if norm > 1e-9 else None

    def recommend(likes: list, skip: set, topics: list, limit: int, cursor: int, sv: int = 0, slugs: list = (),
                  lang: str = "en") -> dict:
        """The mix behind both For you endpoints. likes: [(paper_id, liked_at_epoch)]. sv: the client's scene level
        (medRxiv papers only for sv >= 2). slugs: the user's interests."""
        now = clock()
        today = datetime.fromtimestamp(now, timezone.utc).date()
        skip = skip | {p for p, _ in likes}
        # someone who chose an interest gets a longer look back (45 days): a niche feed (dentistry) has few papers a week
        window = 45 if slugs else foryou.WINDOW_DAYS
        rows = [r for r in papers.recent((today - timedelta(days=window)).isoformat(), medrxiv=sv >= 2)
                if r["id"] not in skip]
        ranks = papers.ranks()

        # Vectors: embed what is new (bounded), then load what we have.
        embed_missing(db, papers, embedder, [r["id"] for r in rows] + [p for p, _ in likes], cap=EMBED_ON_REQUEST_CAP)
        vecs = db.get_embeddings(embedder.model, [r["id"] for r in rows] + [p for p, _ in likes])
        vec = lambda pid: from_blob(vecs[pid][1]) if pid in vecs else None

        usable = [(vec(p), t) for p, t in likes if vec(p) is not None]
        seed = interest_seed(list(slugs)) if slugs and len(usable) < foryou.SEED_LIKES else None
        taste = foryou.taste_vector(usable, now, seed, len(usable))
        # Dentistry stays with dentistry: a dental paper is only a candidate for someone who chose that interest or
        # liked a dental paper (the taste vector alone is not enough: dental text sits close to general medicine).
        dental = set(papers.interest_paper_ids("dentistry", limit=5000))
        if "dentistry" not in slugs and not any(p in dental for p, _ in likes):
            rows = [r for r in rows if r["id"] not in dental]
        cands = [foryou.Candidate(r["id"], r["track"], date_of(r["published"]), vec(r["id"]),
                                  ranks["hot"].get(r["id"]), ranks["trending"].get(r["id"]))
                 for r in rows if date_of(r["published"])]
        ranked = foryou.rank_for_you(cands, taste, topics, today, [v for v, _ in usable])

        # Fetch the reels; a paper whose reel is not servable is skipped and the page is topped up.
        items, pos = [], cursor
        while pos < len(ranked) and len(items) < limit:
            reel = reel_source.get(ranked[pos], sv, lang) if lang != "en" else reel_source.get(ranked[pos], sv)
            pos += 1
            if reel:
                items.append(reel)
        return {"items": items, "next_cursor": pos if pos < len(ranked) else None}

    @app.get("/v1/me/interests")
    def interests_get(request: Request):
        account, bad = authed(request)
        return bad or {"interests": db.get_interests(account["id"])}

    @app.put("/v1/me/interests")
    async def interests_put(request: Request):
        """Replace the list. Slugs or aliases from catalog/interests/; stored as canonical slugs."""
        account, bad = authed(request)
        if bad:
            return bad
        body = await json_body(request) or {}
        raw = body.get("interests")
        if not isinstance(raw, list) or len(raw) > MAX_INTERESTS or not all(isinstance(x, str) for x in raw):
            return err(400, "bad_request")
        slugs = [interest_catalog.get(x) for x in raw]
        if None in slugs:
            return err(400, "unknown_interest", unknown=[x for x, s in zip(raw, slugs) if s is None])
        slugs = list(dict.fromkeys(slugs))
        db.set_interests(account["id"], slugs)
        return {"interests": slugs}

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
        return recommend(db.get_likes(account["id"]), set(db.get_saved(account["id"])),
                         db.get_topics(account["id"]), limit, cursor, parse_sv(request.query_params.get("sv")),
                         db.get_interests(account["id"]), i18n.parse_lang(request.query_params.get("lang")))

    @app.post("/v1/recommend")
    async def recommend_anonymous(request: Request):
        """For you without an account: the app sends what it liked and saw. Nothing is stored (only a rate counter)."""
        body = await json_body(request)
        if body is None:
            return err(400, "bad_request")
        liked, seen, topics = body.get("liked", []), body.get("seen", []), body.get("topics", [])
        limit, cursor, sv = body.get("limit", 10), body.get("cursor", 0), body.get("sv", 0)
        slugs = body.get("interests", [])
        slugs = [interest_catalog.get(x) for x in slugs] if isinstance(slugs, list) and len(slugs) <= MAX_INTERESTS else None
        lists_ok = all(isinstance(x, list) and all(isinstance(i, str) and PAPER_ID_RE.match(i) for i in x)
                       for x in (liked, seen)) and isinstance(topics, list) and all(t in TRACKS for t in topics)
        ints_ok = all(isinstance(n, int) and not isinstance(n, bool) for n in (limit, cursor, sv))
        if not (lists_ok and ints_ok and slugs is not None and None not in slugs):
            return err(400, "bad_request")
        if len(liked) > MAX_LIKED or len(seen) > MAX_SEEN:
            return err(400, "too_many")
        if not db.hit(f"rec:{sha256(client_ip(request, cfg.edge_secret))}", cfg.recommend_per_ip_minute, 60, clock()):
            return err(429, "rate_limited", retry_after=60)
        now = clock()
        return recommend([(p, now) for p in liked], set(seen), topics, max(1, min(limit, MAX_RECOMMEND)), max(0, cursor),
                         max(0, sv), list(dict.fromkeys(slugs)), i18n.parse_lang(body.get("lang")))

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
        # the app's language words the daily push; every app call carries it as ?lang= (a body field also works)
        lang = i18n.parse_lang(body.get("lang") or request.query_params.get("lang"))
        db.upsert_device(account["id"], token, platform, tz, lang)
        return {"ok": True}

    @app.delete("/v1/me/devices/{token:path}")
    def device_delete(token: str, request: Request):
        account, bad = authed(request)
        if bad:
            return bad
        db.delete_device(account["id"], token)  # idempotent: unknown token is fine
        return {"ok": True}

    return app
