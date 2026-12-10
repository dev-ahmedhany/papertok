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

Player: segmented progress bars, auto-advance by `ms`, tap right/left third = next/previous, long-press or
Space = pause, end-of-reel "Swipe up" prompt, voice toggle (flutter_tts), Save (shared_preferences), Share (copies link),
arXiv / alphaXiv buttons (url_launcher). Scene content scales down instead of overflowing on small phones.

## Laptop / projector controls (review #1)
- Mouse wheel / trackpad: one flick = one reel (event-timestamp based, immune to inertia events and a busy UI thread)
- Up / Down / PageUp / PageDown = previous / next reel · Left / Right = previous / next scene · Space = pause
- Mouse drag, touch swipe and tap zones still work

## Saved screen
Bookmark icon (top right, next to the feed tabs) opens **Saved**; tapping an item opens that reel full screen
(back arrow returns). Reels are fetched by id from `/v1/reel/{id}`, bundled samples are the fallback.

## Track chips
Loaded from `/v1/tracks`; the fixed list of SPEC §2 is the fallback. Selected chip shows a ✓ (not colour alone).

## Accessibility
- every scene is a polite live region with its full text; "Scene n of N" is announced; the progress bars expose the same
- all icon buttons have spoken labels + hover tooltips (`LabelledIconButton`); tap zones are offered as custom actions
  (Next scene / Previous scene / Pause)
- state is never colour alone: ✗ / ✓ icons in compare, ✓ on the selected chip, filled vs outline bookmark, "Paused" pill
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
