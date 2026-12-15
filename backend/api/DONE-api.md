# Presenter commands (live finale: the `quote` scene bug)

Run on the server, from `~/papertok`. Dry-run on 2026-12-10 through the HTTPS address: on → 10 of 10 reels got one `quote` scene; off → 0.

```bash
API=https://papertok-api.91-98-12-214.sslip.io/v1

# 1. ON — every reel gets a `quote` scene before `why`
backend/.venv/bin/python -m backend.api.chaos on

# 2. CHECK — count of quote scenes in one feed page (10 = chaos is live; 0 = off)
curl -s "$API/feed/hot?limit=10" | grep -o '"type":"quote"' | wc -l
curl -s $API/healthz            # shows "chaos":true

# 3. OFF — back to normal
backend/.venv/bin/python -m backend.api.chaos off
curl -s "$API/feed/hot?limit=10" | grep -o '"type":"quote"' | wc -l   # 0
```
Timing: feeds change at once on the server, but clients may cache a feed for 60 s, and `/v1/reel/{id}` for 1 hour.
So reload the app (or wait a minute) after `on`/`off`. The app should load reels from the feed, not from `/reel/{id}`, for this demo.

---

# DONE — API & deploy (agent 3)

## What works
- `backend/api/app.py` — FastAPI app, SPEC §5: `/v1/healthz`, `/feeds`, `/tracks`, `/feed/{feed}` (track, cursor, limit 1..20, clamped), `/reel/{id}`.
  CORS `*`, `Cache-Control: public, max-age=60` on 200s (**`/v1/reel/{id}`: `max-age=3600`**; note a chaos flip is therefore visible on `/reel` only after clients' cache expires — the feeds show it within 60 s), JSON 404 `{"error":"not_found"}`, bad params → 400 `{"error":"bad_request"}`.
- Feeds only contain papers whose reel file passes `backend.reels.validate.validate_reel` (cached per file mtime). Trending items get `upvotes`, all items `feed_rank`.
- Rate limit per IP: env `PAPERTOK_RATE_LIMIT`, default **3000/min** (venue Wi-Fi = one IP). Global safety cap: env `PAPERTOK_GLOBAL_LIMIT`, default 30000/min over all IPs. Over either → 429 `{"error":"rate_limited"}`. The counter lives in `backend/data/ratelimit.db`, so both workers share it
  (shared by both workers, no fsync per request). Real IP from `X-Forwarded-For` only when the peer is 127.0.0.1 (Caddy).
- Chaos: `backend/.venv/bin/python -m backend.api.chaos on|off|status` (file `backend/data/chaos.json`). When on, each served reel gets a
  `quote` scene before `why` (real abstract sentence ≤120 chars, `by` = first author, 4000 ms). Stored reel files are never modified. `healthz.chaos` reflects it.
- Tests: `backend/.venv/bin/python -m pytest backend/api -q` → 15 passed (temp db, fixtures, chaos on/off, rate limit).
- Deploy: `backend/deploy/` has `papertok-api.service` (uvicorn, 2 workers, Restart=always), `papertok-ingest.service` + `.timer` (hourly `python -m backend.ingest run`),
  `Caddyfile` (`caddy validate` OK), `README.md`. Services are installed in `~/.config/systemd/user` and running; the timer is enabled.

## Run it
    systemctl --user status papertok-api papertok-ingest.timer
    curl -s 127.0.0.1:8787/v1/healthz
    journalctl --user -u papertok-api -f

## Live output (from the running service)
    $ curl -s 127.0.0.1:8787/v1/healthz
    {"ok":true,"papers":257,"reels":40,"chaos":false}
    $ curl -s 127.0.0.1:8787/v1/reel/nope
    {"error":"not_found"}
    $ curl -s "127.0.0.1:8787/v1/feed/trending?limit=1"   # (scenes shortened)
    {"schema":1,"paper_id":"2612.13504","title":"What Memory Do World Models Need?", ... "feed_rank":25,"upvotes":16}  next_cursor: 1
    $ python -m backend.api.chaos on  →  healthz "chaos":true  →  hot feed reel scenes: ... quote ("Yet the community has studied reconstruction and generation as separate tasks.", by "Atlas Team"), why ...

## Left for the coordinator
- Install `backend/deploy/Caddyfile` as root and pick the public host (`PAPERTOK_API_HOST`); see `backend/deploy/README.md`. No sudo here, so public HTTPS is not live.
- `backend/requirements.txt` is shared; I added `fastapi` and `uvicorn`.
- Reels need no restart: the API picks up new files and chaos changes immediately (clients cache 60 s).

## Load test (review #1) — 100 clients, one IP, through https://papertok-api.91-98-12-214.sslip.io/v1, 60 s
Script: each client loads feeds+tracks, then pages a feed (limit 10) and opens 3 reels per page, with a pause between swipes. Cache disabled on the client.

| Run | Pace per client | Requests | Result |
|---|---|---|---|
| Heavy (swipe every 0.5–1.5 s) | ~58 req/min each, 5,800/min total | 5,877 | 3000 × 200, then 2877 × 429. This is the 3000/min per-IP cap working as designed. It is about 5× real use. |
| Realistic (swipe every 3–7 s) | ~12 req/min each, ~1,200/min total | 1,504 | **0 errors, all 200.** p50 17 ms, p95 1162 ms, p99 1824 ms. After the first 5 s: p50 15 ms, p95 33 ms, p99 406 ms. |

The high p95 comes from the first ~5 s, when 100 clients connect at once (TLS handshakes plus cold connections). Steady state is fast.
The same run against 127.0.0.1 gave p50 7 ms, p95 16 ms after the first 5 s. Fixes made on the way: no fsync in the limiter db, cache warm-up at startup, uvicorn `--timeout-keep-alive 30` (one client saw a dropped idle keep-alive connection with the 5 s default).
If real use is heavier than ~3000 requests/min from the venue IP, raise it: add `Environment=PAPERTOK_RATE_LIMIT=10000` to `papertok-api.service`.

## Audio (Kokoro MP3 per scene)
- Files: `backend/data/audio/{paper_id}/{i}.mp3` (i = scene index in the stored reel) + `backend/data/audio/index.json` = `{"<paper_id>": {"<i>": <ms>}}`. Already gitignored via `backend/data/`.
- Every original scene with an index entry gets `"audio": "audio/<id>/<i>.mp3"` (relative to `/v1`) and `"audio_ms"`, in feeds and `/v1/reel/{id}`. Added before chaos, so the `quote` scene gets none and later scenes keep their stored index.
- `GET /v1/audio/{paper_id}/{i}.mp3` → `audio/mpeg`, `Cache-Control: public, max-age=31536000, immutable`, CORS `*`; 404 JSON if missing or the name is not exactly `<digits>.mp3`.
- `index.json` is re-read when its mtime changes (no restart). Missing or broken → reels are served exactly as before.
- Note: `/v1/reel/*` is cached 1 h by clients, so a reel fetched before its audio landed will not show audio until that cache expires. Feeds refresh within 60 s.

## Wave 5: scene catalog, level downgrade, force update

- Scene types live in `catalog/scenes/<family>.json` (contract: `~/coord/wave5-catalog-spec.md`); loader `backend/reels/catalog.py`,
  `backend/reels/validate.py` builds every scene check from it (`check_catalog()` self-tests definitions, samples and fallbacks).
- `/v1/reel/{id}` and `/v1/feed/...` take `?sv=<scene level>` (absent/invalid = 0). Scenes newer than `sv`, disabled or unknown are
  replaced by their rendered fallback (unknown / no fallback: dropped; `audio`, `audio_ms` stay). Header `X-Scene-Level: min(sv, catalog max)`.
  The chaos quote is level 1, so old clients see it as a "From the abstract" point; the app sends `sv=1` to see the quote.
- `GET /v1/app-config?platform=android|ios|web&build=N` -> `{min_build, latest_build, url, message:{title, body}}` from `backend/data/app-config.json`.
  `python -m backend.api.appconfig show|set --platform P --min-build N --latest-build M [--store-live yes|no] [--message TEXT --lang L] [--clear-message --lang L]` (refuses min > latest, atomic write). The app gets `message` as plain text in its own language, or "" (its localized default).
- `python tool/gen_catalog.py` regenerates `app/lib/scenes/catalog.g.dart`; `tool/tests/test_gen_catalog.py` fails when it is stale.

## Interest links (wave 5)

- `catalog/interests/<slug>.json` + `backend/interests.py` (`load`, `get`, `definition`, `enabled`, `match`; whole-word keywords; reserved
  words; `sources.openalex_field`). A slug is permanent: retire with `"disabled": true`.
- API: `GET /v1/interests`, `GET /v1/interest/{slug-or-alias}` (404 unknown/disabled), `GET /v1/interest/{slug}/feed?cursor&limit&sv`
  (newest first, any source). Every reel has `source` + `paper_url` and a `notice` that starts "AI summary and voice."; medRxiv
  adds "Preprint, not peer reviewed. Not medical advice."; OpenAlex in a health interest adds "Not medical advice.". CLI: `python -m backend.api.interests list|show <slug>`.
- Accounts: `GET/PUT /v1/me/interests`; `sv` on For you / `/v1/recommend` (papers from other sources only for sv >= 2; reels are
  fetched with that `sv`); with < 3 likes the centroid of the interests' papers seeds the taste (also `interests` in the anonymous body).
- The db may be older than the ingest migration: every new column/table is optional.

## Voice rules (wave 7)
- `audio` is added to a scene only when its clip FILE exists, `index.json` lists it, and the clip was made from the scene's
  current text (`audio/<id>/hashes.json`; a clip with no hash is trusted). The URL is `audio/<id>/<i>.mp3?v=<text hash>`,
  so a re-voiced clip never collides with a year-long cached copy. The hash code mirrors `~/voice-gen/gen.py` (`backend/api/voice.py`).
- `/v1/feed/*`, `/v1/interest/*/feed` and the interest `reels`/`ready` count serve only reels whose every spoken scene has
  a clip. `/v1/reel/{id}` still serves any stored reel (gaps simply have no audio). With no `audio/index.json` at all nothing is held back.

## Archives
`GET /v1/archives` -> `[{"id":"cs","title":"Computer Science","reels":532}, ...]` (ids from `backend/ingest/config.py` ARXIV_TRACKS; `reels` = papers with `papers.arxiv_track` = id that have a valid, fully voiced reel; cached 30 s). `GET /v1/feed/{feed}?archive=<id>` filters any feed (unknown id -> 404, combines with `track`).

## Hardening (wave 8)
- `/v1/healthz` -> `{ok, papers, reels, voiced_reels, unvoiced_reels, last_ingest, chaos}` (reel counts cached 30 s; `voiced_reels` = reels feeds serve).
- Feeds build only the page they return; "is this reel fully voiced" is cached per reel and recomputed when the reel, `audio/index.json`, the clip folder or `hashes.json` changes. `/v1/feed/new` went from ~630 ms to ~80 ms CPU.
- `backend/api/tests/test_fuzz.py`: every endpoint x every query param x ~30 hostile values, odd path parts, methods, headers, and broken db/reel/index files: never a 5xx.
