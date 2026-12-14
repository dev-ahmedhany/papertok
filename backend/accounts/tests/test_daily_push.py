from datetime import datetime, timezone

from backend.accounts import daily_push
from backend.accounts.db import Db
from backend.accounts.push import ERROR, OK, UNREGISTERED, DryRunSender

TOP = {"paper_id": "2612.12474", "title": "Small Models That Practise on Their Own Mistakes"}
NOW = datetime(2026, 12, 11, 7, 30, tzinfo=timezone.utc)   # 09:30 in Cairo, 08:30 in Berlin, 23:30 (10th) in LA


class FakeSender:
    dry_run = False

    def __init__(self, results=None):
        self.sent, self.results = [], results or {}

    def send(self, token, title, body, data):
        self.sent.append((token, title, body, data))
        return self.results.get(token, OK)


def make_db(tmp_path, devices):
    db = Db(tmp_path / "accounts.db")
    acc = db.resolve_account("email", "h", "ada@example.com")
    for token, tz in devices:
        db.upsert_device(acc["id"], token, "android", tz)
    return db


def test_message_is_todays_number_one_with_paper_id():
    title, body, data = daily_push.message_for(TOP)
    assert body == "Today's #1: Small Models That Practise on Their Own Mistakes" and data == {"paper_id": "2612.12474"}
    long = daily_push.message_for({"paper_id": "1", "title": "word " * 100})[1]
    assert len(long) <= 140 and long.endswith("…")


def test_fetch_top_hot_reads_first_feed_item(monkeypatch):
    class R:
        def raise_for_status(self): pass
        def json(self): return {"items": [{**TOP, "scenes": []}, {"paper_id": "2", "title": "second"}]}
    seen = {}
    monkeypatch.setattr(daily_push.httpx, "get", lambda url, **kw: seen.update(url=url, **kw) or R())
    assert daily_push.fetch_top_hot("http://api/v1/") == TOP
    assert seen["url"] == "http://api/v1/feed/hot" and seen["params"] == {"limit": 1}


def test_sends_to_every_device_once_per_day(tmp_path):
    db, s = make_db(tmp_path, [("tok-cairo-aaaaaaaaaaaaaaaa", "Africa/Cairo"), ("tok-la-bbbbbbbbbbbbbbbbbbb", "America/Los_Angeles")]), FakeSender()
    assert daily_push.run(db, s, TOP, now=NOW)["sent"] == 2
    assert {t for t, *_ in s.sent} == {"tok-cairo-aaaaaaaaaaaaaaaa", "tok-la-bbbbbbbbbbbbbbbbbbb"}
    assert s.sent[0][2].startswith("Today's #1: ") and s.sent[0][3] == {"paper_id": "2612.12474"}
    again = daily_push.run(db, s, TOP, now=NOW.replace(minute=45))      # same day, run twice
    assert again["sent"] == 0 and again["already_today"] == 2 and len(s.sent) == 2
    # 12:00 UTC: Cairo (14:00 on the 11th) was already pushed today; LA is on a new local day (04:00 on the 11th)
    nxt = daily_push.run(db, s, TOP, now=datetime(2026, 12, 11, 12, 0, tzinfo=timezone.utc))
    assert nxt["sent"] == 1 and nxt["already_today"] == 1 and s.sent[-1][0] == "tok-la-bbbbbbbbbbbbbbbbbbb"


def test_hour_filter_delivers_at_local_hour(tmp_path):
    db, s = make_db(tmp_path, [("tok-cairo-aaaaaaaaaaaaaaaa", "Africa/Cairo"), ("tok-berlin-bbbbbbbbbbbbbbb", "Europe/Berlin")]), FakeSender()
    r = daily_push.run(db, s, TOP, now=NOW, hour=9)
    assert r["sent"] == 1 and r["not_this_hour"] == 1 and s.sent[0][0] == "tok-cairo-aaaaaaaaaaaaaaaa"


