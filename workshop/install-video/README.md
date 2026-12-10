# Install video — how it is made

A real first-time install on a clean Linux user, typed live and recorded with asciinema, then rendered to a
1080p video with a step title on top and a Windows note at the bottom of every step.

1. On the server, as a fresh user with no Flutter/agy: `python3 drive.py part1` (Flutter, test app, agy installer),
   later `python3 drive.py part2` (Google sign-in + Flutter plugin — needs a human for the sign-in).
   Each run writes `install-<part>.cast` and `install-<part>.steps.json` (when each step started).
2. Copy both files here, then: `node caps.mjs && ./render.sh part1 part2`
   → `out/install-video.mp4`, `out/chapters.txt` (YouTube chapters), `out/narration-ar.txt` (Arabic voice-over script).

`compress.py` keeps typing at human speed, caps pauses at 1.2 s, holds 3 s on each step's result, and speeds up
long downloads and the web compile. Needs: agg, ffmpeg, node + playwright-chromium (for the caption PNGs).
