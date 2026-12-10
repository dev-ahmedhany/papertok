# PaperTok — SPEC (the contract every agent builds against)

> TikTok for research papers. A vertical swipe feed where each trending or brand-new paper plays as a
> ~30-second **native Flutter animation** ("reel"): hook → key points → a number → why it matters.
> No video files: the reel is JSON scenes and Flutter performs them.

Built overnight 2026-12-10/11 by 6 parallel AI agents for the workshop
"From Idea to Working App in Two Hours: Hands-On Flutter with an AI Coding Agent" (Ahmed Hany, CEO Zad Code).

## 1. Repo layout & ownership (one owner per folder — never edit another agent's folder)

| Path | Owner | What |
|---|---|---|
| `SPEC.md`, `AGENTS.md`, `fixtures/` | coordinator | this contract, shared rules, sample data |
| `backend/ingest/` | agent 1 — Ingest | fetch Hot / Trending / New papers into SQLite |
| `backend/reels/` | agent 2 — Reel writer | write + validate reel JSON for every ingested paper |
| `backend/api/`, `backend/deploy/` | agent 3 — API & deploy | HTTP API, chaos switch, systemd + Caddy on this server |
| `app/` (except `app/lib/observability/`) | agent 4 — Flutter app | feed, player, animated scenes |
| `.github/`, `app/lib/observability/`, `docs/pipeline.md` | agent 5 — Pipeline | Sentry, CI, Cloudflare auto-deploy |
| `showcase/` | agent 6 — Showcase | promo video (Remotion) + store screenshots |

Shared runtime data: `backend/data/` (SQLite db `papertok.db`, `reels/<paper_id>.json`, `chaos.json`) — **gitignored**.
Python: one venv at `backend/.venv` (Python 3, `pip install -r backend/requirements.txt`; each agent appends its deps).

## 2. Sources (all real, all verified 2026-12-10)

| Feed id | Title in app | Source | Notes |
|---|---|---|---|
| `hot` | "Hot on alphaXiv" | alphaXiv MCP `get_hot_feed` (`https://api.alphaxiv.org/mcp/v1`, JSON-RPC over HTTP, header `Authorization: Bearer $ALPHAXIV_API_KEY`, `accept: application/json, text/event-stream`; response is SSE `data: {...}` lines; `result.content[0].text` is JSON `{"papers":[{"universal_paper_id":"2612.12474"}]}`) | 30-day hot ranking. Key is in `~/.papertok.env` (never print it, never commit it). Credit "Hot on alphaXiv" in the UI. |
| `trending` | "Trending today" | `https://huggingface.co/api/daily_papers?limit=100` (public) | `paper.id`, `paper.title`, `paper.summary`, `paper.upvotes`, `paper.authors[].name`, `publishedAt` |
| `new` | "New" | arXiv API `https://export.arxiv.org/api/query?search_query=cat:<cat>&sortBy=submittedDate&sortOrder=descending&max_results=<n>` (Atom XML) | ≥ 3 s between arXiv requests. Metadata for alphaXiv ids also comes from arXiv: `id_list=<id1>,<id2>,…` (batch ≤ 50). |

Tracks (the DevFest tracks) — every paper gets exactly one `track` from its primary category:

| track id | title | arXiv categories |
|---|---|---|
| `ai` | AI | cs.AI, cs.LG, cs.CL, cs.CV, stat.ML |
| `security` | Security | cs.CR |
| `cloud` | Cloud | cs.DC, cs.NI, cs.PF |
| `apps` | Apps & Software | cs.SE, cs.HC, cs.PL |
| `robotics` | Robotics | cs.RO |
| `science` | Science | everything else |

## 3. Database (SQLite `backend/data/papertok.db`, owned by agent 1; others read)

```sql
CREATE TABLE IF NOT EXISTS papers (
  id TEXT PRIMARY KEY,            -- arXiv id without version, e.g. 2612.12474
  title TEXT NOT NULL,
  authors TEXT NOT NULL,          -- JSON array of names
  abstract TEXT NOT NULL,
  primary_category TEXT NOT NULL, -- e.g. cs.CL
  categories TEXT NOT NULL,       -- JSON array
  track TEXT NOT NULL,            -- ai | security | cloud | apps | robotics | science
  published TEXT NOT NULL,        -- ISO date YYYY-MM-DD
  hf_upvotes INTEGER,             -- NULL unless from Hugging Face
  fetched_at TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS feed_entries (
  feed TEXT NOT NULL,             -- hot | trending | new
  paper_id TEXT NOT NULL REFERENCES papers(id),
  rank INTEGER NOT NULL,          -- 0 = top
  fetched_at TEXT NOT NULL,
  PRIMARY KEY (feed, paper_id)
);
```
Each ingest run replaces a feed's rows atomically (one transaction per feed). `new` keeps the newest 15 per track.