def test_unregistered_tokens_are_dropped_errors_are_retried(tmp_path):
    dead, flaky, fine = "tok-dead-aaaaaaaaaaaaaaaaaa", "tok-flaky-bbbbbbbbbbbbbbbbb", "tok-fine-cccccccccccccccccc"
    db = make_db(tmp_path, [(dead, "UTC"), (flaky, "UTC"), (fine, "UTC")])
    s = FakeSender({dead: UNREGISTERED, flaky: ERROR})
    r = daily_push.run(db, s, TOP, now=NOW)
    assert (r["sent"], r["dropped"], r["failed"]) == (1, 1, 1)
    assert {d["fcm_token"] for d in db.all_devices()} == {flaky, fine}
    s.results = {}
    r2 = daily_push.run(db, s, TOP, now=NOW)                              # flaky is retried, fine is not repeated
    assert r2["sent"] == 1 and r2["already_today"] == 1 and s.sent[-1][0] == flaky


def test_dry_run_logs_only_and_records_nothing(tmp_path, caplog):
    import logging
    caplog.set_level(logging.INFO)
    db = make_db(tmp_path, [("tok-secret-aaaaaaaaaaaaaaaaaaaaaa", "UTC")])
    r1 = daily_push.run(db, DryRunSender(), TOP, now=NOW)
    r2 = daily_push.run(db, DryRunSender(), TOP, now=NOW)
    assert r1["sent"] == r2["sent"] == 1 and db.all_devices()[0]["last_push_day"] is None
    assert "DRY RUN" in caplog.text and "tok-secret-aaaaaaaaaaaaaaaaaaaaaa" not in caplog.text   # token is masked


def test_no_hot_reel_sends_nothing(tmp_path):
    db, s = make_db(tmp_path, [("tok-x-aaaaaaaaaaaaaaaaaaaaaaaa", "UTC")]), FakeSender()
    assert daily_push.run(db, s, None, now=NOW)["no_reel"] == 1 and s.sent == []


def test_bad_timezone_falls_back_to_utc(tmp_path):
    db, s = make_db(tmp_path, [("tok-x-aaaaaaaaaaaaaaaaaaaaaaaa", "UTC")]), FakeSender()
    con = db.connect(); con.execute("UPDATE devices SET tz='Not/AZone'"); con.close()
    assert daily_push.run(db, s, TOP, now=NOW)["sent"] == 1


def test_sender_from_env_dry_run_without_credentials(monkeypatch, tmp_path):
    from backend.accounts import push
    monkeypatch.delenv("FCM_SERVICE_ACCOUNT", raising=False)
    assert push.sender_from_env().dry_run is True
    monkeypatch.setenv("FCM_SERVICE_ACCOUNT", str(tmp_path / "missing.json"))
    assert push.sender_from_env().dry_run is True


def test_main_dry_run_end_to_end(tmp_path, monkeypatch, capsys):
    db = make_db(tmp_path, [("tok-main-aaaaaaaaaaaaaaaaaaaaaa", "UTC")])
    monkeypatch.setattr(daily_push, "fetch_top_hot", lambda base, lang="en": TOP)
    monkeypatch.delenv("FCM_SERVICE_ACCOUNT", raising=False)
    assert daily_push.main(["--data-dir", str(tmp_path)]) == 0
    out = capsys.readouterr().out
    assert "[DRY RUN]" in out and "'sent': 1" in out


