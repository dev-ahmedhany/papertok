# DONE — PaperReels accounts service (`backend/accounts`)

Separate FastAPI service (not `backend/api`), SQLite `backend/data/accounts.db`, port 8791 later.

    backend/.venv/bin/pip install -r backend/accounts/requirements.txt     # adds pyjwt[crypto] (needed for JWKS + FCM OAuth)
    backend/.venv/bin/python -m pytest backend/accounts -q                 # 43 tests, offline
    backend/.venv/bin/uvicorn backend.accounts.app:create_app --factory --host 127.0.0.1 --port 8791
    backend/.venv/bin/python -m backend.accounts.daily_push [--dry-run] [--hour 9]

## Env vars the presenter must provide
| Var | Needed for | Notes |
|---|---|---|
| `ZEPTOMAIL_TOKEN` | email code sign-in | ZeptoMail "Send Mail token" (with or without the `Zoho-enczapikey ` prefix). Sender is `no-reply@zadcode.com` (must be a verified ZeptoMail domain). Unset → `POST /v1/auth/email/start` answers 503 `mail_not_configured`. |
| `GOOGLE_CLIENT_IDS` | Google sign-in | comma list: Android, iOS and Web OAuth client ids. Unset → 503. |
| `APPLE_AUDIENCES` | Apple sign-in | comma list: `dev.ahmedhany.paperreels` (+ the services id later). Unset → 503. |
| `FCM_SERVICE_ACCOUNT` | daily push | path to the Firebase service-account JSON. Unset/unreadable → dry run (logs only, records nothing). |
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
