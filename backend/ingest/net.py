"""The only place that talks to the network: disk cache + per-host pacing.

Tests build a Net on top of httpx.MockTransport, so they never touch the network.
"""

import hashlib
import json
import time
from pathlib import Path

import httpx

from .config import CACHE_DIR, CACHE_TTL, MIN_INTERVAL, USER_AGENT


class Net:
    def __init__(self, client=None, cache_dir=CACHE_DIR, use_cache=True, min_interval=None):
        self.client = client or httpx.Client(
            timeout=60, headers={"User-Agent": USER_AGENT}, follow_redirects=True
        )
        self.cache_dir = Path(cache_dir)
        self.use_cache = use_cache
        self.min_interval = MIN_INTERVAL if min_interval is None else min_interval
        self._last_call: dict[str, float] = {}

    def get(self, url, *, params=None, headers=None, ttl=CACHE_TTL) -> str:
        return self._send("GET", url, params=params, headers=headers, ttl=ttl)

    def post_json(self, url, payload, *, headers=None, ttl=CACHE_TTL) -> str:
        return self._send("POST", url, json_body=payload, headers=headers, ttl=ttl)

    def _send(self, method, url, *, params=None, json_body=None, headers=None, ttl):
        # The cache key never contains credentials: headers are deliberately left out.
        key_source = json.dumps([method, url, params or {}, json_body], sort_keys=True)
        cache_file = self.cache_dir / (hashlib.sha256(key_source.encode()).hexdigest() + ".txt")
        if self.use_cache and cache_file.exists() and time.time() - cache_file.stat().st_mtime < ttl:
            return cache_file.read_text(encoding="utf-8")

        self._pace(httpx.URL(url).host)
        response = self.client.request(method, url, params=params, json=json_body, headers=headers)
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