def test_fcm_sender_maps_responses(monkeypatch):
    """FcmV1Sender against a fake HTTP transport: OAuth exchange, 200, UNREGISTERED, transient error."""
    import httpx
    import json as _json
    from cryptography.hazmat.primitives import serialization
    from cryptography.hazmat.primitives.asymmetric import rsa
    from backend.accounts.push import FcmV1Sender
    pem = rsa.generate_private_key(public_exponent=65537, key_size=2048).private_bytes(
        serialization.Encoding.PEM, serialization.PrivateFormat.PKCS8, serialization.NoEncryption()).decode()
    sa = {"project_id": "paperreels-1", "client_email": "svc@paperreels-1.iam.gserviceaccount.com", "private_key": pem}
    sent = []

    def handler(request: httpx.Request):
        if request.url.host == "oauth2.googleapis.com":
            return httpx.Response(200, json={"access_token": "ya29.fake", "expires_in": 3600})
        body = _json.loads(request.content)["message"]
        sent.append((request.headers["authorization"], body))
        tok = body["token"]
        if tok == "dead":
            return httpx.Response(404, json={"error": {"status": "NOT_FOUND", "details": [{"errorCode": "UNREGISTERED"}]}})
        if tok == "flaky":
            return httpx.Response(503, json={"error": {"status": "UNAVAILABLE"}})
        return httpx.Response(200, json={"name": "projects/x/messages/1"})

    s = FcmV1Sender(sa, client=httpx.Client(transport=httpx.MockTransport(handler)))
    assert s.send("good", "PaperReels", "Today's #1: X", {"paper_id": "2612.1"}) == OK
    assert s.send("dead", "t", "b", {}) == UNREGISTERED
    assert s.send("flaky", "t", "b", {}) == ERROR
    assert sent[0][0] == "Bearer ya29.fake" and sent[0][1]["data"] == {"paper_id": "2612.1"}
    assert sent[0][1]["notification"]["body"] == "Today's #1: X"


# ---- wave 8: personal copy ---------------------------------------------------------------------------------------
def person_db(tmp_path):
    db = Db(tmp_path / "accounts.db")
    out = {}
    for name, tz in (("dentist", "Africa/Cairo"), ("liker", "Europe/Berlin"), ("fresh", "America/Los_Angeles")):
        acc = db.resolve_account("email", name, f"{name}@example.com")
        db.upsert_device(acc["id"], f"tok-{name}-aaaaaaaaaaaaaaaaaaa", "android", tz)
        out[name] = acc["id"]
    db.set_interests(out["dentist"], ["dentistry"])
    for p in ("2612.1", "2612.2"):
        db.like(out["liker"], p, 1.0, 500)
    db.add_saved(out["liker"], "2612.9") if hasattr(db, "add_saved") else None
    return db, out


def test_each_kind_of_user_gets_its_own_copy(tmp_path):
    db, _ = person_db(tmp_path)
    calls = []

    def recommend(liked, seen, interests, lang="en"):
        calls.append((liked, seen, interests))
        return {"paper_id": "openalex-W1" if interests else "2612.77", "title": "A Dental Study" if interests else "A Robot Study"}

    s = FakeSender()
    now = datetime(2026, 12, 11, 7, 0, tzinfo=timezone.utc)
    daily_push.run(db, s, TOP, now=now, recommend=recommend)
    bodies = {t.split("-")[1]: b for t, _, b, _ in s.sent}
    assert bodies["dentist"] == "Dentistry today: A Dental Study"
    assert bodies["liker"] == "For you: A Robot Study"
    assert bodies["fresh"] == "Today's #1: Small Models That Practise on Their Own Mistakes"      # no likes, no interest: Hot #1
    liked_call = next(c for c in calls if c[0])
    assert set(liked_call[0]) == {"2612.1", "2612.2"} and {"2612.1", "2612.2"} <= set(liked_call[1])   # liked papers are never pushed again
    assert len(calls) == 2                                                                              # the new user costs no call


def test_failed_recommendation_falls_back_to_hot_number_one(tmp_path):
    db, _ = person_db(tmp_path)
    s = FakeSender()
    daily_push.run(db, s, TOP, now=datetime(2026, 12, 11, 7, 0, tzinfo=timezone.utc), recommend=lambda *a: None)
    assert all(b.startswith("Today's #1: ") for _, _, b, _ in s.sent)


def test_copy_is_the_title_only_short_and_clean():
    t, b, d = daily_push.message_for({"paper_id": "x", "title": "  Scaling   laws for robots:  "}, "For you")
    assert b == "For you: Scaling laws for robots"
    long = daily_push.message_for({"paper_id": "x", "title": "word " * 60}, "For you")[1]
    assert len(long) <= 100 and long.endswith("…") and "  " not in long


