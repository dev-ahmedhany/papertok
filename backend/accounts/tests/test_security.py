"""Security review tests: edge secret, body limits, rate limits, logout, Apple nonce/redirect, isolation, enumeration."""
import hashlib
import json
import sqlite3

from fastapi.testclient import TestClient

from backend.accounts.app import Config, create_app, is_local_direct, safe_return_url
from backend.accounts.tests.conftest import APPLE_AUD, GOOGLE_AUD, apple_claims, bearer, email_login, google_claims

SERVICES = "com.zadcode.paperreels.web"
SECRET = "edge-s3cret"
TOKEN_A = "fcm-token-of-account-a-0123456789"


def make(env, tmp_path, mailer=True, peer=("203.0.113.9", 1), **cfg_kw):
    base = dict(data_dir=tmp_path / "x", google_client_ids=[GOOGLE_AUD], apple_audiences=[APPLE_AUD],
                papers_db=env.cfg.papers_db)
    cfg = Config(**{**base, **cfg_kw})
    app = create_app(cfg, mailer=env.mailer if mailer else None, google_keys=env.google, apple_keys=env.apple,
                     embedder=env.embedder, reel_source=env.reels, clock=env.clock)
    return TestClient(app, client=peer)


# ---- the edge: the service can only be reached through the Worker -------------------------------------------------
def test_without_the_edge_secret_every_route_is_refused(env, tmp_path):
    c = make(env, tmp_path, edge_secret=SECRET)
    for method, path in (("get", "/v1/auth/providers"), ("post", "/v1/auth/email/start"), ("get", "/v1/me"),
                         ("delete", "/v1/me"), ("post", "/v1/recommend"), ("post", "/v1/auth/apple/callback"),
                         ("put", "/v1/me/saved"), ("options", "/v1/me")):
        r = getattr(c, method)(path)
        assert r.status_code == 403 and r.json() == {"error": "forbidden"}, (method, path)
        assert r.headers["access-control-allow-origin"] == "*"          # browsers can still read the refusal
    assert c.get("/v1/auth/providers", headers={"X-Edge-Secret": "wrong"}).status_code == 403
    assert c.get("/v1/auth/providers", headers={"X-Edge-Secret": SECRET}).status_code == 200


def test_x_forwarded_for_cannot_dodge_the_rate_limits(env, tmp_path):
    """Caddy-direct callers may write any X-Forwarded-For; with a secret configured it is never used (and refused)."""
    c = make(env, tmp_path, edge_secret=SECRET, codes_per_ip_hour=2)
    for i in range(5):
        r = c.post("/v1/auth/email/start", json={"email": f"u{i}@example.com"}, headers={"X-Forwarded-For": f"9.9.9.{i}"})
        assert r.status_code == 403


def test_x_client_ip_is_used_only_with_the_secret(env, tmp_path):
    c = make(env, tmp_path, edge_secret=SECRET, codes_per_ip_hour=1)
    ok = lambda ip, i: c.post("/v1/auth/email/start", json={"email": f"u{i}@example.com"},
                              headers={"X-Edge-Secret": SECRET, "X-Client-IP": ip, "X-Forwarded-For": "172.64.1.1"}).status_code
    assert [ok("1.1.1.1", 0), ok("1.1.1.1", 1), ok("2.2.2.2", 2)] == [200, 429, 200]


def test_local_direct_calls_pass_but_proxied_ones_do_not(env, tmp_path):
    c = make(env, tmp_path, edge_secret=SECRET, peer=("127.0.0.1", 5))
    assert c.get("/v1/auth/providers").status_code == 200                                  # an operator's curl
    assert c.get("/v1/auth/providers", headers={"X-Forwarded-For": "8.8.8.8"}).status_code == 403   # Caddy in between

    class Req:      # the helper itself
        def __init__(self, host, headers):
            self.client = type("C", (), {"host": host})()
            self.headers = headers
    assert is_local_direct(Req("127.0.0.1", {})) and is_local_direct(Req("::1", {}))
    assert not is_local_direct(Req("127.0.0.1", {"x-forwarded-for": "1.2.3.4"})) and not is_local_direct(Req("8.8.8.8", {}))


