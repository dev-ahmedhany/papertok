# edge/: the Cloudflare Worker in front of PaperReels

`papertok-worker.js` routes `/v1/*`:

| Path | Goes to | Cached |
|---|---|---|
| `/v1/auth/*`, `/v1/me`, `/v1/me/*` | accounts service (`ACCOUNTS_ORIGIN`, 127.0.0.1:8791 behind Caddy) | never |
| `GET /v1/audio/*` | feed API (`API_ORIGIN`, 127.0.0.1:8787 behind Caddy) | 1 year, immutable |
| `GET /v1/feed/*`, `/v1/feeds`, `/v1/tracks`, `/v1/reel/*` | feed API | 60 s, **not** when the request has `Authorization` |
| everything else in `/v1/*` (healthz, …) | feed API | never |
| anything outside `/v1/` | static Flutter app (`ASSETS`) | by Cloudflare assets |

- To the accounts service the Worker adds `X-Edge-Secret` (secret `EDGE_SECRET`) and `X-Client-IP` (`CF-Connecting-IP`), and **removes** any copies the client sent. `EDGE_SECRET` must equal `ACCOUNTS_EDGE_SECRET` in `~/.papertok-accounts.env`.
- Only 200 responses are stored; a 429 or an error is never cached. Range requests are answered from the cache if possible but never stored.
- **The Cache API only works on a zone custom domain.** On `*.workers.dev` the Worker detects the host and skips caching (response header `x-edge-cache: SKIP`); everything else behaves the same. On a custom domain you will see `x-edge-cache: MISS` then `HIT`.
- Plan: `papertok.zadcode.com` (app + `/v1/*`) and `api.papertok.zadcode.com` (API for the store apps). The routes are commented in `wrangler.jsonc`.

## Test (offline)

    cd edge && node --test

## Deploy (not done yet, by hand)

1. On the server: add `deploy/accounts/Caddyfile.example` to Caddy and start the accounts unit (`deploy/accounts/papertok-accounts.service`).
2. `npx wrangler secret put EDGE_SECRET --config edge/wrangler.jsonc` (same value as `ACCOUNTS_EDGE_SECRET`).
3. Build the web app, then `npx wrangler deploy --config edge/wrangler.jsonc`.

`.github/workflows/deploy-web.yml` still deploys `tool/wrangler.jsonc` (assets only, no Worker script). To use this Worker from CI, change its `--config` to `edge/wrangler.jsonc` and add `EDGE_SECRET` as a Worker secret (set once, it persists).

## Note: not merged with the live Worker

This file was written from the routing/caching rules, not copied from the Worker that is live today. Diff it against the live one (dashboard → Workers → papertok → Edit code) before deploying, and keep anything extra the live one does.
