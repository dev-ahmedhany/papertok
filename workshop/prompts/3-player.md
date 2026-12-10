Step 3: the reel player (lib/player/reel_player.dart). Each feed page plays its reel.
- Story-style progress bars on top, one per scene; the current bar fills over the scene's ms.
- Auto-advance; after the last scene show "Swipe up".
- Tap right third = next scene, left third = previous, middle does nothing; long-press = pause (a "Paused" pill with an icon).
- For now, render each scene as its type name + its main text. Unknown scenes are skipped.
- Footer: title, authors, an "arXiv" button that opens links.arxiv (url_launcher).
- Test auto-advance by pumping each scene's ms plus one frame (the first frame starts the clock), not real time.
Then flutter analyze + flutter test, fix everything.
