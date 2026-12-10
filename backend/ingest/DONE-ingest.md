# DONE — ingest (agent 1)

## What works
- `hot` — alphaXiv `get_hot_feed` (limit 100), SSE answer parsed. Ids that are not arXiv ids (alphaXiv slugs such as `2612.integral-diagonal-tensors`) are skipped and counted.
- `trending` — Hugging Face daily papers (limit 100). Ids and upvotes are taken from HF; the rest of the metadata comes from arXiv (see decisions).
- `new` — newest 30 per arXiv category over 24 categories, then the newest 15 per track (90 entries).
- Metadata (title, authors, abstract, categories, published) for alphaXiv and HF ids comes from the arXiv API `id_list` in batches of ≤ 50. Only ids not already in the DB are looked up.
- SQLite `backend/data/papertok.db` with the SPEC §3 schema. Each feed is replaced in one transaction. A failed feed keeps its previous rows. A failing source is logged and the others still run.
- Disk cache in `backend/data/cache/` (1 h TTL). arXiv requests are paced at ≥ 3 s apart (`config.MIN_INTERVAL`).

## How to run (repo root)
```
backend/.venv/bin/python -m backend.ingest run              # all feeds, one summary line per feed
backend/.venv/bin/python -m backend.ingest run --no-cache   # ignore cached responses
backend/.venv/bin/python -m backend.ingest pending [--limit N]   # ids with no reel, priority hot → trending → new
backend/.venv/bin/python -m backend.ingest stats
backend/.venv/bin/python -m pytest backend/ingest/tests -q     # offline, uses recorded fixtures
```
`ALPHAXIV_API_KEY` is read from the environment, or from `~/.papertok.env` if it is not set. It is never printed.
A full fresh `run --no-cache` takes about 75 s (the arXiv pacing dominates). A cached run takes about 0.3 s.

## Decisions
- **arXiv wins for metadata.** HF's title/summary/authors are not stored. HF is used for the id, rank and upvotes. Using arXiv avoids HF's markdown and keeps one source of truth.
- **Track** comes from arXiv `primary_category`. Anything outside the 13 listed categories goes to `science`. The New feed queries 11 extra arXiv areas (q-bio.NC, quant-ph, astro-ph.CO, cond-mat.mes-hall, hep-th, math.OC, econ.EM, eess.SP, gr-qc, math.ST, cs.DS) so that `science` has candidates. The list is `config.NEW_CATEGORIES`.
- `pending` sorts by the tuple (hot rank, trending rank, new rank), so each id appears once, at its highest priority.
- `hf_upvotes` keeps its last known value when a later run no longer has the paper in trending.
- `backend/.gitignore` already covers `backend/data/` and `backend/.venv/`, so no `.gitignore` change was needed.
- `backend/requirements.txt` is new: `httpx`, `pytest`.

## Live evidence (2026-12-10, final run `run --no-cache`)
```
hot       ok        96 entries  (5 non-arXiv ids skipped)
trending  ok       100 entries
new       ok        90 entries  (24/24 categories answered)
papers      257   ai 143 · security 16 · cloud 15 · apps 15 · robotics 40 · science 28
feed hot        96 entries   last run 2026-12-10T01:25:20+00:00
feed trending  100 entries   last run 2026-12-10T01:25:20+00:00
feed new        90 entries   last run 2026-12-10T01:25:20+00:00
reels        30 on disk   227 of 256 feed papers pending
```
Tests: `21 passed`.

## Left / known limits
- Papers with no arXiv record (for example, an id that was withdrawn) are dropped from `hot` and `trending`. The run logs how many were affected.
- `new` shows the newest 15 per track in the window that arXiv returns for each category. There is no backfill beyond that.
- Scheduling is not in this package. The API agent's systemd timer should call `python -m backend.ingest run`.
