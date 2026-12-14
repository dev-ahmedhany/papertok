"""Force update: GET /v1/app-config and the python -m backend.api.appconfig CLI."""
import json
import os

import pytest
from fastapi.testclient import TestClient

from backend.api import appconfig
from backend.api.app import create_app
from backend.api.tests.test_api import data_dir  # noqa: F401  (fixture)

PLAY = "https://play.google.com/store/apps/details?id=com.zadcode.paperreels"
APPLE = "https://apps.apple.com/app/id6845496455"


@pytest.fixture
def client(data_dir):
    return TestClient(create_app(data_dir))


def test_defaults_when_the_file_is_missing(client):
    r = client.get("/v1/app-config?platform=android&build=7")
    assert r.status_code == 200
    # message "" = the app shows its own default sentence, in the user's language
    assert r.json() == {"min_build": 1, "latest_build": 1, "url": PLAY, "store_live": False, "message": ""}
    assert client.get("/v1/app-config?platform=ios").json()["url"] == APPLE
    assert client.get("/v1/app-config?platform=web").json()["min_build"] == 1
    assert r.headers["access-control-allow-origin"] == "*" and r.headers["cache-control"] == "public, max-age=60"


def test_bad_platform_or_build_is_a_400(client):
    for q in ("", "?platform=windows", "?platform=ios&build=abc", "?build=3"):
        r = client.get("/v1/app-config" + q)
        assert (r.status_code, r.json()) == (400, {"error": "bad_request"}), q


def test_the_file_overrides_the_defaults_per_platform(client, data_dir):
    (data_dir / "app-config.json").write_text(json.dumps({"android": {
        "min_build": 5, "latest_build": 9, "store_live": True,
        "message": {"en": "Time to update", "es": "Hora de actualizar"}}}))
    a = client.get("/v1/app-config?platform=android&build=1").json()
    assert (a["min_build"], a["latest_build"], a["url"], a["store_live"]) == (5, 9, PLAY, True)
    assert a["message"] == "Time to update"
    assert client.get("/v1/app-config?platform=ios").json()["min_build"] == 1       # other platforms untouched
    assert client.get("/v1/app-config?platform=ios").json()["store_live"] is False


def test_the_message_is_plain_text_in_the_apps_language_only(client, data_dir):
    """Every build reads `message` as a string (an object would be shown as "{title: ...}"). A note is only given
    in the app's own language; otherwise "" and the app shows its localized default sentence."""
    path = data_dir / "app-config.json"
    path.write_text(json.dumps({"web": {"message": {"en": "Time to update", "es": "Hora de actualizar"}}}))
    get = lambda q: client.get("/v1/app-config?platform=web&build=3" + q).json()["message"]   # noqa: E731
    assert get("&lang=es") == "Hora de actualizar"
    assert get("&lang=es-MX") == "Hora de actualizar"
    assert get("&lang=fr") == ""                       # no French note: never the English one in a French app
    assert get("") == get("&lang=xx") == "Time to update"
    # the shape written before 2026-12-14 ({"title", "body"} in English) is not a language: no note
    path.write_text(json.dumps({"web": {"message": {"title": "Update available", "body": "Please update."}}}))
    assert get("&lang=en") == "" and get("&lang=ar") == ""
    for q in ("", "&lang=ja", "&lang=ar"):
        assert isinstance(client.get("/v1/app-config?platform=ios" + q).json()["message"], str)


def test_a_broken_or_silly_file_never_locks_users_out(client, data_dir):
    path = data_dir / "app-config.json"
    path.write_text("{not json")
    assert client.get("/v1/app-config?platform=ios").json()["min_build"] == 1
    path.write_text(json.dumps({"ios": {"min_build": 50, "latest_build": 3, "url": 7, "message": "x"}}))
    out = client.get("/v1/app-config?platform=ios").json()
    assert out["min_build"] == 3 and out["latest_build"] == 3 and out["url"] == APPLE
    assert out["message"] == "x"                                                  # a plain string is English
    path.write_text(json.dumps({"ios": {"min_build": -2, "latest_build": True}}))
    assert client.get("/v1/app-config?platform=ios").json()["latest_build"] == 1