## 4. Reel JSON — schema 1 (files `backend/data/reels/<paper_id>.json`, written by agent 2)

```json
{
  "schema": 1,
  "paper_id": "2612.12474",
  "lang": "en",
  "title": "Original paper title",
  "authors": ["First Author", "Second Author", "Third Author"],
  "more_authors": 7,
  "track": "ai",
  "category": "cs.CL",
  "published": "2026-12-08",
  "accent": "violet",
  "emoji": "🧠",
  "scenes": [
    {"type": "hook",    "text": "What if a 1B model could out-reason models 100× its size?", "ms": 3500},
    {"type": "point",   "icon": "psychology", "title": "The trick", "text": "It practises on its own mistakes before answering.", "ms": 5000},
    {"type": "stat",    "value": "98.5%", "label": "accuracy on grade-school math", "ms": 4000},
    {"type": "compare", "before_label": "Before", "before": "Bigger model, more GPUs", "after_label": "Now", "after": "Smarter training, tiny model", "ms": 5000},
    {"type": "steps",   "title": "How it works", "items": ["Try", "Check", "Learn", "Repeat"], "ms": 5000},
    {"type": "why",     "text": "Strong reasoning on a phone, offline, for free.", "ms": 4500},
    {"type": "outro",   "text": "Read the paper", "ms": 3000}
  ],
  "links": {
    "arxiv": "https://arxiv.org/abs/2612.12474",
    "pdf": "https://arxiv.org/pdf/2612.12474",
    "alphaxiv": "https://www.alphaxiv.org/abs/2612.12474"
  }
}
```
Rules (the validator in `backend/reels/` enforces all of them; the app may rely on them):
- `scenes`: 5–7 items; first is `hook`, last is `outro`; total `ms` 22 000–38 000; each `ms` 2 500–7 000.
- Allowed `type`s in schema 1: `hook`, `point`, `stat`, `compare`, `steps`, `why`, `outro` — exactly these fields, all strings except `ms` (int) and `items` (array).
- Lengths: `hook.text` ≤ 90 · `point.title` ≤ 28, `point.text` ≤ 120 · `stat.value` ≤ 10, `stat.label` ≤ 60 · `compare.*_label` ≤ 12, `compare.before/after` ≤ 70 · `steps.title` ≤ 28, `steps.items` 2–4 × ≤ 24 · `why.text` ≤ 140 · `outro.text` ≤ 40.
- `icon` ∈ `psychology, memory, bolt, speed, security, lock, cloud, hub, science, insights, smart_toy, visibility, translate, code, bug_report, rocket_launch, savings, eco, health_and_safety, school, groups, auto_graph, functions, image, mic, videocam, public, lightbulb, warning, check_circle`.
- `accent` ∈ `violet, teal, amber, rose, sky, lime` · `emoji`: one emoji.
- `stat` only with a number that is **in the abstract** (never invent numbers); no stat → use another `point`.
- Plain English a first-year student understands; no LaTeX, no markdown, no "this paper".
- `authors`: first 3 names; `more_authors`: count of the rest (0 if none).

**Chaos (the planned live bug):** when `backend/data/chaos.json` is `{"new_scene_type": true}`, the API inserts one extra scene of a NEW type before `why`:
`{"type": "quote", "text": "<≤120 chars, a real sentence from the abstract>", "by": "<first author>", "ms": 4000}`.
App v1 does not know `quote` (see §6). Default: off.

## 5. HTTP API (agent 3) — base `${API_BASE}` = `/v1` on the public host

All JSON, GET only, CORS `*`, `Cache-Control: public, max-age=60`, per-IP limit 120 req/min (429 JSON `{"error":"rate_limited"}`).

