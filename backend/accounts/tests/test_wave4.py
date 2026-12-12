"""Wave 4: providers, Apple web/Android callback, recommendations without an account, not-configured errors."""
from fastapi.testclient import TestClient

from backend.accounts.app import Config, create_app
from backend.accounts.tests.conftest import APPLE_AUD, GOOGLE_AUD, apple_claims
from backend.accounts.tests.test_foryou import LLM, LLM2, ROBOT, ROBOT2, SEC, ids

SERVICES = "com.zadcode.paperreels.web"
FORM = "state=abc&code=c123&id_token=aaa.bbb.ccc&user=%7B%22name%22%3A%22Ada%22%7D"


def make(env, tmp_path, mailer=True, **cfg_kw):
    base = dict(data_dir=tmp_path / "x", google_client_ids=[], apple_audiences=[], papers_db=env.cfg.papers_db)
    cfg = Config(**{**base, **cfg_kw})
    app = create_app(cfg, mailer=env.mailer if mailer else None, google_keys=env.google, apple_keys=env.apple,
                     embedder=env.embedder, reel_source=env.reels, clock=env.clock)
    return TestClient(app, client=("203.0.113.9", 1))


# ---- providers --------------------------------------------------------------------------------------
def test_providers_all_on(env):
    r = env.client.get("/v1/auth/providers")
    assert r.status_code == 200 and r.headers["cache-control"] == "public, max-age=60"
    assert r.headers["access-control-allow-origin"] == "*"
    assert r.json() == {"email": True, "google": True, "apple_native": True, "apple_web": False}


def test_providers_follow_the_configuration(env, tmp_path):
    c = make(env, tmp_path, mailer=False)
    assert c.get("/v1/auth/providers").json() == {"email": False, "google": False, "apple_native": False, "apple_web": False}
    c = make(env, tmp_path, apple_audiences=["something.else"], apple_services_id=SERVICES)
    assert c.get("/v1/auth/providers").json() == {"email": True, "google": False, "apple_native": False, "apple_web": True}


def test_other_responses_stay_no_store(env, session):
    assert env.client.get("/v1/me", headers={"Authorization": f"Bearer {session['token']}"}).headers["cache-control"] == "no-store"


# ---- not configured -> clear codes ---------------------------------------------------------------------
def test_not_configured_error_codes(env, tmp_path):
    c = make(env, tmp_path, mailer=False)
    r = c.post("/v1/auth/email/start", json={"email": "ada@example.com"})
    assert (r.status_code, r.json()) == (503, {"error": "mail_not_configured"})
    r = c.post("/v1/auth/google", json={"id_token": "x"})
    assert (r.status_code, r.json()) == (503, {"error": "google_not_configured"})
    r = c.post("/v1/auth/apple", json={"identity_token": "x"})
    assert (r.status_code, r.json()) == (503, {"error": "apple_not_configured"})


# ---- Apple with a services id --------------------------------------------------------------------------
def test_apple_token_for_services_id_is_accepted_and_merges(env, tmp_path):
    c = make(env, tmp_path, apple_audiences=[APPLE_AUD], apple_services_id=SERVICES)
    for aud in (SERVICES, APPLE_AUD):
        r = c.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims(aud=aud))})
        assert r.status_code == 200, r.text
    assert c.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims(aud="evil.app"))}).status_code == 401


def test_services_id_alone_is_enough_to_enable_apple(env, tmp_path):
    c = make(env, tmp_path, apple_services_id=SERVICES)
    assert c.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims(aud=SERVICES))}).status_code == 200


def test_services_id_not_accepted_when_unset(env):
    r = env.client.post("/v1/auth/apple", json={"identity_token": env.apple.token(apple_claims(aud=SERVICES))})
    assert r.status_code == 401


# ---- Apple callback --------------------------------------------------------------------------------------
def post_form(c, body):
    return c.post("/v1/auth/apple/callback", content=body, headers={"content-type": "application/x-www-form-urlencoded"},
                  follow_redirects=False)


