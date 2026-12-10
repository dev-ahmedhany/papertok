# DONE — Flutter app (agent 4)

## Run it
```bash
export PATH=$HOME/flutter/bin:$PATH
cd app
flutter run -d chrome                                   # API_BASE defaults to http://127.0.0.1:8787/v1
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

## The planned v1 bug (kept on purpose)
`lib/scenes/scene_view.dart` ends with `throw UnsupportedError('Unknown scene type: $type');` — no default case, no `quote` scene.
A test (`test/scenes_test.dart`) pins the message.

## Evidence
`flutter analyze`: no issues · `flutter test`: 17 passed · `flutter build web --release`: OK.
Screenshots against the real API at 390×844 @2x: `screenshots/scene-0..6.png` and `scene-stat.png`.

## Known gaps
- Wheel scrolling of the vertical PageView on desktop web did not advance in my headless test; mouse drag, touch and trackpad work.
- Share copies a link to the clipboard (no share sheet — no extra package allowed).
- Saved reels are stored (ids) but there is no "Saved" screen yet.
- Track chips are fixed in the app (match SPEC §2); `/v1/feeds` and `/v1/tracks` are not fetched.
- Sentry was added by agent 5 (`lib/observability`, `pubspec.yaml`, `main.dart`) — untouched by me, left for them to commit.
- Not tested on a real Android/iOS device; only the web build was run.
