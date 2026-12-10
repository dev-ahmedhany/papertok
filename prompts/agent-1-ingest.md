You are agent 1 — INGEST — of 6 agents building PaperTok in parallel tonight. Read ~/papertok/SPEC.md and ~/papertok/AGENTS.md first; they are binding. You own `backend/ingest/` only.

Build a small Python package `backend/ingest` (run from the repo root as `backend/.venv/bin/python -m backend.ingest ...`):
1. Sources exactly as SPEC §2: alphaXiv Hot (MCP JSON-RPC `tools/call` → `get_hot_feed` limit 100; the server works statelessly: a single POST with the Bearer key, response is SSE `data:` lines), Hugging Face daily papers (limit 100), arXiv newest per category. Fill missing metadata (title, authors, abstract, categories, published) for alphaXiv ids from the arXiv API in batches of ≤50 ids.
2. SQLite schema exactly as SPEC §3 in `backend/data/papertok.db` (create dirs; `backend/data/` must be gitignored — add `backend/data/` to the root `.gitignore` if missing, that one line is allowed). Track mapping per SPEC §2. Replace each feed's rows atomically per run. `new`: newest 15 per track.
3. CLI: `run` (all feeds; prints a one-line summary per feed), `pending [--limit N]` (paper ids that are in any feed but have no `backend/data/reels/<id>.json`, priority order: hot rank, then trending rank, then new — one id per line), `stats`.
4. Tests (`backend/ingest/tests/`, pytest) with small recorded fixtures — no network in tests. Put `pytest`, `httpx` (or `requests`) in `backend/requirements.txt` (create the venv `backend/.venv` if it does not exist).
5. RUN IT FOR REAL now and again at the end; paste `stats` output. Errors from one source must not stop the others (log + continue).
6. Commit as you go (`ingest: ...`). Finish with `backend/ingest/DONE-ingest.md`.
Agent 2 (reel writer) is waiting for your database — make the first real `run` land within ~20 minutes, then improve.
