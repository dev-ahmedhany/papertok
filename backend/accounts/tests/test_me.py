import sqlite3

from backend.accounts.tests.conftest import bearer, email_login

TOKEN_A = "fcm-token-aaaaaaaaaaaaaaaaaaaa"
TOKEN_B = "fcm-token-bbbbbbbbbbbbbbbbbbbb"


def tables(env):
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    return {t: con.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0]
            for t in ("accounts", "identities", "sessions", "saved", "devices", "email_codes")}


def test_delete_account_really_deletes(env, session):
    c, h = env.client, bearer(session["token"])
    other = email_login(env, "bob@example.com")                       # must survive
    c.put("/v1/me/saved", json={"paper_ids": ["2612.1", "2612.2"]}, headers=h)
    c.post("/v1/me/devices", json={"fcm_token": TOKEN_A, "platform": "android", "tz": "Africa/Cairo"}, headers=h)
    c.put("/v1/me/saved", json={"paper_ids": ["x1"]}, headers=bearer(other["token"]))
    assert c.delete("/v1/me", headers=h).json() == {"ok": True, "deleted": True}
    assert c.get("/v1/me", headers=h).status_code == 401                # session gone
    t = tables(env)
    assert t["accounts"] == 1 and t["sessions"] == 1 and t["devices"] == 0 and t["saved"] == 1 and t["identities"] == 1
    # the data file no longer contains the deleted person's email or papers
    raw = (env.cfg.data_dir / "accounts.db").read_bytes()
    wal = env.cfg.data_dir / "accounts.db-wal"
    raw += wal.read_bytes() if wal.exists() else b""
    assert b"ada@example.com" not in raw and b"2612.2" not in raw
    # signing in again with the same email starts from scratch
    again = email_login(env)
    assert again["account"]["id"] != session["account"]["id"]
    assert c.get("/v1/me/saved", headers=bearer(again["token"])).json() == {"paper_ids": []}


def test_delete_requires_session(env):
    assert env.client.delete("/v1/me").status_code == 401


def test_saved_sync(env, session):
    c, h = env.client, bearer(session["token"])
    assert c.get("/v1/me/saved", headers=h).json() == {"paper_ids": []}
    r = c.put("/v1/me/saved", json={"paper_ids": ["2612.12474", "2612.11715", "2612.12474"]}, headers=h)
    assert r.json() == {"paper_ids": ["2612.12474", "2612.11715"]}      # de-duplicated, order kept
    assert c.get("/v1/me/saved", headers=h).json() == {"paper_ids": ["2612.12474", "2612.11715"]}
    c.put("/v1/me/saved", json={"paper_ids": ["2612.99999"]}, headers=h)  # replaces, not merges
    assert c.get("/v1/me/saved", headers=h).json() == {"paper_ids": ["2612.99999"]}
    c.put("/v1/me/saved", json={"paper_ids": []}, headers=h)
    assert c.get("/v1/me/saved", headers=h).json() == {"paper_ids": []}


def test_saved_validation_and_isolation(env, session):
    c, h = env.client, bearer(session["token"])
    for bad in ({"paper_ids": "2612.1"}, {"paper_ids": [1]}, {"paper_ids": ["../x"]}, {"paper_ids": ["a"] * 0 + ["x" * 40]},
                {"paper_ids": [f"p{i}" for i in range(501)]}, {}):
        assert c.put("/v1/me/saved", json=bad, headers=h).status_code == 400, bad
    c.put("/v1/me/saved", json={"paper_ids": ["mine"]}, headers=h)
    other = email_login(env, "bob@example.com")
    assert c.get("/v1/me/saved", headers=bearer(other["token"])).json() == {"paper_ids": []}
    assert c.get("/v1/me/saved").status_code == 401 and c.put("/v1/me/saved", json={"paper_ids": []}).status_code == 401