def test_no_cookies_are_ever_set(env, session):
    for r in (env.client.get("/v1/auth/providers"), env.client.get("/v1/me", headers=bearer(session["token"])),
              env.client.post("/v1/auth/email/start", json={"email": "ada@example.com"}),
              env.client.post("/v1/auth/google", json={"id_token": "x"}), env.client.get("/nope")):
        assert "set-cookie" not in r.headers and r.headers["access-control-allow-origin"] == "*"
        assert r.headers["x-content-type-options"] == "nosniff"


# ---- body size ----------------------------------------------------------------------------------------------------
def test_big_bodies_are_413_by_length_and_while_streaming(env, session):
    big = {"paper_ids": ["x"] * 20000}
    r = env.client.put("/v1/me/saved", json=big, headers=bearer(session["token"]))
    assert r.status_code == 413 and r.json() == {"error": "payload_too_large"}

    def chunks():
        for _ in range(100):
            yield b"a" * 1024                              # no Content-Length: 100 KB streamed
    r = env.client.post("/v1/recommend", content=chunks(), headers={"content-type": "application/json"})
    assert r.status_code == 413
    assert env.client.post("/v1/recommend", json={}).status_code == 200      # normal bodies still pass


# ---- sign-in rate limits ------------------------------------------------------------------------------------------
def test_sign_in_attempts_are_limited_per_ip(env, tmp_path):
    c = make(env, tmp_path, auth_per_ip_minute=3)
    codes = [c.post("/v1/auth/google", json={"id_token": "junk"}).status_code for _ in range(5)]
    assert codes == [401, 401, 401, 429, 429]
    assert c.post("/v1/auth/email/verify", json={"email": "a@example.com", "code": "123456"}).status_code == 429
    assert c.post("/v1/auth/apple", json={"identity_token": "junk"}).status_code == 429


# ---- sessions: logout and account deletion ------------------------------------------------------------------------
def test_logout_revokes_only_that_session(env):
    one, two = email_login(env), None
    env.clock.t += 1
    env.client.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    two = env.client.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": env.mailer.last_code}).json()
    assert one["account"]["id"] == two["account"]["id"] and one["token"] != two["token"]
    assert env.client.post("/v1/auth/logout", headers=bearer(one["token"])).json() == {"ok": True}
    assert env.client.get("/v1/me", headers=bearer(one["token"])).status_code == 401
    assert env.client.get("/v1/me", headers=bearer(two["token"])).status_code == 200
    assert env.client.post("/v1/auth/logout", headers=bearer(one["token"])).status_code == 401      # already gone
    assert env.client.post("/v1/auth/logout").status_code == 401


def test_deleting_the_account_kills_every_session(env):
    one = email_login(env)
    env.client.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    two = env.client.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": env.mailer.last_code}).json()
    assert env.client.delete("/v1/me", headers=bearer(one["token"])).status_code == 200
    for t in (one, two):
        assert env.client.get("/v1/me", headers=bearer(t["token"])).status_code == 401
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    assert con.execute("SELECT COUNT(*) FROM sessions").fetchone()[0] == 0


def test_session_token_shapes_that_must_never_work(env, session):
    c = env.client
    for h in ({"Authorization": "Bearer "}, {"Authorization": "Bearer pr_"}, {"Authorization": "pr_" + "a" * 43},
              {"Authorization": "Basic " + session["token"]}, {"Authorization": "Bearer " + session["token"][:-1]},
              {"Authorization": "Bearer ' OR 1=1 --"}, {"Authorization": f"Bearer {session['token']}x"}):
        assert c.get("/v1/me", headers=h).status_code == 401, h


# ---- email codes --------------------------------------------------------------------------------------------------
def test_codes_are_six_digits_and_unpredictable_looking(env):
    seen = set()
    for i in range(30):
        env.clock.t += 4000                                              # stay under the hourly limit
        env.cfg.codes_per_ip_hour = env.cfg.codes_per_email_hour = 10 ** 6
        assert env.client.post("/v1/auth/email/start", json={"email": f"u{i}@example.com"}).status_code == 200
        seen.add(env.mailer.last_code)
        assert len(env.mailer.last_code) == 6 and env.mailer.last_code.isdigit()
    assert len(seen) > 20


