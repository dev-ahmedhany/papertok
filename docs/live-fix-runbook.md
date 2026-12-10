# Live fix runbook (finale)

Story: the API starts sending a scene type the app has never seen (`quote`) → the app crashes → Sentry catches it → an AI agent reads the issue through the Sentry MCP, writes a failing test, fixes it → push → CI → Cloudflare deploy → the new version plays.

- App: https://papertok.dev-ahmedhany.workers.dev
- API: https://papertok-api.91-98-12-214.sslip.io/v1
- Repo: `dev-ahmedhany/papertok`

## Before you go on stage (T-30 min)

```bash
curl -s https://papertok-api.91-98-12-214.sslip.io/v1/healthz        # "chaos": false
curl -s https://papertok.dev-ahmedhany.workers.dev/version.json      # note the version
cd ~/papertok && git status && git pull                              # clean main
cd app && flutter analyze && flutter test                            # all green
git -C /home/demo/papertok-livefix rebase main || { git -C /home/demo/papertok-livefix rebase --abort; echo "STOP: backup does not rebase cleanly, tell the presenter"; }   # the backup branch falls behind every time main gets a commit; it must apply cleanly, if not STOP and tell the presenter
cd /home/demo/papertok-livefix/app && flutter pub get && flutter analyze && flutter test   # backup branch tests: must be green too
cd ~/papertok && git log --oneline main..live-fix-backup            # the backup is still one commit ahead of main
claude mcp list                                                      # sentry connected? (or check Antigravity)
```

Prepare **plan B assets** now (they cost 5 minutes and save the demo):
- The backup branch `live-fix-backup` (worktree `/home/demo/papertok-livefix`, made by agent 4) holds the finished fix: QuoteScene + safe fallback + tests. Never push it ahead of time. It does **not** bump `version:` in `app/pubspec.yaml`, so bump it after merging (step 5).
- A browser tab on the live app, one on Sentry → Issues, one on GitHub → Actions.
- The `SENTRY_DSN` and `CLOUDFLARE_*` secrets set in GitHub (see `docs/pipeline.md` §1–3).

## Steps

### 1. Chaos on

On the API server (this machine):

```bash
cd ~/papertok
backend/.venv/bin/python -m backend.api.chaos on
backend/.venv/bin/python -m backend.api.chaos status
curl -s https://papertok-api.91-98-12-214.sslip.io/v1/healthz   # "chaos": true
```

The API caches for 60 s, so wait up to a minute (talk meanwhile).

**Plan B (Wi-Fi down / API unreachable):** run everything locally. `backend/.venv/bin/python -m backend.api` serves on `http://127.0.0.1:8787`, then `cd app && flutter run -d chrome` (default `API_BASE` is that address). Chaos works the same way.

### 2. See the crash in the app

Open https://papertok.dev-ahmedhany.workers.dev, hard-reload (Ctrl+Shift+R), swipe to any reel. When it reaches the scene before "why", the app shows an error instead of the scene. Open the browser console (F12) and show:

```
Unsupported operation: Unknown scene type: quote
```

**Plan B:** if the cached response hides it, wait 60 s and hard-reload. If it still plays, check step 1 (`healthz` must say `"chaos": true`).

### 3. Find the issue in Sentry

Sentry → Issues → newest unresolved issue **`UnsupportedError: Unknown scene type: quote`** (environment `production`, release `papertok@<version>`). Show the stack trace (readable if the source maps were uploaded) and the event count.

**Plan B (no Sentry DSN yet / nothing shows up):** the app only reports if the build had `SENTRY_DSN`. Without it, skip this step on screen and use the browser console error from step 2 as the "issue". Fix the DSN afterwards: add the `SENTRY_DSN` secret, push any commit, and the next deploy includes it. Events can take up to a minute to appear; refresh once.

### 4. Ask the agent (Sentry MCP → failing test → fix)

In Claude Code (or Antigravity) opened on `~/papertok`:

```
Using the Sentry MCP, fetch the newest unresolved PaperTok issue and show me its title and stack trace.
Then: write a failing test in app/test that reproduces it (a reel with a `quote` scene: {"type":"quote","text":"...","by":"...","ms":4000}).
Fix it: add a QuoteScene widget (animated like the other scenes, accent colour, Semantics liveRegion with the text, respects disableAnimations) and a safe fallback so any unknown scene type is skipped instead of throwing.
Run flutter analyze and flutter test in app/, bump the version in app/pubspec.yaml (patch + build number), and open a PR.
```

