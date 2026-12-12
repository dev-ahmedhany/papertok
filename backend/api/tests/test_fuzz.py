"""No endpoint may answer 5xx on bad input: odd query values, odd path parts, odd headers."""
import itertools

import pytest
from fastapi.testclient import TestClient

from backend.api.app import create_app
from backend.api.tests.test_api import add_archives, data_dir, make_audio  # noqa: F401  (fixtures/helpers)

WEIRD = ["", " ", "abc", "-1", "0", "1", "2", "3", "99", "99999999999999999999", "1e3", "NaN", "inf", "1.5",
         "%00", "%ff%fe", "../../etc/passwd", "'; DROP TABLE papers;--", "‮", "é" * 300, "a" * 5000,
         "true", "null", "[]", "{}", "1&sv=2", "ai", "cs", "hot", "-9223372036854775808"]
PARAMS = ["sv", "cursor", "limit", "track", "archive", "platform", "build", "q", "feed"]
PATHS = ["/v1/healthz", "/v1/feeds", "/v1/tracks", "/v1/archives", "/v1/feed/hot", "/v1/feed/trending", "/v1/feed/new",
         "/v1/reel/1111.00001", "/v1/interests", "/v1/interest/dentistry", "/v1/interest/dentistry/feed",
         "/v1/app-config", "/v1/audio/1111.00001/0.mp3"]


@pytest.fixture
def api(data_dir):
    add_archives(data_dir)
    make_audio(data_dir)
    return TestClient(create_app(data_dir, rate_limit=10**9, global_limit=10**9), raise_server_exceptions=False)


@pytest.mark.parametrize("path", PATHS)
def test_every_endpoint_survives_every_weird_value_in_every_param(api, path):
    for param, value in itertools.product(PARAMS, WEIRD):
        r = api.get(path, params={param: value})
        assert r.status_code < 500, (path, param, value, r.status_code, r.text[:200])
        assert r.headers["content-type"].startswith(("application/json", "audio/mpeg")), (path, param, value)


@pytest.mark.parametrize("path", PATHS)
def test_two_weird_params_at_once_and_repeated_params(api, path):
    for a, b in itertools.product(["sv", "cursor", "limit", "archive"], repeat=2):
        for x, y in [("-1", "99999999999999999999"), ("abc", ""), ("1", "2")]:
            r = api.get(f"{path}?{a}={x}&{b}={y}&{a}={y}")
            assert r.status_code < 500, (path, a, b, x, y, r.status_code)


@pytest.mark.parametrize("path", ["/v1/reel/%s", "/v1/audio/%s/0.mp3", "/v1/audio/1111.00001/%s", "/v1/interest/%s",
                                  "/v1/interest/%s/feed", "/v1/feed/%s"])
def test_weird_path_parts(api, path):
    for part in ["", "%00", "%2e%2e", "..%2f..", "a" * 3000, "é", "%ff", "1111.00001%00", "null", "0.mp3%00",
                 "1111.00001.json", "x y", "%E0%A4%A"]:
        r = api.get(path % part)
        assert r.status_code < 500, (path, part, r.status_code)


def test_odd_methods_and_headers(api):
    for m in ("post", "put", "delete", "patch", "options", "head"):
        assert getattr(api, m)("/v1/feed/hot").status_code < 500
    r = api.get("/v1/feed/hot", headers={"X-Forwarded-For": "\x00" * 3, "Accept": "*/*;q=x"})
    assert r.status_code < 500
    assert api.get("/v1/reel/1111.00001", headers={"If-None-Match": "*", "Range": "bytes=x-y"}).status_code < 500
    assert api.get("/v1/audio/1111.00001/0.mp3", headers={"Range": "bytes=999999-"}).status_code < 500
    assert api.get("/v1/audio/1111.00001/0.mp3", headers={"Range": "bytes=0-3"}).status_code in (200, 206)


