// Offline tests: node --test edge/
import assert from "node:assert/strict";
import { test } from "node:test";
import worker, { cacheKind, isAccountsPath } from "./papertok-worker.js";

const ENV = { API_ORIGIN: "https://api.test", ACCOUNTS_ORIGIN: "https://acc.test", EDGE_SECRET: "s3cret" };
const ctx = { waitUntil: (p) => p };

function fakeCache() {
  const store = new Map();
  return { store, match: async (r) => store.get(r.url)?.clone(), put: async (r, resp) => void store.set(r.url, resp) };
}

/** Installs a fake origin + cache; returns the calls the origin saw. */
function setup({ status = 200, cache = true } = {}) {
  const calls = [];
  globalThis.fetch = async (req) => {
    calls.push(req);
    return new Response("body", { status, headers: { "cache-control": "no-store", "set-cookie": "a=b" } });
  };
  const c = fakeCache();
  globalThis.caches = cache ? { default: c } : undefined;
  return { calls, cache: c };
}
const get = (url, headers = {}) => new Request(url, { headers });

test("routing helpers", () => {
  for (const p of ["/v1/auth/google", "/v1/me", "/v1/me/saved", "/v1/me/devices/abc"]) assert.ok(isAccountsPath(p), p);
  for (const p of ["/v1/measure", "/v1/feed/hot", "/v1/audio/1/0.mp3", "/v1/authx"]) assert.ok(!isAccountsPath(p), p);
  assert.equal(cacheKind("/v1/audio/1/0.mp3"), "audio");
  assert.equal(cacheKind("/v1/feed/hot"), "feed");
  assert.equal(cacheKind("/v1/healthz"), null);
});

test("accounts routes go to the accounts origin with edge headers, never cached", async () => {
  const { calls, cache } = setup();
  const r = await worker.fetch(
    new Request("https://papertok.zadcode.com/v1/me/saved?x=1", {
      method: "PUT",
      body: "{}",
      headers: { "cf-connecting-ip": "1.2.3.4", "x-edge-secret": "forged", "x-client-ip": "6.6.6.6", authorization: "Bearer pr_1" },
    }),
    ENV,
    ctx,
  );
  assert.equal(r.status, 200);
  assert.equal(calls[0].url, "https://acc.test/v1/me/saved?x=1");
  assert.equal(calls[0].method, "PUT");
  assert.equal(calls[0].headers.get("x-edge-secret"), "s3cret"); // ours, not the forged one
  assert.equal(calls[0].headers.get("x-client-ip"), "1.2.3.4");
  assert.equal(calls[0].headers.get("authorization"), "Bearer pr_1");
  assert.equal(cache.store.size, 0);
});

test("forged edge headers are stripped on feed routes", async () => {
  const { calls } = setup();
  await worker.fetch(get("https://papertok.zadcode.com/v1/healthz", { "x-edge-secret": "forged", "x-client-ip": "6.6.6.6" }), ENV, ctx);
  assert.equal(calls[0].headers.get("x-edge-secret"), null);
  assert.equal(calls[0].headers.get("x-client-ip"), null);
});

test("accounts not configured -> 503 json", async () => {
  setup();
  const r = await worker.fetch(get("https://x.workers.dev/v1/auth/google"), { API_ORIGIN: "https://api.test" }, ctx);
  assert.equal(r.status, 503);
  assert.deepEqual(await r.json(), { error: "accounts_not_configured" });
});

test("audio is cached for a year on a custom domain: miss, then hit without the origin", async () => {
  const { calls, cache } = setup();
  const url = "https://papertok.zadcode.com/v1/audio/2612.1/0.mp3";
  const a = await worker.fetch(get(url), ENV, ctx);
  assert.equal(a.headers.get("x-edge-cache"), "MISS");
  assert.equal(a.headers.get("cache-control"), "public, max-age=31536000, immutable");
  await Promise.resolve();
  assert.equal(cache.store.size, 1);
  assert.equal(cache.store.get(url).headers.get("set-cookie"), null);
  const b = await worker.fetch(get(url), ENV, ctx);
  assert.equal(b.headers.get("x-edge-cache"), "HIT");
  assert.equal(calls.length, 1);
});

test("feeds: 60 s, skipped with Authorization, only 200 stored", async () => {
  let s = setup();
  const url = "https://papertok.zadcode.com/v1/feed/hot?limit=5";
  const a = await worker.fetch(get(url), ENV, ctx);
  assert.equal(a.headers.get("cache-control"), "public, max-age=60");
  assert.equal(s.cache.store.size, 1);

  s = setup();
  const b = await worker.fetch(get(url, { authorization: "Bearer pr_1" }), ENV, ctx);
  assert.equal(b.headers.get("x-edge-cache"), "SKIP");
  assert.equal(s.cache.store.size, 0);

  s = setup({ status: 429 });
  const c = await worker.fetch(get(url), ENV, ctx);
  assert.equal(c.status, 429);
  assert.equal(s.cache.store.size, 0);
});

test("healthz is never cached", async () => {
  const s = setup();
  await worker.fetch(get("https://papertok.zadcode.com/v1/healthz"), ENV, ctx);
  assert.equal(s.cache.store.size, 0);
});

test("workers.dev: caching skipped, still proxies", async () => {
  const s = setup();
  const r = await worker.fetch(get("https://papertok.dev-ahmedhany.workers.dev/v1/audio/1/0.mp3"), ENV, ctx);
  assert.equal(r.status, 200);
  assert.equal(r.headers.get("x-edge-cache"), "SKIP");
  assert.equal(s.calls[0].url, "https://api.test/v1/audio/1/0.mp3");
  assert.equal(s.cache.store.size, 0);
});

test("no Cache API at all (caches undefined) still proxies", async () => {
  const s = setup({ cache: false });
  const r = await worker.fetch(get("https://papertok.zadcode.com/v1/feeds"), ENV, ctx);
  assert.equal(r.status, 200);
  assert.equal(s.calls.length, 1);
});

test("Range request is proxied and not stored", async () => {
  const s = setup();
  const r = await worker.fetch(get("https://papertok.zadcode.com/v1/audio/1/0.mp3", { range: "bytes=0-99" }), ENV, ctx);
  assert.equal(r.headers.get("x-edge-cache"), "MISS");
  assert.equal(s.cache.store.size, 0);
  assert.equal(s.calls[0].headers.get("range"), "bytes=0-99");
});

test("non-/v1 paths go to the static assets", async () => {
  setup();
  const r = await worker.fetch(get("https://papertok.zadcode.com/index.html"), { ...ENV, ASSETS: { fetch: async () => new Response("app") } }, ctx);
  assert.equal(await r.text(), "app");
});