Watch for: the test fails first (red), then passes (green); `analyze` clean.

**Plan B (MCP not connected):** check with `claude mcp list`, then `/mcp` → authenticate Sentry. If it still fails, copy the issue title and stack trace from Sentry (or the console) into the prompt and replace the first sentence with: `This is the issue: Unsupported operation: Unknown scene type: quote (app/lib/scenes/scene_view.dart).` Everything after it stays the same.
**Plan B (Wi-Fi down / agent unreachable):** use the backup: `cd ~/papertok && git merge live-fix-backup`, show the diff (`git diff HEAD~1 --stat`), run `cd app && flutter test`. Then continue at step 5 (bump the version).

### 5. Review and commit

```bash
cd ~/papertok
git status
git diff --stat
grep -n '^version:' app/pubspec.yaml        # must be higher than the live one (e.g. 1.0.1+2)
cd app && flutter analyze && flutter test
```

The version bump is what makes the new `version.json` (step 8) different, and gives Sentry a new release.

**Plan B:** if the agent did not bump it: edit `version:` in `app/pubspec.yaml` by hand.

### 6. Push

If the agent opened a PR: merge it on GitHub (watch **CI** go green first). Otherwise:

```bash
cd ~/papertok
git add app
git commit -m "app: add quote scene and safe fallback for unknown scene types"
git push origin main
```

**Plan B (Wi-Fi down):** nothing to push to. Skip to step 7b and deploy by hand when the network is back.
**Plan B (agent produced a bad fix, or no agent at all):** `git merge live-fix-backup`, bump `version:` in `app/pubspec.yaml`, commit, then `git push origin main`. CI deploys it (step 7), or the coordinator deploys it by hand (step 7b).

### 7. CI and Cloudflare deploy

GitHub → Actions: `CI` and `Deploy web` start on the push to `main`. `Deploy web` runs analyze, test, `flutter build web --release --pwa-strategy=none`, the 25 MiB check, `wrangler deploy --config tool/wrangler.jsonc`, then uploads source maps to Sentry. About 4–6 minutes: have the "How it works" slide ready.

**Plan B 7b (no Cloudflare token in GitHub / deploy job fails):** deploy by hand from your machine (you are logged in with `npx wrangler login`):

```bash
cd ~/papertok/app
flutter build web --release --pwa-strategy=none --dart-define=API_BASE=https://papertok-api.91-98-12-214.sslip.io/v1
cd ..
tool/check_web_size.sh app/build/web
npx wrangler deploy --config tool/wrangler.jsonc
```

Add `--dart-define=SENTRY_DSN=<dsn> --dart-define=SENTRY_RELEASE=papertok@<version>+<build>` to the build if Sentry is set up. Build time is about 90 s; **start this build in a second terminal in parallel with step 7 if you are short on time**.
**Plan B (CI red):** open the failing step, paste the log into the agent ("fix this CI failure"), push again; or use 7b.

### 8. Verify the new version

```bash
curl -s https://papertok.dev-ahmedhany.workers.dev/version.json   # new version + build number than in the T-30 check
```

Then hard-reload the app (Ctrl+Shift+R) and swipe to the reel that crashed: the quote scene plays (and any other unknown type is skipped silently). In Sentry, mark the issue **Resolved** (or "in next release").

**Plan B:** if `version.json` is unchanged, the deploy has not finished (check Actions) or the version was not bumped (step 5). If the page is the old one, hard-reload or open a private window (`--pwa-strategy=none` means there is no service worker, so it's only the browser cache).

### 9. Chaos off

```bash
cd ~/papertok
backend/.venv/bin/python -m backend.api.chaos off
curl -s https://papertok-api.91-98-12-214.sslip.io/v1/healthz   # "chaos": false
```

Do this even if the demo went wrong. The API cache lasts up to 60 s.

## Rollback

If the new build is broken on stage: `git revert HEAD && git push` (CI redeploys), or redeploy the previous good build: `npx wrangler deploy --config tool/wrangler.jsonc` from a checkout of the last good commit built as in step 7b. With chaos **off** the old build works too, so turning chaos off (step 9) is the fastest way to a working app.
