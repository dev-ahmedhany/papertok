import sqlite3
import time

from backend.accounts import db as dbm
from backend.accounts.db import sha256
from backend.accounts.tests.conftest import (APPLE_AUD, GOOGLE_AUD, Keys, apple_claims, bearer, email_login,
                                             google_claims)


# ---- email one-time code -------------------------------------------------------------------------
def test_email_flow_returns_session(env):
    s = email_login(env)
    assert s["token"].startswith("pr_") and s["account"]["email"] == "ada@example.com"
    assert len(env.mailer.last_code) == 6 and env.mailer.last_code.isdigit()
    me = env.client.get("/v1/me", headers=bearer(s["token"])).json()
    assert me["email"] == "ada@example.com" and me["providers"] == ["email"]


def test_only_hash_of_token_and_code_stored(env, tmp_path):
    s = email_login(env)
    con = sqlite3.connect(tmp_path / "accounts.db")
    raw = (tmp_path / "accounts.db").read_bytes() + ((tmp_path / "accounts.db-wal").read_bytes()
                                                    if (tmp_path / "accounts.db-wal").exists() else b"")
    assert s["token"].encode() not in raw
    assert con.execute("SELECT token_hash FROM sessions").fetchone()[0] == sha256(s["token"])
    expires = con.execute("SELECT expires_at FROM sessions").fetchone()[0]
    assert abs(expires - (time.time() + 180 * 86400)) < 60 and s["expires_at"] == expires


def test_bad_email_and_no_mailer(env):
    assert env.client.post("/v1/auth/email/start", json={"email": "nope"}).status_code == 400
    assert env.client.post("/v1/auth/email/start", content=b"x").status_code == 400
    from fastapi.testclient import TestClient
    from backend.accounts.app import create_app
    app = create_app(env.cfg, mailer=None, google_keys=env.google, apple_keys=env.apple)
    import os
    if not os.environ.get("ZEPTOMAIL_TOKEN"):
        r = TestClient(app).post("/v1/auth/email/start", json={"email": "a@b.co"})
        assert r.status_code == 503 and r.json() == {"error": "mail_not_configured"}


def test_wrong_code_five_tries_then_locked_even_for_right_code(env):
    c = env.client
    c.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    right = env.mailer.last_code
    wrong = "000000" if right != "000000" else "111111"
    codes = [c.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": wrong}).status_code
             for _ in range(5)]
    assert codes == [400] * 5
    r = c.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": right})
    assert r.status_code == 429 and r.json() == {"error": "too_many_tries"}


def test_code_single_use_and_expires(env):
    c = env.client
    c.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    code = env.mailer.last_code
    assert c.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": code}).status_code == 200
    assert c.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": code}).status_code == 400
    # expiry: ask for a new code, then move its expiry into the past
    c.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    code = env.mailer.last_code
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    con.execute("UPDATE email_codes SET expires_at=?", (int(time.time()) - 1,)); con.commit()
    r = c.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": code})
    assert r.status_code == 400 and r.json() == {"error": "expired"}


def test_new_code_replaces_old_and_resets_tries(env):
    c = env.client
    c.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    first = env.mailer.last_code
    c.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    second = env.mailer.last_code
    if first != second:
        assert c.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": first}).status_code == 400
    assert c.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": second}).status_code == 200


def test_limit_3_codes_per_email_per_hour(env):
    codes = [env.client.post("/v1/auth/email/start", json={"email": "ada@example.com"}).status_code for _ in range(4)]
    assert codes == [200, 200, 200, 429]
    assert env.client.post("/v1/auth/email/start", json={"email": "bob@example.com"}).status_code == 200


def test_limit_20_codes_per_ip_per_hour(env):
    codes = [env.client.post("/v1/auth/email/start", json={"email": f"user{i}@example.com"}).status_code
             for i in range(21)]
    assert codes == [200] * 20 + [429]


def test_ip_limit_uses_x_client_ip_only_with_edge_secret(env):
    from fastapi.testclient import TestClient
    from backend.accounts.app import Config, create_app
    cfg = Config(data_dir=env.cfg.data_dir / "x", google_client_ids=[GOOGLE_AUD], apple_audiences=[APPLE_AUD],
                 edge_secret="s3", codes_per_ip_hour=2)
    c = TestClient(create_app(cfg, mailer=env.mailer, google_keys=env.google, apple_keys=env.apple))
    go = lambda i, h: c.post("/v1/auth/email/start", json={"email": f"u{i}@example.com"}, headers=h).status_code
    cf = {"X-Forwarded-For": "172.64.0.1", "X-Edge-Secret": "s3"}
    assert [go(0, {**cf, "X-Client-IP": "1.1.1.1"}), go(1, {**cf, "X-Client-IP": "1.1.1.1"}),
            go(2, {**cf, "X-Client-IP": "1.1.1.1"})] == [200, 200, 429]
    assert go(3, {**cf, "X-Client-IP": "2.2.2.2"}) == 200               # different visitor
    spoof = {"X-Forwarded-For": "9.9.9.9", "X-Client-IP": "7.7.7.7"}     # no secret: refused, spoofed IPs never count
    assert [go(4, spoof), go(5, {**spoof, "X-Client-IP": "8.8.8.8"}), go(6, {**spoof, "X-Edge-Secret": "nope"})] == [403, 403, 403]


def test_mail_failure_is_502_and_not_leaked(env):
    env.mailer.fail = True
    r = env.client.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    assert r.status_code == 502 and r.json() == {"error": "mail_failed"}


# ---- Google ----------------------------------------------------------------------------------------
def test_google_ok(env):
    r = env.client.post("/v1/auth/google", json={"id_token": env.google.token(google_claims())})
    assert r.status_code == 200 and r.json()["account"]["email"] == "ada@example.com"
    assert r.json()["account"]["name"] == "Ada L" and r.json()["token"].startswith("pr_")