| Route | Response |
|---|---|
| `GET /v1/healthz` | `{"ok": true, "papers": 412, "reels": 168, "chaos": false}` |
| `GET /v1/feeds` | `[{"id":"hot","title":"Hot on alphaXiv","subtitle":"Most discussed this month"},{"id":"trending","title":"Trending today","subtitle":"Hugging Face upvotes"},{"id":"new","title":"New","subtitle":"Submitted this week"}]` |
| `GET /v1/tracks` | `[{"id":"ai","title":"AI"}, … , {"id":"science","title":"Science"}]` |
| `GET /v1/feed/{feed}?track=<id>&cursor=<int>&limit=<1..20>` | `{"items": [<reel>, …], "next_cursor": 10}` (`next_cursor` null at the end). Only papers that HAVE a valid reel, in feed rank order. `track` optional. Each item = the reel JSON from §4 plus `"feed_rank": 3` and, for trending, `"upvotes": 57`. |
| `GET /v1/reel/{paper_id}` | one reel (404 `{"error":"not_found"}`) |

Local dev: `http://127.0.0.1:8787/v1/...`. Public host: see `backend/deploy/` (agent 3).

## 6. Flutter app (agent 4) — Flutter 3.50 stable, web first (Android/iOS also build)

- Packages allowed: `http`, `flutter_animate`, `shared_preferences`, `url_launcher`, `flutter_tts`, `google_fonts`; `sentry_flutter` is added by agent 5. Nothing else without the coordinator.
- `--dart-define=API_BASE=https://…/v1` (default `http://127.0.0.1:8787/v1`).
- Screens: **Feed** = full-screen vertical `PageView` of reels; top: feed tabs (Hot / Trending / New) + track chips; each page = **ReelPlayer**.
- **ReelPlayer**: story-style segmented progress bars (one per scene), auto-advance by `ms`, tap right/left = next/previous scene, long-press = pause, end of reel → gentle prompt "swipe up". Header: emoji + track + "Hot on alphaXiv #3" / "▲ 57" badge. Footer: title, authors, buttons (Read on arXiv, Discuss on alphaXiv, Save, Share).
- **One widget per scene type**, all animated with `flutter_animate`, 60 fps, accent-coloured:
  `hook` word-by-word kinetic text · `point` icon pop + title slide + text fade · `stat` count-up of the number · `compare` two cards sliding from opposite sides with ✗ / ✓ (icons + text, never colour alone) · `steps` items appearing one by one along a line · `why` big quote-style text · `outro` buttons pulse.
- Voice (optional toggle): `flutter_tts` reads each scene.
- Accessibility: every scene has `Semantics(liveRegion: true, label: <the text>)`; respects `MediaQuery.disableAnimations` (fades only); pause works with keyboard (space) on web; text never relies on colour alone.
- **v1 deliberately has no fallback for unknown scene types**: the scene switch ends with
  `throw UnsupportedError('Unknown scene type: $type');` — stable message (one Sentry issue, not hundreds). This is the planned live bug; do NOT "fix" it in v1. The fix (live, on stage) adds a `quote` scene + a safe fallback.
- Tests: JSON parsing (fixtures), scene durations, a widget smoke test per scene type.
- Saved reels: `shared_preferences` list of ids.

## 7. Pipeline (agent 5)

- GitHub repo (public): `dev-ahmedhany/papertok`. Workflows: `ci.yml` (on PR + push: `flutter analyze`, `flutter test`), `deploy-web.yml` (on push to main: build web with `--dart-define=API_BASE` + `SENTRY_DSN` + `SENTRY_RELEASE`, fail if any file in `build/web` > 25 MiB, `--pwa-strategy=none` so phones never get stuck on an old build, deploy to Cloudflare Pages project `papertok` with `cloudflare/wrangler-action`, upload source maps to Sentry).
- Secrets the owner adds: `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `SENTRY_AUTH_TOKEN`, `SENTRY_DSN`, `API_BASE`.
- Sentry: `app/lib/observability/` — `SentryFlutter.init` with `release` = `papertok@<version>+<build>`, `environment` = `production` only for release web builds; **debug/profile builds never send**; errors keep stable messages.
- `docs/pipeline.md`: setup steps + the "Sentry → AI fix" loop (Sentry MCP `https://mcp.sentry.dev/mcp` → agent reads the issue → failing test → fix → PR → auto-deploy).

## 8. Showcase (agent 6)

- `showcase/promo/`: Remotion project, 1080×1920, 20–30 s vertical promo built from real reels + real app screenshots. No music. Note: Remotion is free for individuals and companies ≤ 3 people; larger companies need a license.
- `showcase/screenshots/`: Playwright drives the real web build at phone size → 5 store screenshots with device frame + one-line caption (Google Play 1080×1920 and App Store 1290×2796).
