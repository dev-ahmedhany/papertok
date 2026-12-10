# DONE: pipeline (agent 5)

## What works
- `.github/workflows/ci.yml`: analyze + test on PR and push (Flutter 3.50.x stable, `app/`, pub cache). actionlint clean.
- `.github/workflows/deploy-web.yml`: on push to `main`: analyze, test, `flutter build web --release --pwa-strategy=none --source-maps` with `API_BASE`/`SENTRY_DSN`/`SENTRY_RELEASE`, `tool/check_web_size.sh` (25 MiB), `wrangler-action` to Pages project `papertok`, source maps to Sentry (`getsentry/action-release`).
- `tool/check_web_size.sh [dir]`: tested on a real build (OK).
- `app/lib/observability/sentry_bootstrap.dart`: `runWithSentry` inits Sentry only for release + non-empty DSN (`production`, release from `SENTRY_RELEASE`); otherwise plain `runApp`.
- `app/lib/main.dart` wraps `runApp` with it; `sentry_flutter` added to `pubspec.yaml`.
- `app/test/sentry_bootstrap_test.dart`: 4 tests, incl. debug never inits.
- Release web build with a dummy DSN contains the Sentry init (DSN host, `papertok@1.0.0+1`, `production` found in `main.dart.js`).
- `docs/pipeline.md`: owner setup (Sentry, Cloudflare, secrets) + Sentry MCP loop for Claude Code and Antigravity with exact prompts.

## Owner TODO (coordinator)
- Create the GitHub repo and secrets `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID`, `SENTRY_AUTH_TOKEN`, `SENTRY_DSN`, `API_BASE`, plus variables `SENTRY_ORG`, `SENTRY_PROJECT` (the SPEC lists only the secrets; the two variables are my addition).
- Create the Cloudflare Pages project `papertok` (Direct Upload) once.
- Not tested for real: the workflows have never run on GitHub, and the Antigravity MCP config syntax follows its docs from memory.

## Known issue (not mine)
`app/test/scenes_test.dart` (agent 4) had 5 failing tests when I ran the suite (RenderFlex overflow), so CI `flutter test` fails until that is fixed. `flutter analyze` shows one deprecation info from that file too.
