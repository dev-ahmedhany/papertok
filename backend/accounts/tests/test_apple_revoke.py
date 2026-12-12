"""Sign in with Apple token revocation on account deletion, against a fake Apple (httpx MockTransport)."""
import sqlite3
from urllib.parse import parse_qs

import httpx
import jwt
import pytest
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi.testclient import TestClient

from backend.accounts.app import Config, create_app
from backend.accounts.apple_revoke import AppleAuth
from backend.accounts.tests.conftest import APPLE_AUD, apple_claims, bearer

KEY = ec.generate_private_key(ec.SECP256R1())
PEM = KEY.private_bytes(serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()).decode()
SERVICES = "com.zadcode.paperreels.web"


class FakeApple:
    def __init__(self):
        self.calls, self.token_status, self.revoke_status = [], 200, 200
        self.client = httpx.Client(transport=httpx.MockTransport(self.handle))

    def handle(self, request):
        form = {k: v[0] for k, v in parse_qs(request.content.decode()).items()}
        self.calls.append((request.url.path, form))
        if request.url.path == "/auth/token":
            if self.token_status != 200:
                return httpx.Response(self.token_status, json={"error": "invalid_grant"})
            return httpx.Response(200, json={"refresh_token": "r-" + form["code"], "access_token": "a", "id_token": "i"})
        return httpx.Response(self.revoke_status, json={})

    def paths(self):
        return [p for p, _ in self.calls]


def build(env, tmp_path, fake, data_key="long-random-data-key", configured=True, **cfg):
    auth = AppleAuth("TEAM123456", "KEYID12345", PEM, data_key, http=fake.client, base="https://apple.test") if configured else None
    config = Config(data_dir=tmp_path / "x", google_client_ids=[], apple_audiences=[APPLE_AUD], apple_services_id=SERVICES,
                    papers_db=env.cfg.papers_db, **cfg)
    app = create_app(config, mailer=env.mailer, google_keys=env.google, apple_keys=env.apple, apple_auth=auth or False,
                     embedder=env.embedder, reel_source=env.reels, clock=env.clock)
    return TestClient(app, client=("203.0.113.9", 1)), config


def sign_in(c, env, code="auth-code-1", aud=APPLE_AUD, **extra):
    r = c.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims(aud=aud)),
                                       **({"authorization_code": code} if code else {}), **extra})
    assert r.status_code == 200, r.text
    return r.json()


def test_client_secret_is_an_es256_jwt_for_the_right_client(env, tmp_path):
    fake = FakeApple()
    auth = AppleAuth("TEAM123456", "KEYID12345", PEM, "k", http=fake.client, base="https://apple.test", clock=lambda: 1_000_000)
    token = auth.client_secret(APPLE_AUD)
    assert jwt.get_unverified_header(token) == {"alg": "ES256", "kid": "KEYID12345", "typ": "JWT"}
    claims = jwt.decode(token, KEY.public_key(), algorithms=["ES256"], audience="https://appleid.apple.com",
                        options={"verify_exp": False})
    assert claims["iss"] == "TEAM123456" and claims["sub"] == APPLE_AUD and 0 < claims["exp"] - claims["iat"] <= 600


def test_sign_in_stores_the_token_encrypted_and_deletion_revokes_it(env, tmp_path):
    fake = FakeApple()
    c, cfg = build(env, tmp_path, fake)
    s = sign_in(c, env)
    assert fake.paths() == ["/auth/token"]
    form = fake.calls[0][1]
    assert form["code"] == "auth-code-1" and form["grant_type"] == "authorization_code" and form["client_id"] == APPLE_AUD
    assert jwt.decode(form["client_secret"], KEY.public_key(), algorithms=["ES256"], audience="https://appleid.apple.com",
                      options={"verify_exp": False})["sub"] == APPLE_AUD
    raw = (cfg.data_dir / "accounts.db").read_bytes() + b"".join(p.read_bytes() for p in cfg.data_dir.glob("accounts.db-*"))
    assert b"r-auth-code-1" not in raw                                   # encrypted at rest
    row = sqlite3.connect(cfg.data_dir / "accounts.db").execute("SELECT client_id, token_enc FROM apple_tokens").fetchone()
    assert row[0] == APPLE_AUD and row[1] and "r-auth-code-1" not in row[1]

    assert c.delete("/v1/me", headers=bearer(s["token"])).json() == {"ok": True, "deleted": True}
    assert fake.paths() == ["/auth/token", "/auth/revoke"]
    rev = fake.calls[1][1]
    assert rev["token"] == "r-auth-code-1" and rev["client_id"] == APPLE_AUD and rev["token_type_hint"] == "refresh_token"
    assert sqlite3.connect(cfg.data_dir / "accounts.db").execute("SELECT COUNT(*) FROM apple_tokens").fetchone()[0] == 0


