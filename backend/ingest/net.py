"""The only place that talks to the network: disk cache + per-host pacing.

Tests build a Net on top of httpx.MockTransport, so they never touch the network.
"""

import hashlib
import json
import sys
import time
from pathlib import Path

import httpx

from .config import BACKOFF_SECONDS, CACHE_DIR, CACHE_TTL, MIN_INTERVAL, RETRY_LIMIT, USER_AGENT

RETRY_STATUS = {429, 503}


class Net:
    def __init__(self, client=None, cache_dir=CACHE_DIR, use_cache=True, min_interval=None,
                 cache_ttl=CACHE_TTL):
        self.client = client or httpx.Client(
            timeout=60, headers={"User-Agent": USER_AGENT}, follow_redirects=True
        )
        self.cache_dir = Path(cache_dir)
        self.use_cache = use_cache
        self.cache_ttl = cache_ttl
        self.min_interval = MIN_INTERVAL if min_interval is None else min_interval
        self._last_call: dict[str, float] = {}

    def get(self, url, *, params=None, headers=None) -> str:
        return self._send("GET", url, params=params, headers=headers)

    def post_json(self, url, payload, *, headers=None) -> str:
        return self._send("POST", url, json_body=payload, headers=headers)

    def _send(self, method, url, *, params=None, json_body=None, headers=None):
        # The cache key never contains credentials: headers are deliberately left out.
        key_source = json.dumps([method, url, params or {}, json_body], sort_keys=True)
        cache_file = self.cache_dir / (hashlib.sha256(key_source.encode()).hexdigest() + ".txt")
        if self.use_cache and cache_file.exists() and time.time() - cache_file.stat().st_mtime < self.cache_ttl:
            return cache_file.read_text(encoding="utf-8")

        host = httpx.URL(url).host
        retries = 0
        while True:
            self._pace(host)
            response = self.client.request(method, url, params=params, json=json_body, headers=headers)
            if response.status_code not in RETRY_STATUS or retries >= RETRY_LIMIT:
                break
            wait = _retry_after(response) or BACKOFF_SECONDS * 2 ** retries
            print(f"{host} answered {response.status_code}; waiting {wait:.0f}s before retry",
                  file=sys.stderr)
            time.sleep(wait)
            retries += 1
        response.raise_for_status()
        text = response.text
        if self.use_cache:
            self.cache_dir.mkdir(parents=True, exist_ok=True)
            cache_file.write_text(text, encoding="utf-8")
        return text

    def _pace(self, host: str) -> None:
        interval = self.min_interval.get(host, 0)
        last = self._last_call.get(host)
        if interval and last is not None:
            wait = interval - (time.monotonic() - last)
            if wait > 0:
                time.sleep(wait)
        self._last_call[host] = time.monotonic()


def _retry_after(response: httpx.Response) -> float | None:
    value = response.headers.get("retry-after", "")
    return float(value) if value.isdigit() else None
