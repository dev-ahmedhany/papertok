You are agent 2 — REEL WRITER — of 6 agents building PaperTok in parallel tonight. Read ~/papertok/SPEC.md and ~/papertok/AGENTS.md first; they are binding. You own `backend/reels/` only (and you write data files into `backend/data/reels/`).

Part A (first ~20 min, while agent 1 fills the database):
1. `backend/reels/validate.py` — validates a reel against EVERY rule in SPEC §4 (types, fields, lengths, counts, durations, icons, accents, first=hook/last=outro). CLI: `backend/.venv/bin/python -m backend.reels validate <files…>` (exit 1 + clear messages on failure) and `… todo` (= agent 1's `python -m backend.ingest pending` when it exists, else read the db directly). Pytest tests with good and bad examples, incl. ~/papertok/fixtures/sample-feed.json items (must pass).

Part B (the main job): YOU write the reels yourself — you are the language model; no external AI API is used.
2. Poll every 60 s until `backend/data/papertok.db` has papers. Then loop: take the next 10 ids from `todo`, read title + abstract + authors + categories + published + track from the db, and write `backend/data/reels/<id>.json` per SPEC §4. Validate each file immediately; fix until valid.
3. Quality bar (this is shown to 100 people tomorrow): accurate to the abstract; a hook that makes a student curious; plain English, no jargon without a 3-word explanation; `stat` ONLY with a number that literally appears in the abstract; pick `accent`/`emoji`/`icon` that fit the topic; vary scene mixes between papers.
4. Target tonight: every paper in Hot top 40 + Trending top 40 + New (all tracks) — roughly 150 reels. Keep going in priority order until `todo` is empty or you are told to stop. Print progress (`n written / n valid`) every batch.
5. Reel files are data (gitignored). Commit only your code (`reels: ...`). Finish with `backend/reels/DONE-reels.md` incl. counts per feed and per track.
