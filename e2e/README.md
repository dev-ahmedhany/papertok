# PaperReels E2E suite (Playwright + Chrome)

One command runs everything against the live site:

    cd e2e && npm i && node run.mjs

Options: `--base URL` (default https://paperreels.zadcode.com), `--only <substring>`, `--profile phone|desktop`.
Phone is 390x844, desktop 1440x900. Every case gets a fresh browser context. Screenshots go to
`~/coord/wave8/e2e/` (override with `E2E_SHOTS`). Exit code 1 if any case fails.

Text is read through the Flutter semantics tree (the hidden `flt-semantics-placeholder` is clicked first).

## The sv=0 old-client case
It needs the web build of the tag `workshop-2026-12-11` (sends no `sv`, so the API treats it as level 0):

    git worktree add --detach /tmp/e2e-old-src workshop-2026-12-11
    cd /tmp/e2e-old-src/app && flutter pub get && \
      flutter build web --release --dart-define=API_BASE=https://paperreels.zadcode.com/v1

Set `OLD_WEB_DIR` if you build it elsewhere. The suite serves it locally and plays 10 reels.

## Rules
* The force-update cases intercept `/v1/app-config` in the browser. The live config is never changed.
* The gallery case compares the live gallery with `catalog/scenes/*.json` of the checked-out repo, so it fails
  until the web build with the new scene families is deployed.
