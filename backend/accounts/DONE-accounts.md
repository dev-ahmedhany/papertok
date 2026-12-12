# DONE — PaperReels accounts service (`backend/accounts`)

Separate FastAPI service (not `backend/api`), SQLite `backend/data/accounts.db`, port 8791 later.

    backend/.venv/bin/pip install -r backend/accounts/requirements.txt     # adds pyjwt[crypto] (JWKS + FCM OAuth) and fastembed (For you; ONNX, CPU, no torch)
    backend/.venv/bin/python -m pytest backend/accounts -q                 # 65 tests, offline
    backend/.venv/bin/uvicorn backend.accounts.app:create_app --factory --host 127.0.0.1 --port 8791
    backend/.venv/bin/python -m backend.accounts.daily_push [--dry-run] [--hour 9]

## Env vars the presenter must provide
| Var | Needed for | Notes |
|---|---|---|
| `ZEPTOMAIL_TOKEN` | email code sign-in | ZeptoMail "Send Mail token" (with or without the `Zoho-enczapikey ` prefix). Sender is `no-reply@zadcode.com` (must be a verified ZeptoMail domain). Unset → `POST /v1/auth/email/start` answers 503 `mail_not_configured`. |
| `GOOGLE_CLIENT_IDS` | Google sign-in | comma list: Android, iOS and Web OAuth client ids. Unset → 503. |
| `APPLE_AUDIENCES` | Apple sign-in | comma list: `com.zadcode.paperreels` (+ the services id later). Unset → 503. |
| `FCM_SERVICE_ACCOUNT` | daily push | path to the Firebase service-account JSON. Unset/unreadable → dry run (logs only, records nothing). |
| `PAPERTOK_DB` | For you | papers db (`papertok.db`); reels are looked up in `reels/` next to it. Default `backend/data/papertok.db`. |
| `FASTEMBED_CACHE` | optional | where the bge model files live; default `backend/data/models/fastembed` (first run downloads ~130 MB). |
| `ACCOUNTS_DATA_DIR` | optional | default `backend/data`. |
| `PAPERTOK_API_BASE` | optional | where daily_push reads the Hot feed; default `http://127.0.0.1:8787/v1`. |
| `ACCOUNTS_EDGE_SECRET` | optional | if a Cloudflare Worker fronts this service: `X-Client-IP` is trusted only when `X-Edge-Secret` matches. Without it the IP is the first `X-Forwarded-For` entry, or the peer. |

Nothing secret is stored in git or logged. Apple also needs the Sign in with Apple capability in the app; Google needs the three client ids created in the Google console.

## API (JSON, CORS `*`, `Cache-Control: no-store`)
| Route | |
|---|---|
| `POST /v1/auth/email/start {email}` | 6-digit code by mail, valid 10 min. 3 per email/hour and 20 per IP/hour → 429. Same answer whether or not the email has an account. |
| `POST /v1/auth/email/verify {email, code}` | 5 tries per code (then 429 `too_many_tries`, even for the right code), single use → session |
| `POST /v1/auth/google {id_token}` | RS256 against Google's JWKS, `aud` ∈ `GOOGLE_CLIENT_IDS`, `iss` accounts.google.com (both forms), `email_verified` required |
| `POST /v1/auth/apple {identity_token, name?}` | RS256 against Apple's JWKS, `aud` ∈ `APPLE_AUDIENCES`, `iss` https://appleid.apple.com. Private-relay emails accepted; later sign-ins without an email match by Apple `sub` |
| session | `{"token":"pr_…","expires_at":<epoch>,"account":{id,email,name}}`; token stored only as sha256, valid 180 days, sent as `Authorization: Bearer pr_…` |
| `GET /v1/me` / `DELETE /v1/me` | profile + providers / **hard delete** of the account, sessions, devices, saved papers, identities (SQLite `secure_delete` on) |
| `GET/PUT /v1/me/saved {paper_ids[]}` | ordered list, replace semantics, de-duplicated, max 500 |
| `POST /v1/me/devices {fcm_token, platform: android\|ios, tz}` / `DELETE /v1/me/devices/{token}` | tz = IANA name (e.g. `Africa/Cairo`); a token moves to the newest account that registers it |
Errors: `{"error": "<code>"}` with 400/401/403/404/429/502/503. 401 `bad_session`, 401 `bad_token`.

Accounts are matched by **verified email** (lower-cased), so Google + Apple + email for the same address = one account (separate sessions). Caveat: Apple "Hide My Email" gives a relay address, so that person only merges if they used the same relay address elsewhere.