def test_broken_db_and_reel_files_do_not_break_endpoints(data_dir):
    (data_dir / "reels" / "1111.00002.json").write_text("{broken")
    (data_dir / "reels" / "x.json").write_bytes(b"\xff\xfe")
    (data_dir / "audio").mkdir(exist_ok=True)
    (data_dir / "audio" / "index.json").write_text('{"1111.00001": "oops", "1111.00002": {"0": "x", "1": true}}')
    (data_dir / "audio" / "1111.00001").mkdir(exist_ok=True)
    (data_dir / "audio" / "1111.00001" / "hashes.json").write_text("[1,2]")
    c = TestClient(create_app(data_dir), raise_server_exceptions=False)
    for p in PATHS:
        assert c.get(p).status_code < 500, p
    (data_dir / "papertok.db").write_bytes(b"not a database")
    c = TestClient(create_app(data_dir), raise_server_exceptions=False)
    for p in PATHS:
        assert c.get(p).status_code < 500, p


@pytest.mark.parametrize("path", ["/v1/reel/%s", "/v1/audio/%s/0.mp3", "/v1/interest/%s", "/v1/interest/%s/feed", "/v1/feed/%s"])
@pytest.mark.parametrize("n", [65, 200, 256, 300, 5000])
def test_overlong_ids_are_404_never_500(api, path, n):
    """A name longer than the filesystem allows (ENAMETOOLONG on Linux) must be a plain 404."""
    r = api.get(path % ("a" * n))
    assert r.status_code == 404, (path, n, r.status_code)


@pytest.fixture
def strict_fs(monkeypatch):
    """Python before 3.14 lets ENAMETOOLONG escape from Path.is_file()/is_dir()/exists() (CI runs 3.12): emulate that."""
    import errno
    import pathlib

    def strict(name):
        orig = getattr(pathlib.Path, name)

        def wrapper(self, *a, **k):
            if any(len(part) > 255 for part in self.parts):
                raise OSError(errno.ENAMETOOLONG, "File name too long", str(self)[:40])
            return orig(self, *a, **k)
        monkeypatch.setattr(pathlib.Path, name, wrapper)
    for n in ("is_file", "is_dir", "exists", "stat"):
        strict(n)


@pytest.mark.parametrize("path", ["/v1/reel/%s", "/v1/audio/%s/0.mp3", "/v1/interest/%s", "/v1/interest/%s/feed", "/v1/feed/%s"])
def test_enametoolong_from_the_filesystem_is_404(api, strict_fs, path):
    for n in (256, 300, 3000):
        assert api.get(path % ("a" * n)).status_code == 404, (path, n)


def test_only_successful_audio_responses_are_immutable(api):
    ok = api.get("/v1/audio/1111.00001/0.mp3")
    assert ok.status_code == 200 and "immutable" in ok.headers["cache-control"]
    part = api.get("/v1/audio/1111.00001/0.mp3", headers={"Range": "bytes=0-3"})
    assert part.status_code == 206 and "immutable" in part.headers["cache-control"]
    for path in ("/v1/audio/1111.00001/99.mp3", "/v1/audio/" + "a" * 3000 + "/0.mp3", "/v1/audio/x/y"):
        r = api.get(path)
        assert r.status_code == 404 and r.headers["cache-control"] == "no-store", path


def test_api_is_read_only_cookie_free_and_nosniff(api):
    for m in ("post", "put", "delete", "patch"):
        for path in ("/v1/feed/hot", "/v1/reel/1111.00001", "/v1/audio/1111.00001/0.mp3", "/v1/app-config", "/v1/healthz"):
            r = api.request(m.upper(), path, content=b"x" * 200_000)
            assert r.status_code in (404, 405), (m, path, r.status_code)         # nothing accepts a body
    for path in ("/v1/feed/hot", "/v1/reel/1111.00001", "/nope"):
        r = api.get(path)
        assert "set-cookie" not in r.headers and r.headers["x-content-type-options"] == "nosniff"
        assert r.headers["access-control-allow-origin"] == "*"