def test_the_services_id_audience_is_used_for_web_and_android_codes(env, tmp_path):
    fake = FakeApple()
    c, _ = build(env, tmp_path, fake)
    s = sign_in(c, env, aud=SERVICES)
    c.delete("/v1/me", headers=bearer(s["token"]))
    assert [f["client_id"] for _, f in fake.calls] == [SERVICES, SERVICES]


def test_no_code_no_data_key_or_no_config_means_nothing_is_exchanged_and_everything_still_works(env, tmp_path):
    for kw, code in (({}, None), ({"data_key": ""}, "c"), ({"configured": False}, "c")):
        fake = FakeApple()
        c, _ = build(env, tmp_path / str(kw), fake, **kw)
        s = sign_in(c, env, code=code)
        assert fake.calls == []
        assert c.delete("/v1/me", headers=bearer(s["token"])).status_code == 200
        assert fake.calls == []


def test_apple_failures_never_fail_sign_in_or_deletion(env, tmp_path):
    fake = FakeApple()
    fake.token_status = 400
    c, _ = build(env, tmp_path, fake)
    s = sign_in(c, env)                                                   # exchange refused: sign-in is fine, nothing stored
    assert c.delete("/v1/me", headers=bearer(s["token"])).status_code == 200
    assert fake.paths() == ["/auth/token"]                                # nothing to revoke

    fake2 = FakeApple()
    c2, _ = build(env, tmp_path / "b", fake2)
    s2 = sign_in(c2, env)
    fake2.revoke_status = 500                                             # Apple down when the user deletes
    assert c2.delete("/v1/me", headers=bearer(s2["token"])).json()["deleted"] is True
    assert c2.get("/v1/me", headers=bearer(s2["token"])).status_code == 401

    boom = httpx.Client(transport=httpx.MockTransport(lambda r: (_ for _ in ()).throw(httpx.ConnectError("down"))))
    auth = AppleAuth("T", "K", PEM, "k", http=boom, base="https://apple.test")
    assert auth.exchange("c", APPLE_AUD) is None and auth.revoke("t", APPLE_AUD) is False


def test_a_changed_data_key_skips_revocation_but_still_deletes(env, tmp_path):
    fake = FakeApple()
    c, cfg = build(env, tmp_path, fake)
    s = sign_in(c, env)
    c2, _ = build(env, tmp_path, fake, data_key="a-different-key")        # same db, new key: the blob cannot be read
    assert c2.delete("/v1/me", headers=bearer(s["token"])).status_code == 200
    assert fake.paths() == ["/auth/token"]


def test_bad_authorization_code_values_are_ignored(env, tmp_path):
    fake = FakeApple()
    c, _ = build(env, tmp_path, fake)
    for code in ("", 5, ["x"], "x" * 5000):
        sign_in(c, env, code=None, authorization_code=code)
    assert fake.calls == []


def test_from_env_needs_all_three_settings(tmp_path, monkeypatch):
    p = tmp_path / "AuthKey.p8"
    p.write_text(PEM)
    for k in ("APPLE_TEAM_ID", "APPLE_SIGNIN_KEY_ID", "APPLE_SIGNIN_KEY_P8", "PAPERTOK_DATA_KEY"):
        monkeypatch.delenv(k, raising=False)
    assert AppleAuth.from_env() is None
    monkeypatch.setenv("APPLE_TEAM_ID", "T")
    monkeypatch.setenv("APPLE_SIGNIN_KEY_ID", "K")
    assert AppleAuth.from_env() is None
    monkeypatch.setenv("APPLE_SIGNIN_KEY_P8", str(tmp_path / "missing.p8"))
    assert AppleAuth.from_env() is None                                   # unreadable path: off, no crash
    monkeypatch.setenv("APPLE_SIGNIN_KEY_P8", str(p))
    a = AppleAuth.from_env()
    assert a is not None and not a.can_store                              # no data key: nothing is stored
    monkeypatch.setenv("PAPERTOK_DATA_KEY", "k")
    assert AppleAuth.from_env().can_store