def test_callback_is_404_while_services_id_empty(env):
    r = post_form(env.client, FORM)
    assert (r.status_code, r.json()) == (404, {"error": "not_found"})


def test_callback_android_redirects_to_intent(env, tmp_path):
    c = make(env, tmp_path, apple_services_id=SERVICES)
    r = post_form(c, FORM)
    assert r.status_code == 303
    assert r.headers["location"] == f"intent://callback?{FORM}#Intent;package=com.zadcode.paperreels;scheme=signinwithapple;end"


def test_callback_web_redirects_back_to_the_app(env, tmp_path):
    c = make(env, tmp_path, apple_services_id=SERVICES, apple_web_return_url="https://app.example.com/signin")
    r = post_form(c, FORM.replace("state=abc", "state=web-xyz"))
    assert r.status_code == 303
    assert r.headers["location"].startswith("https://app.example.com/signin#state=web-xyz&code=c123")
    c = make(env, tmp_path, apple_services_id=SERVICES)      # web without a return url: clear error, not a bad redirect
    assert post_form(c, "state=web1").json() == {"error": "apple_not_configured"}


def test_callback_rejects_bodies_that_could_break_out_of_the_url(env, tmp_path):
    c = make(env, tmp_path, apple_services_id=SERVICES)
    for bad in ("a=1#Intent;package=evil;end", "a=1;scheme=x", "a=<b>", "a=1 b"):
        assert post_form(c, bad).status_code == 400, bad
    assert post_form(c, "x" * 20000).status_code == 413          # over the 16 KB form cap


# ---- recommendations without an account --------------------------------------------------------------------
def rec(c, **body):
    return c.post("/v1/recommend", json=body)


def seed(papers):
    papers.add("2612.1", "robotics", ROBOT, hot=3)
    papers.add("2612.2", "robotics", ROBOT2, hot=4)
    papers.add("2612.3", "ai", LLM, hot=1)
    papers.add("2612.4", "ai", LLM2, hot=2)
    papers.add("2612.5", "security", SEC, hot=5)


def test_recommend_needs_no_account_and_taste_follows_likes(env, papers):
    seed(papers)
    r = rec(env.client, liked=["2612.1"], limit=10)
    assert r.status_code == 200
    got = ids(r)
    assert "2612.1" not in got and got[0] == "2612.2"            # the similar robotics paper first, liked one excluded
    assert r.json()["items"][0]["scenes"][0]["audio"] == "audio/2612.2/0.mp3"   # same reel json, audio included


def test_recommend_matches_signed_in_for_you(env, papers, session):
    seed(papers)
    h = {"Authorization": f"Bearer {session['token']}"}
    env.client.post("/v1/me/likes/2612.3", headers=h)
    signed = ids(env.client.get("/v1/me/for-you?limit=10", headers=h))
    assert ids(rec(env.client, liked=["2612.3"], limit=10)) == signed


def test_recommend_seen_are_excluded_and_paging_by_seen(env, papers):
    seed(papers)
    first = ids(rec(env.client, liked=["2612.3"], limit=2))
    assert len(first) == 2
    second = ids(rec(env.client, liked=["2612.3"], seen=first, limit=10))
    assert not set(first) & set(second) and "2612.3" not in second
    assert sorted(first + second + ["2612.3"]) == ["2612.1", "2612.2", "2612.3", "2612.4", "2612.5"]


def test_recommend_cold_start_uses_topics_then_trending(env, papers):
    papers.add("2612.1", "ai", LLM, trending=0)
    papers.add("2612.2", "security", SEC, trending=1)
    papers.add("2612.3", "robotics", ROBOT, trending=2)
    assert ids(rec(env.client, liked=[], topics=["robotics"])) == ["2612.3", "2612.1", "2612.2"]
    assert ids(rec(env.client)) == ["2612.1", "2612.2", "2612.3"]       # nothing given: trending