def test_no_account_enumeration_start_and_verify(env):
    email_login(env, "known@example.com")                                 # an account exists
    a = env.client.post("/v1/auth/email/start", json={"email": "known@example.com"})
    b = env.client.post("/v1/auth/email/start", json={"email": "never-seen@example.com"})
    assert (a.status_code, a.json()) == (b.status_code, b.json())
    # verifying with no code outstanding looks the same for known and unknown addresses
    x = env.client.post("/v1/auth/email/verify", json={"email": "other@example.com", "code": "000000"})
    y = env.client.post("/v1/auth/email/verify", json={"email": "known2@example.com", "code": "000000"})
    assert (x.status_code, x.json()) == (y.status_code, y.json()) == (400, {"error": "bad_code"})


def test_code_formats_that_must_be_rejected(env):
    env.client.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    for code in ("12345", "1234567", "12 456", "abcdef", 123456, None, ["123456"], {"a": 1}, "１２３４５６"):
        r = env.client.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": code})
        assert r.status_code == 400 and r.json() == {"error": "bad_request"}, code


def test_a_code_works_for_its_own_email_only(env):
    env.client.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    code = env.mailer.last_code
    assert env.client.post("/v1/auth/email/verify", json={"email": "eve@example.com", "code": code}).status_code == 400
    assert env.client.post("/v1/auth/email/verify", json={"email": "ada@example.com", "code": code}).status_code == 200


def test_email_case_and_whitespace_do_not_make_second_accounts(env):
    a = email_login(env, "Ada@Example.com")
    env.clock.t += 5000
    env.client.post("/v1/auth/email/start", json={"email": "  ada@example.com "})
    b = env.client.post("/v1/auth/email/verify", json={"email": "ADA@example.com", "code": env.mailer.last_code}).json()
    assert a["account"]["id"] == b["account"]["id"]


# ---- Google / Apple tokens ----------------------------------------------------------------------------------------
def test_google_token_checks_audience_issuer_expiry_algorithm_and_key(env):
    ok = lambda tok: env.client.post("/v1/auth/google", json={"id_token": tok}).status_code
    assert ok(env.google.token(google_claims())) == 200
    assert ok(env.google.token(google_claims(aud="someone-elses-client-id"))) == 401
    assert ok(env.google.token(google_claims(iss="https://evil.example.com"))) == 401
    assert ok(env.google.token(google_claims(exp=1))) == 401
    assert ok(env.google.token(google_claims(email_verified=False))) == 401
    import jwt as pyjwt
    raw = lambda claims: pyjwt.encode(claims, env.google.private, algorithm="RS256", headers={"kid": "g1"})
    now = int(__import__("time").time())
    assert ok(raw({**google_claims(), "iat": now})) == 401                                              # exp is required
    assert ok(raw({**{k: v for k, v in google_claims().items() if k != "aud"}, "iat": now, "exp": now + 99})) == 401
    assert ok(env.google.token(google_claims(), alg="HS256", key="shared-secret-of-at-least-32-bytes!!")) == 401
    assert ok(env.google.token(google_claims(), kid="unknown-kid")) == 401


def test_apple_nonce_is_checked_when_the_app_sends_one(env):
    nonce = "n-0123456789abcdef"
    sha = hashlib.sha256(nonce.encode()).hexdigest()
    go = lambda claims, **body: env.client.post("/v1/auth/apple", json={"identity_token": env.apple.token(claims), **body}).status_code
    assert go(apple_claims(nonce=sha), nonce=nonce) == 200                  # Apple got sha256(nonce)
    assert go(apple_claims(nonce=nonce), nonce=nonce) == 200                # or the raw nonce
    assert go(apple_claims(nonce="somebody-elses"), nonce=nonce) == 401     # replayed token from another login
    assert go(apple_claims(), nonce=nonce) == 401                           # token without any nonce
    assert go(apple_claims(nonce="whatever")) == 200                        # old apps send no nonce: unchanged
    assert go(apple_claims(), nonce="short") == 400 and go(apple_claims(), nonce=5) == 400


# ---- Apple web callback: redirects ---------------------------------------------------------------------------------
def post_form(c, body):
    return c.post("/v1/auth/apple/callback", content=body, headers={"content-type": "application/x-www-form-urlencoded"},
                  follow_redirects=False)


