# Notes (agent 2 — reels)

- `todo` uses `python -m backend.ingest pending` when that module exists and prints arXiv ids;
  otherwise it reads the db directly (hot top 40, trending top 40, new, rest).
- Fixture `0000.00002` was fixed by the coordinator (22 s); the fixture test now has no exception.

## Accuracy review #1 (15 random reels, all six tracks, compared line by line with the abstracts)

Sample: 2612.13564, 09497, 11333, 13578, 08803, 12787, 12967, 13627, 13360, 08887, 13548, 13556, 13688, 09934, 05657.
Unchanged (checked, backed by the abstract): 2612.12967, 2612.05657.

| Paper | What I changed and why |
|---|---|
| 2612.13564 | Removed the invented "where did they build a road?" example and "20 years of satellite photos" (twenty years is only the Prague aerial set). Removed "cities, forests and disasters" (not in abstract). |
| 2612.09497 | Hook/why said "robots" and "fewer real-world trials"; the abstract is about RL with expressive policies on 10 sparse-reward tasks. Reworded. |
| 2612.11333 | Last step "Offline model improves" -> "Keep offline skills" (abstract: offline understanding is preserved, not improved). |
| 2612.13578 | Named the system (Scannolo); added stat 13 previously unknown vulnerabilities; why now gives 49 of 73 confirmed, 34 found by no other tool. |
| 2612.08803 | Hook had no conditions: now "under certain faults ... masking helped". Stat label now says "secret vector" and "0/400 with masking". Why said "hardware faults"; tests were emulated binaries, so reworded. |
| 2612.12787 | Why "reality check before agents touch live networks" was hype -> states the gap between knowledge and reliable decisions. Stat now 40.0% (best local model, level 2). |
| 2612.13627 | "Run it on any chip" -> "six kinds of hardware" (six backends in the abstract). |
| 2612.13360 | Why "tools designed for crowded, multilingual hospitals" was not a finding. Now: 8,818 consultations / 134 physicians, doctors narrowed use or stopped, scribes need sources beyond speech and provenance. |
| 2612.08887 | Added the 12-14% success drop; steps title said "five shifts" with four items; why made specific. |
| 2612.13548 | Replaced the vague "harder to guarantee" with the measured result (188 of 395 ran as expected, 48%); why now matches findings. |
| 2612.13556 | "Nudge the Sun" -> shift of the Solar System's centre of mass; why now states the actual limit (Sun-mass object, 0.14 pc, 100 km/s). |
| 2612.13688 | Hook "hear black holes loud and clear" was hype; point now says biases are significant and worst for heavy systems; why states the need to improve models. |
| 2612.09934 | Added stat 66.3x (345-frame videos, one Ascend 910B); why mentions the phone NPU. |

Pattern to watch: my "why" scenes were the most likely to claim more than the abstract says.
