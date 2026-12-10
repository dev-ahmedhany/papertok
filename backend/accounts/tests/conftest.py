import time

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import rsa
from fastapi.testclient import TestClient

from backend.accounts.app import Config, create_app

GOOGLE_AUD, APPLE_AUD = "web-client.apps.googleusercontent.com", "dev.ahmedhany.paperreels"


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
    e.cfg = Config(data_dir=tmp_path, google_client_ids=[GOOGLE_AUD, "android.apps.googleusercontent.com"],
                   apple_audiences=[APPLE_AUD])
    e.app = create_app(e.cfg, mailer=e.mailer, google_keys=e.google, apple_keys=e.apple)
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