## Daily push
`python -m backend.accounts.daily_push` reads the #1 item of `GET {PAPERTOK_API_BASE}/feed/hot?limit=1` and sends
`Today's #1: <title>` (notification title "PaperReels", data `{paper_id}`) through FCM HTTP v1 (service-account OAuth, no extra library).
- At most once per device per local day (the device's `tz`); a failed send is retried on the next run.
- `UNREGISTERED`/404 from FCM → the token is deleted. Other errors keep the token.
- `--hour 9` with an hourly timer = 09:00 local time on every device; without `--hour` any run may push.
- No credentials (or `--dry-run`): logs masked tokens only and records nothing, so a later real run still sends.

## Likes + "For you" (wave 2)
| Route | |
|---|---|
| `POST /v1/me/likes/{paper_id}` · `DELETE …` · `GET /v1/me/likes` | idempotent; GET is newest first `{"paper_ids":[…]}`; max 2000 likes |
| `PUT /v1/me/topics {tracks[]}` · `GET /v1/me/topics` | cold start picks; each of ai, security, cloud, apps, robotics, science |
| `GET /v1/me/for-you?limit=10&cursor=` | `{"items":[reel…], "next_cursor": n\|null}`; the items are the reels exactly as `GET {PAPERTOK_API_BASE}/reel/{id}` serves them (audio fields included). `limit` 1..20 |

How it ranks (`foryou.py`, pure functions):
- Candidates: papers published in the last 14 days that have a reel file, minus liked and saved ones.
- Taste vector = sum of liked papers' vectors weighted 0.5^(age/7 days), normalised. Score = cosine × 0.6 + freshness × 0.2 + hotness × 0.2. Freshness: 1 today → 0 at 14 days. Hotness: 1/(1+rank/10) for the better of the Hot and Trending rank (0 if in neither).
- **One deliberate deviation:** the cosine is min-max stretched across the candidates to 0..1 before the 0.6 weight, because raw bge cosines sit in a narrow band (about 0.5-0.8) and would be drowned out by freshness and hotness. `STRETCH_COSINE = False` in `foryou.py` gives the literal formula.
- Never more than 3 papers of the same track in a row (greedy re-order; if only one track is left it goes through).
- Cold start (no likes with a vector): chosen topics first, then the rest; each group in Trending order, papers outside Trending last (fresh + hot).
- Paging: the ranked list is recomputed per request and `cursor` is a position in it. A paper whose reel the API cannot serve (404) is skipped and the page is topped up.

Embeddings: one 384-dim vector per paper (title + abstract) from `BAAI/bge-small-en-v1.5` via fastembed, stored in the `embeddings` table of `accounts.db`.
    nice backend/.venv/bin/python -m backend.accounts.embeddings backfill [--days 30] [--limit N]
    backend/.venv/bin/python -m backend.accounts.embeddings stats
`backfill` is also the incremental update: it only embeds papers without a vector (all feed papers + anything published in the last `--days`). Run it after each ingest (timer later). Real run on 556 papers: 93 s, using all cores (use `nice`); a re-run adds 0 in 0.2 s. A request also embeds up to 64 brand-new candidates itself, so a fresh paper never waits for the timer.

## Wave 4

- `GET /v1/auth/providers` (no auth, `Cache-Control: public, max-age=60`):
  `{"email", "google", "apple_native", "apple_web"}` = mailer configured / any `GOOGLE_CLIENT_IDS` /
  `APPLE_AUDIENCES` contains `com.zadcode.paperreels` / `APPLE_SERVICES_ID` set.
- Apple on Android and web: `APPLE_SERVICES_ID` (the Apple "Services ID") is also accepted as token audience.
  `POST /v1/auth/apple/callback` (Apple's form_post target; 404 while `APPLE_SERVICES_ID` is empty) answers 303:
  - Android -> `intent://callback?<body>#Intent;package=com.zadcode.paperreels;scheme=signinwithapple;end`
  - web (the `state` value starts with `web`) -> `APPLE_WEB_RETURN_URL#<body>` (503 `apple_not_configured` if that is unset)
  The body is only passed on if it is a plain urlencoded form (no `#`, `;`, spaces, ...).
- `POST /v1/recommend {liked[<=50], seen[<=300], topics?, limit<=30, cursor?}`: the same mix as `/v1/me/for-you`,
  no account, nothing stored. 60 requests/min per client IP (`X-Client-IP` only with a valid edge secret) -> 429.
  Page by sending the ids you got back in `seen`.
- Not-configured states: `mail_not_configured`, `google_not_configured`, `apple_not_configured` (all 503).
- New env: `APPLE_SERVICES_ID`, `APPLE_WEB_RETURN_URL` (both optional).

## Security review (wave 8)
Full report: `~/coord/wave8/security-review.md`. What changed for clients and operators:
- **Edge secret enforced.** With `ACCOUNTS_EDGE_SECRET` set, every call needs the Worker's `X-Edge-Secret`, or must be a direct
  loopback call with no `X-Forwarded-For`; anything else is 403 `forbidden`. `X-Forwarded-For` is never trusted then.
- **`POST /v1/auth/logout`** (Bearer): revokes this session only.
- **`POST /v1/auth/apple`** accepts an optional `nonce` (8-256 chars): the token's `nonce` claim must be it or its sha256.
- Bodies over 64 KB are 413 `payload_too_large`; sign-in calls (verify, google, apple, logout) are limited to 60/min per client IP.
- `APPLE_WEB_RETURN_URL` must be plain https without a fragment, or it counts as unset.

## Sign in with Apple token revocation (wave 8)
`POST /v1/auth/apple` accepts an optional `authorization_code`. With `APPLE_TEAM_ID`, `APPLE_SIGNIN_KEY_ID`,
`APPLE_SIGNIN_KEY_P8` (path) and `PAPERTOK_DATA_KEY` set, the code is exchanged at Apple's `/auth/token` (client secret =
ES256 JWT) and the refresh token is stored Fernet-encrypted in `apple_tokens`. `DELETE /v1/me` calls `/auth/revoke` with it
before deleting the rows. Anything missing or failing is logged and skipped: sign-in and deletion never fail because of it.
`client_id` is the audience of the identity token (bundle id, or the services id for Android/web).
The feed API now reads `PAPERTOK_EDGE_SECRET` the same way accounts reads `ACCOUNTS_EDGE_SECRET` (no 403 without it).