def test_recommend_limits_and_validation(env, papers):
    seed(papers)
    c = env.client
    assert len(ids(rec(c, limit=1))) == 1
    assert len(ids(rec(c, limit=1000))) == 5                            # clamped to 30, only 5 exist
    assert rec(c, liked=["x"] * 51).json() == {"error": "too_many"}
    assert rec(c, seen=["x"] * 301).json() == {"error": "too_many"}
    assert rec(c, liked=["x"] * 50, seen=["y"] * 300).status_code == 200
    for bad in ({"liked": "2612.1"}, {"liked": [1]}, {"liked": ["bad id!"]}, {"seen": [None]}, {"limit": "5"},
                {"limit": True}, {"topics": ["nonsense"]}):
        assert rec(c, **bad).status_code == 400, bad
    assert c.post("/v1/recommend", content="nope").status_code == 400


def test_recommend_limit_clamped_to_30(env, papers):
    for i in range(35):
        papers.add(f"2612.{i}", "ai", f"Paper number {i} about topic {i}.", trending=i)
    assert len(ids(rec(env.client, limit=500))) == 30


def test_recommend_rate_limited_per_client_ip_and_stores_nothing(env, papers):
    seed(papers)
    env.cfg.recommend_per_ip_minute = 3
    c = env.client
    assert [rec(c, liked=["2612.1"]).status_code for _ in range(4)] == [200, 200, 200, 429]
    assert rec(c).json() == {"error": "rate_limited", "retry_after": 60}
    env.clock.t += 61
    assert rec(c).status_code == 200                                    # window slides
    import sqlite3
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    assert con.execute("SELECT COUNT(*) FROM likes").fetchone()[0] == 0
    assert con.execute("SELECT COUNT(*) FROM accounts").fetchone()[0] == 0
    assert "2612.1" not in "".join(str(r) for r in con.execute("SELECT * FROM hits"))


def test_recommend_ip_comes_from_x_client_ip_only_with_the_edge_secret(env, papers):
    seed(papers)
    env.cfg.recommend_per_ip_minute = 1
    env.cfg.edge_secret = "s3cret"
    hdr = lambda ip, secret: {"x-client-ip": ip, "x-edge-secret": secret}
    assert env.client.post("/v1/recommend", json={}, headers=hdr("1.1.1.1", "s3cret")).status_code == 200
    assert env.client.post("/v1/recommend", json={}, headers=hdr("2.2.2.2", "s3cret")).status_code == 200  # other visitor
    assert env.client.post("/v1/recommend", json={}, headers=hdr("1.1.1.1", "s3cret")).status_code == 429
    # without the secret the header is ignored: all share the peer ip, so spoofing a fresh ip does not help
    assert env.client.post("/v1/recommend", json={}, headers=hdr("3.3.3.3", "wrong")).status_code == 200
    assert env.client.post("/v1/recommend", json={}, headers=hdr("4.4.4.4", "wrong")).status_code == 429


def test_rate_counter_rows_never_outlive_a_day(tmp_path):
    """Privacy: a stale `ip:` / `rec:` row of a bucket that is never hit again must still be purged."""
    from backend.accounts.db import Db
    db = Db(tmp_path / "accounts.db")
    assert db.hit("ip:203.0.113.9", 5, 3600, now=1000.0)
    assert db.hit("rec:abc", 5, 60, now=1000.0)
    assert db.hit("other", 5, 60, now=1000.0 + 90000)  # a different bucket, a day and a bit later
    import sqlite3
    rows = sqlite3.connect(tmp_path / "accounts.db").execute("SELECT k FROM hits").fetchall()
    assert rows == [("other",)]


    # without the secret the service refuses the call outright (it can not be reached around the Worker)
    assert env.client.post("/v1/recommend", json={}, headers=hdr("3.3.3.3", "wrong")).status_code == 403
    assert env.client.post("/v1/recommend", json={}, headers=hdr("4.4.4.4", "wrong")).status_code == 403
