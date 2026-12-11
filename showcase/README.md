# showcase — store screenshots + promo video

Everything here is generated from the **real Flutter web build**, nothing is mocked-up by hand.

## 1. Build the app (outside `app/`)
```bash
cd ~/papertok/app && ~/flutter/bin/flutter build web --release --pwa-strategy=none \
  -o /tmp/papertok-web --dart-define=API_BASE=http://127.0.0.1:8787/v1
```

## 2. Store screenshots (`screenshots/`, Playwright + system Chrome)
```bash
cd showcase/screenshots && npm install
API_MODE=real node capture.mjs      # or API_MODE=fixture (uses fixtures/sample-feed.json)
node compose.mjs                    # -> out/play/*.png (1080x1920), out/appstore/*.png (1290x2796)
```
`capture.mjs` serves the build, opens it at 390x844 (3x), taps to the right scene and saves raw PNGs
into `raw/` (gitignored). `compose.mjs` draws the CSS device frame, caption and wordmark.

## 3. Promo video (`promo/`, Remotion, 1080x1920, 30 fps, 25 s, no music)
```bash
cd showcase/promo && npm install
npx playwright install ffmpeg      # once, in screenshots/: Playwright's recorder needs it
WEB_DIR=/tmp/papertok-web API_MODE=real node record.mjs   # records the real app -> public/clips/reel.mp4
npx remotion render src/index.ts Promo ../out/papertok-promo.mp4
```

## Licence note
Remotion is free for individuals and companies of up to 3 people; bigger companies need a Remotion licence
(https://www.remotion.dev/license).

## Slide videos (16:9)
```bash
cd promo
npx remotion render src/index.ts Promo16x9 ../out/papertok-promo-16x9.mp4   # 1920x1080, 25 s, captions beside the phone
npx remotion render src/index.ts Loop ../out/papertok-loop.mp4              # 6 s silent loop, slide background
npx remotion render src/index.ts Loop ../out/papertok-loop.webm --codec=vp9
```

## Store branch (PaperReels)
- `out/store/paperreels-promo.mp4` (1080x1920), `paperreels-promo-16x9.mp4` (1920x1080), `paperreels-app-preview-886x1920.mp4` (App Store app preview: 20 s, footage only, no frame, silent AAC track because App Store Connect wants an audio stream). Render: `npx remotion render src/index.ts Promo|Promo16x9|Preview <out>`.
- `screenshots/compose.mjs` writes `out/play`, `out/appstore` (6.7"), `out/appstore-6.9` (1320x2868), `out/appstore-6.5` (1284x2778), all flattened to RGB. `node check.mjs` verifies sizes, no alpha, <= 8 MB, 2-8 Play shots.
