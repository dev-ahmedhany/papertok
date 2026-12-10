# DONE — reels (agent 2)

## What works
- `backend/reels/validate.py` checks a reel against every rule in SPEC §4 (types, exact fields, lengths,
  5–7 scenes, hook first / outro last, per-scene and total `ms`, icon / accent / emoji lists, author and link
  rules, no LaTeX / markdown / "this paper"). When the abstract is known, every `stat` number must appear in it.
- CLI (run from the repo root):
  - `backend/.venv/bin/python -m backend.reels validate backend/data/reels/*.json` (exit 1 + messages on failure)
  - `backend/.venv/bin/python -m backend.reels todo [N]` — ids without a reel, in priority order
    (hot top 40, trending top 40, new, rest). Uses `python -m backend.ingest pending` if it exists and prints ids.
- `backend/reels/compose.py` — helpers (`H P S C St W O`, `write_reel`, `run_batch`) that fill authors, track,
  dates and links from the db and validate before writing. The wording of every reel was written by hand.
- Tests: `backend/.venv/bin/python -m pytest backend/reels/tests` (13 pass, incl. `fixtures/sample-feed.json`).

## Result (db had 257 papers when I stopped)
**257 reels written, 257 valid, `todo` is empty.** 94 reels have a `stat` scene (only where the abstract has a number).

| Feed | Papers | Reels |
|---|---|---|
| hot | 96 | 96 |
| trending | 100 | 100 |
| new | 90 | 90 |

| Track | Papers | Reels |
|---|---|---|
| ai | 143 | 143 |
| robotics | 40 | 40 |
| science | 28 | 28 |
| security | 16 | 16 |
| cloud | 15 | 15 |
| apps | 15 | 15 |

## What is left
- When agent 1 ingests new papers, run `todo` and write the new ones (batch scripts are not kept in the repo).
- Notes: `NOTES-reels.md` (fixture `0000.00002` totals 21 000 ms, below the SPEC minimum of 22 000).
- Reel files are data (gitignored); only the code is committed.
