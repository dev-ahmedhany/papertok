# DONE — API & deploy (agent 3)

## What works
- `backend/api/app.py` — FastAPI app, SPEC §5: `/v1/healthz`, `/feeds`, `/tracks`, `/feed/{feed}` (track, cursor, limit 1..20, clamped), `/reel/{id}`.
  CORS `*`, `Cache-Control: public, max-age=60` on 200s, JSON 404 `{"error":"not_found"}`, bad params → 400 `{"error":"bad_request"}`.
- Feeds only contain papers whose reel file passes `backend.reels.validate.validate_reel` (cached per file mtime). Trending items get `upvotes`, all items `feed_rank`.
- Rate limit 120 req/min per IP → 429 `{"error":"rate_limited"}`. The counter lives in `backend/data/ratelimit.db`, so both workers share it
  (verified: 130 requests → 120×200 then 10×429). Real IP from `X-Forwarded-For` only when the peer is 127.0.0.1 (Caddy).
- Chaos: `backend/.venv/bin/python -m backend.api.chaos on|off|status` (file `backend/data/chaos.json`). When on, each served reel gets a
  `quote` scene before `why` (real abstract sentence ≤120 chars, `by` = first author, 4000 ms). Stored reel files are never modified. `healthz.chaos` reflects it.
- Tests: `backend/.venv/bin/python -m pytest backend/api -q` → 11 passed (temp db, fixtures, chaos on/off, rate limit).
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