def test_google_accepts_other_configured_audience_and_issuer_form(env):
    t = env.google.token(google_claims(aud="android.apps.googleusercontent.com", iss="accounts.google.com"))
    assert env.client.post("/v1/auth/google", json={"id_token": t}).status_code == 200


def test_google_rejections(env):
    post = lambda t: env.client.post("/v1/auth/google", json={"id_token": t})
    other = Keys("g1")  # same kid, different key => bad signature
    bad = {
        "wrong aud": env.google.token(google_claims(aud="evil.apps.googleusercontent.com")),
        "wrong iss": env.google.token(google_claims(iss="https://evil.example.com")),
        "expired": env.google.token(google_claims(exp=int(time.time()) - 3600, iat=int(time.time()) - 7200)),
        "unverified email": env.google.token(google_claims(email_verified=False)),
        "no email": env.google.token({k: v for k, v in google_claims().items() if k != "email"}),
        "bad signature": other.token(google_claims()),
        "unknown kid": env.google.token(google_claims(), kid="zzz"),
        "garbage": "not.a.jwt",
    }
    for label, token in bad.items():
        r = post(token)
        assert r.status_code == 401 and r.json() == {"error": "bad_token"}, label
    assert post("").status_code == 400


def test_google_alg_none_rejected(env):
    import jwt
    none_tok = jwt.encode(google_claims(iat=int(time.time()), exp=int(time.time()) + 600), None,
                          algorithm="none", headers={"kid": "g1"})
    assert env.client.post("/v1/auth/google", json={"id_token": none_tok}).status_code == 401


def test_google_not_configured(env):
    from fastapi.testclient import TestClient
    from backend.accounts.app import Config, create_app
    cfg = Config(data_dir=env.cfg.data_dir / "y", google_client_ids=[], apple_audiences=[])
    c = TestClient(create_app(cfg, mailer=env.mailer, google_keys=env.google, apple_keys=env.apple))
    assert c.post("/v1/auth/google", json={"id_token": "x"}).status_code == 503
    assert c.post("/v1/auth/apple", json={"identity_token": "x"}).status_code == 503


# ---- Apple -----------------------------------------------------------------------------------------
def test_apple_ok_with_string_email_verified_and_name(env):
    r = env.client.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims()), "name": "Ada Lovelace"})
    assert r.status_code == 200 and r.json()["account"]["name"] == "Ada Lovelace"


def test_apple_rejections(env):
    post = lambda t: env.client.post("/v1/auth/apple", json={"identity_token": t})
    for label, token in {
        "wrong aud": env.apple.token(apple_claims(aud="com.evil.app")),
        "wrong iss": env.apple.token(apple_claims(iss="https://accounts.google.com")),
        "expired": env.apple.token(apple_claims(exp=int(time.time()) - 3600, iat=int(time.time()) - 7200)),
        "unverified": env.apple.token(apple_claims(email_verified="false")),
        "bad signature": Keys("a1").token(apple_claims()),
    }.items():
        assert post(token).status_code == 401, label


def test_apple_private_relay_email(env):
    relay = "xyz123@privaterelay.appleid.com"
    t = env.apple.token(apple_claims(email=relay, is_private_email="true", sub="a-relay"))
    s = env.client.post("/v1/auth/apple", json={"identity_token": t}).json()
    assert s["account"]["email"] == relay
    me = env.client.get("/v1/me", headers=bearer(s["token"])).json()
    assert me["private_relay_email"] is True and me["providers"] == ["apple"]


def test_apple_later_sign_in_without_email_matches_by_subject(env):
    first = env.client.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims())}).json()
    no_email = {k: v for k, v in apple_claims().items() if k not in ("email", "email_verified")}
    again = env.client.post("/v1/auth/apple", json={"identity_token": env.apple.token(no_email)})
    assert again.status_code == 200 and again.json()["account"]["id"] == first["account"]["id"]


def test_apple_new_user_without_email_is_refused(env):
    t = env.apple.token({k: v for k, v in apple_claims(sub="new-user").items() if k not in ("email", "email_verified")})
    r = env.client.post("/v1/auth/apple", json={"identity_token": t})
    assert r.status_code == 400 and r.json() == {"error": "no_email"}


# ---- one person, one account ---------------------------------------------------------------------
def test_same_email_via_google_apple_and_email_is_one_account(env):
    g = env.client.post("/v1/auth/google", json={"id_token": env.google.token(google_claims(email="Ada@Example.com"))}).json()
    a = env.client.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims())}).json()
    e = email_login(env, "ada@example.com")
    assert g["account"]["id"] == a["account"]["id"] == e["account"]["id"]
    assert g["token"] != a["token"] != e["token"]            # separate sessions, same account
    me = env.client.get("/v1/me", headers=bearer(e["token"])).json()
    assert me["providers"] == ["apple", "email", "google"]


def test_different_emails_are_different_accounts(env):
    a = email_login(env, "ada@example.com")
    b = email_login(env, "bob@example.com")
    assert a["account"]["id"] != b["account"]["id"]


# ---- sessions ------------------------------------------------------------------------------------
def test_session_required_and_expiry(env, session):
    c = env.client
    for h in ({}, bearer("pr_nope"), bearer("garbage"), {"Authorization": "Basic x"}):
        r = c.get("/v1/me", headers=h)
        assert r.status_code == 401 and r.json() == {"error": "bad_session"}
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    con.execute("UPDATE sessions SET expires_at=?", (int(time.time()) - 1,)); con.commit()
    assert c.get("/v1/me", headers=bearer(session["token"])).status_code == 401
