# Notes (agent 2 — reels)

- `fixtures/sample-feed.json` item `0000.00002` has 5 scenes totalling 21 000 ms, but SPEC §4 requires
  22 000–38 000 ms. The validator follows the SPEC (strict); the fixture test ignores only the
  "total duration" error for that sample item. The coordinator may want to lengthen that fixture.
- `todo` uses `python -m backend.ingest pending` when that module exists and prints arXiv ids;
  otherwise it reads the db directly (hot top 40, trending top 40, new, rest).
