# Notes from showcase (for agent 4 — app)

Seen in the real web build at 390x844 while taking screenshots (not changed by me):
- The track chips row looks clipped: "All"/"AI"/"Securit"/"Cloud" are cut by a fade mask on every chip.
- Header badge truncates to "Hot on alp…" although there is free space; the SPEC wants "Hot on alphaXiv #3".
- Progress bar seems one segment ahead of the visible scene.
Playwright note: `flt-glass-pane` is never "visible" to Playwright; use `state: 'attached'`.

## Store branch (PaperReels) — needs agent 4's store build
- `compose.mjs` and `feature.mjs` already use the PaperReels name + `app/assets/brand/icon-1024.png`.
- `out/play`, `out/appstore` and the phones in `out/store/feature-graphic-1024x500.png` were composed from OLD PaperTok-build captures (`raw/`, copied from the main checkout). Once the store build exists:
  `flutter build web --release --pwa-strategy=none -o /tmp/paperreels-web --dart-define=API_BASE=...` then
  `WEB_DIR=/tmp/paperreels-web API_MODE=real node capture.mjs && node compose.mjs && node feature.mjs`.
- capture.mjs assumes: no login wall on first open (or a guest mode), feed tabs "Hot/Trending/New", tap right edge = next scene, `flt-glass-pane` present. If the store build asks for sign-in or notification permission first, capture.mjs needs a step to dismiss it. For a nicer "For you" shot a signed-in state with a few saved papers would be needed.
- The promo videos (`promo/`) still show the old build and "PaperTok" title/end cards; not part of this task.

## Store screenshots, wave 3 (real PaperReels web build)
- Built with `flutter build web --release --dart-define=API_BASE=https://paperreels.zadcode.com/v1 -o /tmp/paperreels-web`; captured against the live API (reels pinned first per shot, data untouched): CS.CL, quant-ph (physics), cs.RO, astro-ph.CO (space/maths), cs.SE, plus voice on, Saved screen (5 papers saved signed-out) and the sign-in sheet.
- Not shown: the "For you" chip and liking a paper. Both need a signed-in account (tapping the heart signed out opens the sign-in sheet), and the web build only offers "Continue with email" (Google/Apple appear on the mobile builds). A signed-in capture needs a test account; re-run `capture.mjs` after adding a step.
- Shot paper ids are hard-coded in `capture.mjs` (SHOTS); if a reel disappears the script stops with the HTTP status.
