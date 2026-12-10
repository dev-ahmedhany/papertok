// PaperReels edge Worker.
//
//   /v1/auth/*  /v1/me  /v1/me/*   -> accounts service  (env.ACCOUNTS_ORIGIN, port 8791 behind Caddy)
//   everything else under /v1/*     -> feed API           (env.API_ORIGIN, port 8787 behind Caddy)
//   anything not under /v1/         -> static app         (env.ASSETS, the Flutter web build)
//
// Caching (Cloudflare Cache API, only on a zone custom domain such as papertok.zadcode.com;
// on *.workers.dev the Cache API does nothing, so we skip it there and just proxy):
//   GET /v1/audio/*                     1 year, immutable
//   GET /v1/feed/* /v1/feeds /v1/tracks /v1/reel/*   60 s, never when the request has an Authorization header
//   only 200 responses are stored; Range requests are served from the cache when possible but never stored.
//
// Config (see edge/wrangler.jsonc): vars API_ORIGIN, ACCOUNTS_ORIGIN; secret EDGE_SECRET
// (must equal ACCOUNTS_EDGE_SECRET of the accounts service).

const DEFAULT_API_ORIGIN = "https://papertok-api.91-98-12-214.sslip.io";

const AUDIO_CC = "public, max-age=31536000, immutable";
const FEED_CC = "public, max-age=60";

export function isAccountsPath(p) {
  return p.startsWith("/v1/auth/") || p === "/v1/me" || p.startsWith("/v1/me/");
}

/** "audio" | "feed" | null: what the Cache API may store for a GET on this path. */
export function cacheKind(p) {
  if (p.startsWith("/v1/audio/")) return "audio";
  if (p === "/v1/feeds" || p === "/v1/tracks" || p.startsWith("/v1/feed/") || p.startsWith("/v1/reel/")) return "feed";
  return null;
}

function json(status, error) {
  return new Response(JSON.stringify({ error }), {
    status,
    headers: { "content-type": "application/json", "access-control-allow-origin": "*", "cache-control": "no-store" },
  });
}

function withHeader(resp, name, value) {
  const out = new Response(resp.body, resp);
  out.headers.set(name, value);
  return out;
}

async function proxy(request, origin, edgeSecret) {
  const url = new URL(request.url);
  const target = new URL(url.pathname + url.search, origin);
  const headers = new Headers(request.headers);
  // Never trust these from the outside; only we may set them.
  headers.delete("x-edge-secret");
  headers.delete("x-client-ip");
  if (edgeSecret) {
    headers.set("x-edge-secret", edgeSecret);
    const ip = request.headers.get("cf-connecting-ip");
    if (ip) headers.set("x-client-ip", ip);
  }
  const init = { method: request.method, headers, redirect: "manual" };
  if (request.method !== "GET" && request.method !== "HEAD") {
    init.body = request.body;
    init.duplex = "half"; // required by Node/undici for streamed bodies; Workers accept it
  }
  return fetch(new Request(target, init));
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);
    const path = url.pathname;

    if (path !== "/v1" && !path.startsWith("/v1/")) {
      return env.ASSETS ? env.ASSETS.fetch(request) : json(404, "not_found");
    }

    if (isAccountsPath(path)) {
      if (!env.ACCOUNTS_ORIGIN) return json(503, "accounts_not_configured");
      return proxy(request, env.ACCOUNTS_ORIGIN, env.EDGE_SECRET); // never cached
    }

    const origin = env.API_ORIGIN || DEFAULT_API_ORIGIN;
    const kind = request.method === "GET" ? cacheKind(path) : null;
    const onWorkersDev = url.hostname.endsWith(".workers.dev");
    const cache = typeof caches !== "undefined" ? caches.default : null;
    const cacheable = kind && cache && !onWorkersDev && !(kind === "feed" && request.headers.has("authorization"));
    if (!cacheable) {
      const resp = await proxy(request, origin, null);
      return kind ? withHeader(resp, "x-edge-cache", "SKIP") : resp;
    }

    // Same key for everybody: plain GET of path + query, no headers.
    const key = new Request(url.origin + path + url.search, { method: "GET" });
    try {
      const range = request.headers.get("range");
      const hit = await cache.match(range ? new Request(key, { headers: { range } }) : key);
      if (hit) return withHeader(hit, "x-edge-cache", "HIT");
    } catch (_) {
      /* cache unavailable: fall through to the origin */
    }

    const resp = await proxy(request, origin, null);
    if (resp.status !== 200 || request.headers.has("range")) return withHeader(resp, "x-edge-cache", "MISS");

    const stored = new Response(resp.body, resp);
    stored.headers.set("cache-control", kind === "audio" ? AUDIO_CC : FEED_CC);
    stored.headers.delete("set-cookie");
    try {
      ctx.waitUntil(cache.put(key, stored.clone()));
    } catch (_) {
      /* ignore: serving without caching is fine */
    }
    return withHeader(stored, "x-edge-cache", "MISS");
  },
};
