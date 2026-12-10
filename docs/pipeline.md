# PaperTok pipeline: Sentry, CI, Cloudflare

Push to `main` → GitHub Actions tests, builds the web app and deploys it to Cloudflare (Workers static assets).
Live app: **https://papertok.dev-ahmedhany.workers.dev**

Crashes in the live app land in Sentry, and an AI agent can read them and open a fix PR.

```
push to main ─► ci + deploy-web ─► Cloudflare Worker (papertok) ─► users
                                     └─► Sentry release + source maps
users hit a bug ─► Sentry issue ─► Sentry MCP ─► AI agent ─► failing test + fix + PR ─► push ─► (again)
```

## 1. Create the Sentry project

1. In Sentry create a project: platform **Flutter**, name `papertok`.
2. Copy the **DSN** (Project Settings → Client Keys). → secret `SENTRY_DSN`.
3. Create an **auth token** (Settings → Developer Settings → Custom Integration, or User Auth Tokens) with scopes `project:releases` and `org:read`. → secret `SENTRY_AUTH_TOKEN`.
4. Note your org slug and project slug (they are in the Sentry URL). They are not secret, so they go in GitHub **variables**: `SENTRY_ORG`, `SENTRY_PROJECT`.

## 2. Cloudflare (Workers static assets)

PaperTok is deployed as a Worker named `papertok` that serves the Flutter build as static assets (Pages is no longer used). The config is `tool/wrangler.jsonc`: assets directory `../app/build/web`, single-page-app fallback, `compatibility_date` 2026-12-01. There is nothing to create by hand: the first `wrangler deploy` creates the Worker, and it is served at `https://papertok.dev-ahmedhany.workers.dev` (first deployed by hand from `/home/demo/papertok-web`).

1. Account id: dashboard sidebar or the URL. → secret `CLOUDFLARE_ACCOUNT_ID`.
2. API token: My Profile → API Tokens → Create Token → start from the **Edit Cloudflare Workers** template. → secret `CLOUDFLARE_API_TOKEN`.

Manual deploy: `cd app && flutter build web --release --pwa-strategy=none --dart-define=API_BASE=https://…/v1 && cd .. && npx wrangler deploy --config tool/wrangler.jsonc`.

## 3. GitHub repo, secrets, variables

Repo: `dev-ahmedhany/papertok` (public). Settings → Secrets and variables → Actions:

| Kind | Name | Value |
|---|---|---|
| secret | `CLOUDFLARE_API_TOKEN` | Workers deploy token |
| secret | `CLOUDFLARE_ACCOUNT_ID` | Cloudflare account id |
| secret | `SENTRY_AUTH_TOKEN` | Sentry auth token |
| secret | `SENTRY_DSN` | Sentry DSN |
| secret | `API_BASE` | public API, e.g. `https://<host>/v1` |
| variable | `SENTRY_ORG` | Sentry org slug |
| variable | `SENTRY_PROJECT` | Sentry project slug |

## 4. What the workflows do

- `.github/workflows/ci.yml`: on every PR and push, `flutter pub get`, `flutter analyze`, `flutter test` (Flutter 3.50 stable, working directory `app`).
- `.github/workflows/deploy-web.yml`: on push to `main`, same checks, then
  `flutter build web --release --pwa-strategy=none --source-maps` with `API_BASE`, `SENTRY_DSN`, `SENTRY_RELEASE` as `--dart-define`s,
  `tool/check_web_size.sh` (fails if any file is over 25 MiB, the Cloudflare static-asset limit), `wrangler deploy --config tool/wrangler.jsonc` via `wrangler-action`, and upload source maps to Sentry.
- `--pwa-strategy=none` means no service worker, so phones never get stuck on an old build.
- Release name is `papertok@<version>+<build>` from `app/pubspec.yaml`. **Bump the `version:` line for each release you want to tell apart in Sentry.**

## 5. How Sentry is wired in the app

`app/lib/observability/sentry_bootstrap.dart` → `runWithSentry(...)`:

- Sentry starts only when `kReleaseMode` **and** `SENTRY_DSN` is non-empty. Debug and profile builds never send.
- `environment` is `production`, `release` comes from `SENTRY_RELEASE`.
- Error messages are kept stable (for example `Unknown scene type: quote`), so one bug is one Sentry issue.

Local check: `cd app && flutter test` (the debug-never-sends test), and
`flutter build web --release --dart-define=SENTRY_DSN=https://k@o0.ingest.sentry.io/0` then `grep -c "production" build/web/main.dart.js`.

## 6. The Sentry → AI fix loop

### Add the Sentry MCP server

**Claude Code**

```bash
claude mcp add --transport http sentry https://mcp.sentry.dev/mcp
```

Then run `/mcp` inside Claude Code and sign in to Sentry when prompted.

**Antigravity** ([docs](https://antigravity.google/docs/mcp))

Antigravity reads `mcp_config.json`: global `~/.gemini/config/mcp_config.json`, or per workspace `<repo>/.agents/mcp_config.json`. In the UI: Settings → Customizations → **Open MCP Config**. Remote servers use `serverUrl` (not `url` or `httpUrl`):

```json
{
  "mcpServers": {
    "sentry": {
      "serverUrl": "https://mcp.sentry.dev/mcp"
    }
  }
}
```

Sentry's MCP uses OAuth with dynamic client registration, which Antigravity handles itself: save the file, then authorize Sentry in the browser when asked. Sentry's own docs do not list Antigravity, so this entry follows Antigravity's docs and has not been tested against Sentry here.

### The prompts

Open the PaperTok repo in the agent and paste:

> Using the Sentry MCP, fetch the newest unresolved PaperTok issue. Show me the title, the stack trace and how many users it hit.
> Write a failing test that reproduces it, fix it, run `flutter analyze` and `flutter test` in `app/`, and open a PR.

Or as one line:

> Fetch the newest unresolved PaperTok issue, write a failing test that reproduces it, fix it, run analyze+tests, open a PR.

After you merge the PR, `deploy-web.yml` ships the fix automatically, and the issue can be resolved in Sentry (or mark it "resolved in next release").

### Demo: the planned bug

1. Turn chaos on (API agent's switch: `backend/data/chaos.json` → `{"new_scene_type": true}`). The API now sends a `quote` scene that app v1 doesn't know.
2. Open https://papertok.dev-ahmedhany.workers.dev and swipe to a reel: it crashes with `Unsupported operation: Unknown scene type: quote`.
3. The issue appears in Sentry within seconds. Run the prompt above. The fix adds a `quote` scene widget plus a safe fallback for unknown types.
4. Merge → CI → Cloudflare deploy → reload the site: the reel plays.

Full stage script with fallbacks: [live-fix-runbook.md](live-fix-runbook.md).