# ---- ten languages: the push is worded in the device's app language ------------------------------------------
def test_old_database_gets_the_lang_column(tmp_path):
    import sqlite3
    path = tmp_path / "accounts.db"
    con = sqlite3.connect(path)
    con.executescript("""CREATE TABLE accounts (id TEXT PRIMARY KEY, email TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL);
        CREATE TABLE devices (fcm_token TEXT PRIMARY KEY, account_id TEXT NOT NULL, platform TEXT NOT NULL,
        tz TEXT NOT NULL, created_at TEXT NOT NULL, last_push_day TEXT);
        INSERT INTO accounts VALUES ('a1', 'a@example.com', '', '2026-12-01');
        INSERT INTO devices VALUES ('tok-old-aaaaaaaaaaaaaaaaaaaa', 'a1', 'android', 'UTC', '2026-12-01', NULL);""")
    con.close()
    db = Db(path)
    assert [d["lang"] for d in db.all_devices()] == ["en"]
    db.upsert_device("a1", "tok-old-aaaaaaaaaaaaaaaaaaaa", "android", "UTC", "ja")
    assert [d["lang"] for d in db.all_devices()] == ["ja"]
    Db(path)                                                    # opening again is a no-op


def lang_db(tmp_path):
    db = Db(tmp_path / "accounts.db")
    ids = {}
    for name, lang in (("en", "en"), ("es", "es"), ("ja", "ja"), ("ar", "ar"), ("dent", "es")):
        acc = db.resolve_account("email", name, f"{name}@example.com")
        db.upsert_device(acc["id"], f"tok-{name}-aaaaaaaaaaaaaaaaaaa", "android", "UTC", lang)
        ids[name] = acc["id"]
    db.set_interests(ids["dent"], ["dentistry"])
    return db


def test_each_device_gets_its_language_and_its_languages_hot_number_one(tmp_path):
    db = lang_db(tmp_path)
    asked, rec = [], []
    tops = {"en": TOP, "es": {"paper_id": "2612.5", "title": "A Spanish-voiced Reel"}, "ja": None}

    def top_for(lang):
        asked.append(lang)
        return tops.get(lang, TOP)

    def recommend(liked, seen, interests, lang="en"):
        rec.append(lang)
        return {"paper_id": "openalex-W1", "title": "A Dental Study"}

    s = FakeSender()
    daily_push.run(db, s, top_for, now=NOW, recommend=recommend)
    got = {t.split("-")[1]: (b, d["paper_id"]) for t, _, b, d in s.sent}
    assert got["en"] == ("Today's #1: Small Models That Practise on Their Own Mistakes", "2612.12474")
    assert got["es"] == ("El n.º 1 de hoy: A Spanish-voiced Reel", "2612.5")      # Hot #1 of the Spanish feed
    assert got["ja"] == ("今日の1位：Small Models That Practise on Their Own Mistakes", "2612.12474")  # none: English #1
    assert got["ar"][0] == "الأول اليوم: Small Models That Practise on Their Own Mistakes"
    assert got["dent"] == ("Odontología hoy: A Dental Study", "openalex-W1")       # interest named in Spanish
    assert rec == ["es"] and sorted(set(asked)) == ["ar", "en", "es", "ja"] and len(asked) == 4   # once per language


def test_leads_exist_for_every_language():
    from backend import i18n
    assert set(daily_push.LEADS) == set(i18n.LANGUAGES)
    assert daily_push.lead_for("interest", "ja", "dentistry") == "今日の歯科"
    assert daily_push.lead_for("interest", "de", "dentistry") == "Zahnmedizin heute"
    assert daily_push.lead_for("interest", "fr", "some-other-interest") == "Pour vous"
    assert daily_push.lead_for("top", "xx") == "Today's #1"


def test_fetch_top_hot_asks_in_the_language(monkeypatch):
    class R:
        def raise_for_status(self): pass
        def json(self): return {"items": [TOP]}
    seen = {}
    monkeypatch.setattr(daily_push.httpx, "get", lambda url, **kw: seen.update(**kw) or R())
    daily_push.fetch_top_hot("http://api/v1", "es")
    assert seen["params"] == {"limit": 1, "lang": "es"}
