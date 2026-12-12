import json
import sqlite3
import time
import zlib
from datetime import datetime, timezone

import jwt
import numpy as np
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from fastapi.testclient import TestClient

from backend.accounts.app import Config, create_app

GOOGLE_AUD, APPLE_AUD = "web-client.apps.googleusercontent.com", "com.zadcode.paperreels"


class FakeMailer:
    def __init__(self):
        self.sent = []          # (to, code)
        self.fail = False

    def send_code(self, to, code):
        if self.fail:
            raise RuntimeError("smtp down")
        self.sent.append((to, code))

    @property
    def last_code(self):
        return self.sent[-1][1]


NOW = datetime(2026, 12, 10, 12, 0, tzinfo=timezone.utc).timestamp()


class FakeEmbedder:
    """Bag-of-words hashed into 256 dims: texts sharing words are similar. No model needed."""
    model = "fake-bow"

    def __init__(self):
        self.calls = 0   # number of papers embedded, to prove vectors are stored and reused

    def embed(self, texts):
        out = np.zeros((len(texts), 256), dtype=np.float32)
        for i, t in enumerate(texts):
            self.calls += 1
            for w in t.lower().replace(".", " ").split():
                out[i, zlib.crc32(w.encode()) % 256] += 1.0
        return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-9)


class FakeReels:
    """Stands in for the public API: {paper_id: reel}. Unknown ids -> None (404)."""
    def __init__(self):
        self.reels, self.asked, self.svs = {}, [], []

    def get(self, paper_id, sv=0):
        self.asked.append(paper_id)
        self.svs.append(sv)
        return self.reels.get(paper_id)


class Clock:
    def __init__(self, t=NOW):
        self.t = t

    def __call__(self):
        return self.t


class Keys:
    """A locally generated RSA key standing in for Google's / Apple's JWKS."""
    def __init__(self, kid="k1"):
        self.kid = kid
        self.private = rsa.generate_private_key(public_exponent=65537, key_size=2048)

    def signing_key(self, token):
        header = jwt.get_unverified_header(token)
        if header.get("kid") != self.kid:
            raise jwt.PyJWTError("unknown kid")
        return self.private.public_key()

    def token(self, claims, kid=None, key=None, alg="RS256"):
        now = int(time.time())
        payload = {"iat": now, "exp": now + 600, **claims}
        return jwt.encode(payload, key or self.private, algorithm=alg, headers={"kid": kid or self.kid})


def google_claims(**kw):
    return {"iss": "https://accounts.google.com", "aud": GOOGLE_AUD, "sub": "g-123",
            "email": "ada@example.com", "email_verified": True, "name": "Ada L", **kw}


def apple_claims(**kw):
    return {"iss": "https://appleid.apple.com", "aud": APPLE_AUD, "sub": "a-456",
            "email": "ada@example.com", "email_verified": "true", **kw}


@pytest.fixture
def env(tmp_path):
    class E: pass
    e = E()
    e.mailer, e.google, e.apple = FakeMailer(), Keys("g1"), Keys("a1")
    e.embedder, e.reels, e.clock = FakeEmbedder(), FakeReels(), Clock()
    e.cfg = Config(data_dir=tmp_path, google_client_ids=[GOOGLE_AUD, "android.apps.googleusercontent.com"],
                   apple_audiences=[APPLE_AUD], papers_db=tmp_path / "papers" / "papertok.db")
    e.app = create_app(e.cfg, mailer=e.mailer, google_keys=e.google, apple_keys=e.apple,
                       embedder=e.embedder, reel_source=e.reels, clock=e.clock)
    e.client = TestClient(e.app, client=("203.0.113.5", 4000))
    return e


@pytest.fixture
def client(env):
    return env.client


def bearer(token):
    return {"Authorization": f"Bearer {token}"}


def email_login(env, email="ada@example.com"):
    assert env.client.post("/v1/auth/email/start", json={"email": email}).status_code == 200
    r = env.client.post("/v1/auth/email/verify", json={"email": email, "code": env.mailer.last_code})
    assert r.status_code == 200, r.text
    return r.json()


@pytest.fixture
def session(env):
    return email_login(env)


PAPERS_SCHEMA = """
CREATE TABLE papers (id TEXT PRIMARY KEY, title TEXT, authors TEXT, abstract TEXT, primary_category TEXT,
  categories TEXT, track TEXT, published TEXT, hf_upvotes INTEGER, fetched_at TEXT);
CREATE TABLE feed_entries (feed TEXT, paper_id TEXT, rank INTEGER, fetched_at TEXT, PRIMARY KEY (feed, paper_id));
"""


class PapersFixture:
    """Builds a papers db + reel files like the ingest/reel agents would."""
    def __init__(self, env):
        self.env, self.path = env, env.cfg.papers_db
        self.path.parent.mkdir(parents=True, exist_ok=True)
        (self.path.parent / "reels").mkdir(exist_ok=True)
        con = sqlite3.connect(self.path)
        con.executescript(PAPERS_SCHEMA)
        con.close()

    def add(self, pid, track, text, days_old=1, hot=None, trending=None, reel=True):
        published = datetime.fromtimestamp(NOW - days_old * 86400, timezone.utc).strftime("%Y-%m-%d")
        con = sqlite3.connect(self.path)
        con.execute("INSERT INTO papers VALUES (?,?,?,?,?,?,?,?,?,?)",
                    (pid, text.split(".")[0], "[]", text, "x", "[]", track, published, None, "now"))
        for feed, rank in (("hot", hot), ("trending", trending)):
            if rank is not None:
                con.execute("INSERT INTO feed_entries VALUES (?,?,?,?)", (feed, pid, rank, "now"))
        con.commit()
        con.close()
        if reel:
            (self.path.parent / "reels" / f"{pid}.json").write_text("{}")
            self.env.reels.reels[pid] = {"schema": 1, "paper_id": pid, "track": track, "title": text.split(".")[0],
                                         "scenes": [{"type": "hook", "text": "h", "ms": 3500, "audio": f"audio/{pid}/0.mp3",
                                                     "audio_ms": 3100}]}


@pytest.fixture
def papers(env):
    return PapersFixture(env)