def test_device_register_update_delete(env, session):
    c, h = env.client, bearer(session["token"])
    ok = lambda **kw: c.post("/v1/me/devices", json={"fcm_token": TOKEN_A, "platform": "ios", "tz": "Europe/Berlin", **kw}, headers=h)
    assert ok().json() == {"ok": True}
    assert ok(tz="Africa/Cairo").status_code == 200                       # same token again: updated, not duplicated
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    assert con.execute("SELECT platform, tz FROM devices").fetchall() == [("ios", "Africa/Cairo")]
    assert c.delete(f"/v1/me/devices/{TOKEN_A}", headers=h).json() == {"ok": True}
    assert con.execute("SELECT COUNT(*) FROM devices").fetchone()[0] == 0
    assert c.delete(f"/v1/me/devices/{TOKEN_A}", headers=h).status_code == 200   # idempotent


def test_device_validation(env, session):
    c, h = env.client, bearer(session["token"])
    good = {"fcm_token": TOKEN_A, "platform": "android", "tz": "UTC"}
    for patch in ({"platform": "web"}, {"fcm_token": "short"}, {"fcm_token": 5}):
        assert c.post("/v1/me/devices", json={**good, **patch}, headers=h).status_code == 400, patch
    assert c.post("/v1/me/devices", json={**good, "tz": "Mars/Base"}, headers=h).json() == {"error": "bad_tz"}
    assert c.post("/v1/me/devices", json=good).status_code == 401


def test_device_belongs_to_one_account_and_only_owner_can_delete(env, session):
    c = env.client
    a, b = bearer(session["token"]), bearer(email_login(env, "bob@example.com")["token"])
    dev = {"fcm_token": TOKEN_A, "platform": "android", "tz": "UTC"}
    c.post("/v1/me/devices", json=dev, headers=a)
    c.delete(f"/v1/me/devices/{TOKEN_A}", headers=b)                      # bob cannot remove ada's device
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    assert con.execute("SELECT COUNT(*) FROM devices").fetchone()[0] == 1
    c.post("/v1/me/devices", json=dev, headers=b)                         # same phone, new person: moves
    assert con.execute("SELECT COUNT(*) FROM devices").fetchone()[0] == 1


def test_cors_and_json_errors(env):
    r = env.client.options("/v1/me")
    assert r.status_code == 204 and r.headers["access-control-allow-origin"] == "*"
    assert "DELETE" in r.headers["access-control-allow-methods"]
    nf = env.client.get("/v1/nope")
    assert nf.status_code == 404 and nf.json() == {"error": "not_found"} and nf.headers["access-control-allow-origin"] == "*"
    assert env.client.get("/v1/me").headers["access-control-allow-origin"] == "*"


def test_logs_never_contain_codes_tokens_or_full_emails(env, caplog):
    import logging
    caplog.set_level(logging.DEBUG)
    s = email_login(env, "carol.secret@example.com")
    env.client.post("/v1/auth/google", json={"id_token": "x.y.z"})
    text = caplog.text
    assert "carol.secret@example.com" not in text and env.mailer.last_code not in text.replace("c***@example.com", "")
    assert s["token"] not in text


def test_a_device_keeps_the_apps_language_for_the_daily_push(env, session):
    """Every app call carries ?lang=; the device row keeps it so the push is worded in that language."""
    c, h = env.client, bearer(session["token"])
    good = {"fcm_token": TOKEN_A, "platform": "android", "tz": "Africa/Cairo"}
    con = sqlite3.connect(env.cfg.data_dir / "accounts.db")
    langs = lambda: [r[0] for r in con.execute("SELECT lang FROM devices")]   # noqa: E731
    assert c.post("/v1/me/devices?lang=pt-BR", json=good, headers=h).status_code == 200
    assert langs() == ["pt"]
    assert c.post("/v1/me/devices", json={**good, "lang": "ar"}, headers=h).status_code == 200
    assert langs() == ["ar"]
    assert c.post("/v1/me/devices?lang=klingon", json=good, headers=h).status_code == 200
    assert langs() == ["en"]