def run(path, *args):
    return appconfig.main(["--file", str(path), *args])


def test_cli_set_and_show(tmp_path, capsys):
    f = tmp_path / "app-config.json"
    assert run(f, "set", "--platform", "android", "--min-build", "1", "--latest-build", "12",
               "--message", "Faster feed.") == 0
    assert run(f, "set", "--platform", "android", "--message", "Flux plus rapide.", "--lang", "fr") == 0
    assert run(f, "set", "--platform", "android", "--min-build", "10") == 0       # only changes what it is given
    capsys.readouterr()
    assert run(f, "show", "--platform", "android") == 0
    shown = json.loads(capsys.readouterr().out)["android"]
    assert (shown["min_build"], shown["latest_build"], shown["url"]) == (10, 12, PLAY)
    assert shown["message"] == {"en": "Faster feed.", "fr": "Flux plus rapide."} and shown["store_live"] is False
    assert run(f, "set", "--platform", "android", "--clear-message", "--lang", "fr", "--store-live", "yes") == 0
    capsys.readouterr()
    run(f, "show", "--platform", "android")
    shown = json.loads(capsys.readouterr().out)["android"]
    assert shown["message"] == {"en": "Faster feed."} and shown["store_live"] is True
    assert run(f, "set", "--platform", "android", "--message", "x", "--lang", "xx") == 1     # unknown language
    assert run(f, "set", "--platform", "android", "--message", "y" * 201) == 1               # too long
    assert run(f, "show") == 0
    assert set(json.loads(capsys.readouterr().out)) == {"android", "ios", "web"}
    assert json.loads(f.read_text())["android"]["min_build"] == 10


def test_cli_refuses_min_above_latest_and_writes_nothing(tmp_path, capsys):
    f = tmp_path / "app-config.json"
    assert run(f, "set", "--platform", "ios", "--min-build", "5", "--latest-build", "9") == 0
    before = f.read_text()
    assert run(f, "set", "--platform", "ios", "--min-build", "10") == 1           # latest is still 9
    assert run(f, "set", "--platform", "ios", "--latest-build", "4") == 1         # min is still 5
    assert "refused" in capsys.readouterr().err
    assert f.read_text() == before
    fresh = tmp_path / "other.json"
    assert run(fresh, "set", "--platform", "web", "--min-build", "3") == 1        # latest defaults to 1
    assert not fresh.exists()


def test_write_is_atomic_and_leaves_no_temp_files(tmp_path, monkeypatch):
    f = tmp_path / "app-config.json"
    run(f, "set", "--platform", "web", "--latest-build", "4")
    assert [p.name for p in tmp_path.iterdir()] == ["app-config.json"]
    seen = []
    real = os.replace
    monkeypatch.setattr(os, "replace", lambda a, b: (seen.append(json.loads(open(a).read())), real(a, b)))
    run(f, "set", "--platform", "web", "--latest-build", "6")
    assert seen and seen[0]["web"]["latest_build"] == 6                            # the temp file was complete before the swap
    assert [p.name for p in tmp_path.iterdir()] == ["app-config.json"]
    # a failing write keeps the old file and cleans up
    monkeypatch.setattr(os, "replace", lambda a, b: (_ for _ in ()).throw(OSError("disk")))
    with pytest.raises(OSError):
        run(f, "set", "--platform", "web", "--latest-build", "7")
    assert json.loads(f.read_text())["web"]["latest_build"] == 6
    assert [p.name for p in tmp_path.iterdir()] == ["app-config.json"]


def test_cli_changes_show_up_in_the_endpoint_without_a_restart(client, data_dir):
    assert client.get("/v1/app-config?platform=ios").json()["latest_build"] == 1
    run(data_dir / "app-config.json", "set", "--platform", "ios", "--min-build", "3", "--latest-build", "3")
    assert client.get("/v1/app-config?platform=ios").json()["min_build"] == 3