def test_callback_redirects_only_to_the_configured_https_url_or_our_intent(env, tmp_path):
    c = make(env, tmp_path, apple_services_id=SERVICES, apple_web_return_url="https://paperreels.zadcode.com/")
    r = post_form(c, "state=web123&id_token=abc.def&code=1")
    assert r.status_code == 303 and r.headers["location"] == "https://paperreels.zadcode.com/#state=web123&id_token=abc.def&code=1"
    for evil in ("state=web&x=//evil.example.com", "state=web%0d%0aSet-Cookie:x=1", "state=web&u=https://evil.example.com"):
        r = post_form(c, evil)
        loc = r.headers.get("location", "")
        assert r.status_code == 400 or (loc.startswith("https://paperreels.zadcode.com/#") and "\r" not in loc and "\n" not in loc)
    android = post_form(c, "state=abc&id_token=t").headers["location"]
    assert android.startswith("intent://callback?") and android.endswith("#Intent;package=com.zadcode.paperreels;scheme=signinwithapple;end")
    assert post_form(c, "state=abc&x=%0d%0a").status_code in (303, 400)
    assert "\r" not in post_form(c, "state=abc&x=%0d%0a").headers.get("location", "")


def test_a_return_url_that_is_not_plain_https_is_treated_as_unset(env, tmp_path):
    for bad in ("http://paperreels.zadcode.com/", "javascript:alert(1)", "https://x.example/#frag", "https://x.example/ a",
                "//evil.example.com", "https://x.example/\r\nSet-Cookie: a=b", "https://x.example/" + "a" * 400):
        assert safe_return_url(bad) == "", bad
    assert safe_return_url("https://paperreels.zadcode.com/") == "https://paperreels.zadcode.com/"
    c = make(env, tmp_path, apple_services_id=SERVICES, apple_web_return_url="http://paperreels.zadcode.com/")
    assert post_form(c, "state=web1&id_token=x").status_code == 503


# ---- authorization: a user touches only their own data --------------------------------------------------------------
def test_users_are_isolated_from_each_other(env):
    ada, bob = email_login(env, "ada@example.com"), email_login(env, "bob@example.com")
    ha, hb = bearer(ada["token"]), bearer(bob["token"])
    c = env.client
    c.put("/v1/me/saved", json={"paper_ids": ["2612.1"]}, headers=ha)
    c.post("/v1/me/likes/2612.2", headers=ha)
    c.put("/v1/me/topics", json={"tracks": ["ai"]}, headers=ha)
    c.post("/v1/me/devices", json={"fcm_token": TOKEN_A, "platform": "android", "tz": "Africa/Cairo"}, headers=ha)
    assert c.get("/v1/me/saved", headers=hb).json() == {"paper_ids": []}
    assert c.get("/v1/me/likes", headers=hb).json() == {"paper_ids": []}
    assert c.get("/v1/me/topics", headers=hb).json() == {"tracks": []}
    assert c.delete(f"/v1/me/devices/{TOKEN_A}", headers=hb).status_code == 200            # no-op for bob
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    assert con.execute("SELECT account_id FROM devices WHERE fcm_token=?", (TOKEN_A,)).fetchone()[0] == ada["account"]["id"]
    assert c.get("/v1/me", headers=hb).json()["id"] == bob["account"]["id"]
    for body in ({"account_id": ada["account"]["id"]}, {"id": ada["account"]["id"]}):      # ids in bodies are ignored
        c.put("/v1/me/saved", json={"paper_ids": ["b1"], **body}, headers=hb)
    assert c.get("/v1/me/saved", headers=ha).json() == {"paper_ids": ["2612.1"]}


def test_hostile_ids_and_values_never_reach_sql_or_500(env, session):
    h, c = bearer(session["token"]), env.client
    for pid in ("x'; DROP TABLE likes;--", "..%2f..%2fetc", "a" * 500, "%00", "é"):
        assert c.post(f"/v1/me/likes/{pid}", headers=h).status_code in (400, 404)
    for body in ([], "str", 5, None, {"paper_ids": "x"}, {"paper_ids": [1]}, {"paper_ids": [["x"]]}, {"paper_ids": [None]}):
        assert c.put("/v1/me/saved", json=body, headers=h).status_code == 400
    for body in ({"fcm_token": 5}, {"fcm_token": "x" * 30, "platform": "web", "tz": "UTC"},
                 {"fcm_token": "x" * 30, "platform": "ios", "tz": "../../etc/passwd"}, {"fcm_token": "x" * 30, "platform": "ios", "tz": 5}):
        assert c.post("/v1/me/devices", json=body, headers=h).status_code == 400
    assert c.get("/v1/me/likes", headers=h).status_code == 200            # the table is still there
