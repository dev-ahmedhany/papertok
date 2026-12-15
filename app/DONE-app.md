# DONE — Flutter app (agent 4)

## Run it
```bash
export PATH=$HOME/flutter/bin:$PATH
cd app
flutter run -d chrome                                   # API_BASE defaults to the public API (https://papertok-api.91-98-12-214.sslip.io/v1)
flutter run -d chrome --dart-define=API_BASE=http://127.0.0.1:8787/v1   # local API
flutter run -d chrome --dart-define=API_BASE=https://<host>/v1
flutter test && flutter analyze
flutter build web --release --dart-define=API_BASE=https://<host>/v1
```
If the API is down, or the first page of the feed is empty, the app shows the bundled
`assets/sample-feed.json` and a small "Offline demo" line (never a blank screen).

## Layout
`lib/api` client + tolerant models · `lib/feed` feed screen + saved store · `lib/player` ReelPlayer + voice ·
`lib/scenes` one file per scene type + `scene_view.dart` (the switch) · `lib/theme` colours, icons, fonts.

## Scenes (all accent-coloured, flutter_animate; reduced-motion = fade only)
- hook: words pop in one by one, every 5th word in the accent colour
- point: icon tile pops (elastic), title slides in, text fades in
- stat: the number counts up (keeps prefix/suffix such as `%`, `x`), accent bar, label fades
- compare: "Before" card slides from the left with ✗, "Now" card from the right with ✓ (icon + label, never colour alone)
- steps: numbered dots appear one by one along a growing line
- why: giant quote mark + "WHY IT MATTERS" + big text
- outro: pulsing, shimmering call-to-action pill

Player (TikTok / Instagram Reels layout, owner's pick 2026-12-15): caption at the bottom start (topic line, title,
authors, notice, "Read on arXiv"), an action column at the bottom end (like, discuss on alphaXiv, save, share, voice),
a thin segmented progress line under them. Auto-advance by `ms`; tap = pause / play (big ▶ while paused), swipe
sideways = next / previous scene (mirrored in Arabic), long-press = hold, Space = pause; end-of-reel "Swipe up" prompt.
Scene content scales down instead of overflowing on small phones.

Feed screen: ONE top row (🌐 language button · feed tabs · topic filter). The filter opens one row of topic chips
(All, the computer-science topics, then the arXiv archives); a picked topic gives the filter button a dot and its name
in the label. Bottom bar Home · Saved · You (the You tab is the account sheet's content as a page).

## Laptop / projector controls (review #1)
- Mouse wheel / trackpad: one flick = one reel (event-timestamp based, immune to inertia events and a busy UI thread)
- Up / Down / PageUp / PageDown = previous / next reel · Left / Right = previous / next scene · Space = pause
- Mouse drag and touch swipe still work; a tap pauses

## Saved screen
The **Saved** tab of the bottom bar; tapping an item opens that reel full screen
(back arrow returns). Reels are fetched by id from `/v1/reel/{id}`, bundled samples are the fallback.

## Topic chips
Behind the filter button. Tracks from `/v1/tracks` (the fixed list of SPEC §2 is the fallback), then the archives with
reels. Selected chip shows a ✓ (not colour alone); the row opens scrolled to it.

## Accessibility
- every scene is a polite live region with its full text; "Scene n of N" is announced; the progress bars expose the same
- all icon buttons have spoken labels + hover tooltips (`LabelledIconButton`); the gestures are offered as custom
  actions (Next scene / Previous scene / Pause)
- state is never colour alone: ✗ / ✓ icons in compare, ✓ on the selected chip, filled vs outline bookmark, the ▶ sign (announced "Paused")
- reduced motion (`MediaQuery.disableAnimations`) = fades only

## The planned v1 bug (kept on purpose)
`lib/scenes/scene_view.dart` ends with `throw UnsupportedError('Unknown scene type: $type');` — no default case, no `quote` scene.
A test (`test/scenes_test.dart`) pins the message.

## Evidence
`flutter analyze`: no issues · `flutter test`: 26 passed · `flutter build web --release`: OK.
Screenshots against the real API at 390×844 @2x: `screenshots/scene-0..6.png`, `scene-stat.png`, `saved-list.png`, `saved-open.png`.
Checked in real Chrome: 1 wheel flick, a 12-event burst and a 40-event burst each move exactly one reel; keys, pause, save and the Saved screen work.

## Known gaps
- Share copies a link to the clipboard (no share sheet — no extra package allowed).
- Saved screen has no sort/search; unsaving inside it hides the item at once.
- Feed tabs are fixed (Hot / Trending / New); `/v1/feeds` is not fetched.
- Screen-reader behaviour was verified with Flutter semantics tests, not with a real NVDA / VoiceOver session.
- Note: `dart format` was run over my own files (more diff noise than usual); `lib/observability` and `main.dart` are untouched.
- Sentry was added by agent 5 (`lib/observability`, `pubspec.yaml`, `main.dart`) — untouched by me, left for them to commit.
- Not tested on a real Android/iOS device; only the web build was run.
