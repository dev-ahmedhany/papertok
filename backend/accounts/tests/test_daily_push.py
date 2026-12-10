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
    monkeypatch.setattr(daily_push, "fetch_top_hot", lambda base: TOP)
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
