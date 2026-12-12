# DONE — ingest (agent 1)

## What works
- `hot` — alphaXiv `get_hot_feed` (limit 100), SSE answer parsed. Ids that are not arXiv ids (alphaXiv slugs such as `2612.integral-diagonal-tensors`) are skipped and counted.
- `trending` — Hugging Face daily papers (limit 100). Ids and upvotes are taken from HF; the rest of the metadata comes from arXiv (see decisions).
- `new` — newest 30 per arXiv category over 24 categories, then the newest 15 per track (90 entries).
- Metadata (title, authors, abstract, categories, published) for alphaXiv and HF ids comes from the arXiv API `id_list` in batches of ≤ 50. Only ids not already in the DB are looked up.
- SQLite `backend/data/papertok.db` with the SPEC §3 schema. Each feed is replaced in one transaction. A failed feed keeps its previous rows. A failing source is logged and the others still run.
- Disk cache in `backend/data/cache/`, valid for **15 min** (`config.CACHE_TTL`). It is shorter than the hourly timer, so each hourly run fetches fresh data. A manual re-run within 15 min reuses the responses.
- arXiv requests are paced at ≥ 3 s apart (`config.MIN_INTERVAL`). Only real network requests are paced; cache hits are not.
- On HTTP 429 or 503 a request waits (the `Retry-After` header if sent, else 20 s, doubled per retry) and retries up to 4 times. The wait is printed to stderr.
- `new` is all-or-nothing. If any of the 24 category queries still fails, the New feed keeps its previous rows, so a partial feed cannot drop whole tracks.

## How to run (repo root)
```
backend/.venv/bin/python -m backend.ingest run              # all feeds, one summary line per feed
backend/.venv/bin/python -m backend.ingest run --no-cache   # ignore cached responses
backend/.venv/bin/python -m backend.ingest pending [--limit N]   # ids with no reel, priority hot → trending → new
backend/.venv/bin/python -m backend.ingest stats            # per feed: entries / with reel / missing reel / last run
backend/.venv/bin/python -m pytest backend/ingest/tests -q     # offline, uses recorded fixtures
```
`ALPHAXIV_API_KEY` is read from the environment, or from `~/.papertok.env` if it is not set. It is never printed.
A full fresh run takes about 75 s without rate limiting (the arXiv pacing dominates). A run inside the cache window takes about 0.3 s.

## Decisions
- **arXiv wins for metadata.** HF's title/summary/authors are not stored. HF is used for the id, rank and upvotes. Using arXiv avoids HF's markdown and keeps one source of truth.
- **Track** comes from arXiv `primary_category`. Anything outside the 13 listed categories goes to `science`. The New feed queries 11 extra arXiv areas (q-bio.NC, quant-ph, astro-ph.CO, cond-mat.mes-hall, hep-th, math.OC, econ.EM, eess.SP, gr-qc, math.ST, cs.DS) so that `science` has candidates. The list is `config.NEW_CATEGORIES`.
- `pending` sorts by the tuple (hot rank, trending rank, new rank), so each id appears once, at its highest priority.
- `hf_upvotes` keeps its last known value when a later run no longer has the paper in trending.
- `backend/.gitignore` already covers `backend/data/` and `backend/.venv/`, so no `.gitignore` change was needed.
- `backend/requirements.txt` is new: `httpx`, `pytest`.

## Review #1 fixes (2026-12-10, 02:36 UTC)
- **Stale data bug.** The cache TTL was 1 h, so the 02:00 timer run read responses from 01:23–01:25 (35 min old) and stamped them as fresh. The TTL is now 15 min, below the hourly interval.
- **arXiv rate limit.** A run with fresh responses hit HTTP 429 on 15 of 24 categories. The pipeline then published `new` from 9 categories, which dropped whole tracks. Two fixes: 429/503 are retried with backoff, and `new` is replaced only when all 24 categories answered.
- **Pacing check.** The 3 s gap applies to every real arXiv request, retries included (`backend/ingest/tests/test_net.py`). Cache hits are not paced.
- **stats** now prints one row per feed: entries, with reel, missing reel, last run.

## Live evidence (final run, after the fixes)
```
$ python -m backend.ingest run      # cache older than 15 min, so fully refetched
export.arxiv.org answered 429; waiting 20s before retry
hot       ok        97 entries  (4 non-arXiv ids skipped)
trending  ok       100 entries
new       ok        90 entries  (24/24 categories answered)
real 3m41s
$ python -m backend.ingest stats
feed       entries  with reel  missing reel   last run (UTC)
hot             97         85            12   2026-12-10T02:36:36+00:00
trending       100        100             0   2026-12-10T02:36:36+00:00
new             90         34            56   2026-12-10T02:36:36+00:00
$ pytest backend/ingest/tests -q  ->  29 passed
```

## Left / known limits
- Papers with no arXiv record (for example, an id that was withdrawn) are dropped from `hot` and `trending`. The run logs how many were affected.
- `new` shows the newest 15 per track in the window that arXiv returns for each category. There is no backfill beyond that.
- Scheduling is not in this package. The API agent's systemd timer should call `python -m backend.ingest run`.

## arXiv archive tracks and sample mode (store branch)

- **Taxonomy:** `config.ARXIV_TRACKS` lists the eight archive tracks with display names and all 153 categories: cs, math, physics (incl. astro-ph, cond-mat, gr-qc, hep-*, nlin, nucl-*, quant-ph), q-bio, q-fin, stat, eess, econ. `python -m backend.ingest tracks` prints them.
- **Two track fields:** `papers.track` keeps the six app tracks (the API's `/v1/tracks` depends on them). The new `papers.arxiv_track` holds the archive track. Existing databases get the column added on connect. Nothing is lost.
- **Sample mode:** `python -m backend.ingest sample [--count 100] [--dry-run]`. For each archive it reads the newest 80 papers per query (8 categories per query, 3 s apart). Each track gets at least 3 papers, and the rest go in proportion to archive size (arXiv's `totalResults`). A paper belongs to its primary category's track, so cross-lists are not double-counted. Picks are stored in the `sample` feed (`feed_entries`), so `pending` lists them.
- **Dry run:** prints the picks and writes nothing: no database, no cache, no reels folder.
- **Database path:** `--db PATH` (before the command) or `PAPERTOK_DB`. The cache and reels live next to the database, so a copy runs in its own folder.
- **Tests:** `backend/.venv/bin/python -m pytest backend/ingest/tests -q` (46 pass, offline). One real arXiv response is saved as `tests/fixtures/arxiv_sample_econ.xml`.

## Wave 5: every paper with a reel reaches the New feed; coverage

- **Why papers were unreachable:** the API serves `/v1/feed/{hot|trending|new}?track=` by filtering on
  `papers.track`, which holds the six app tracks. `/v1/tracks` lists only those six. Papers with a reel but no
  feed row (the sample picks, backfills) were never shown. The archive tracks (`cs`, `q-bio`, …) are not
  filterable by the API yet.
- **Fix (in ingest):** `backend/ingest/reelfeed.py` appends every paper with a *valid* reel to the `new` feed
  after the New candidates, newest first. `pipeline.run` calls it after each run (the New feed is rebuilt each
  run, so this keeps the extras). Hot and trending are untouched.
- **Command:** `python -m backend.ingest [--db PATH] reel-feed` runs the same step on its own.
- **Taxonomy:** `math-ph` now belongs to the physics track (as in the workshop/store brief).
- **Live result:** 683 reels, 683 in the New feed; the API shows them under their app tracks.
- **Caveat:** the live hourly timer runs the code in `~/papertok`, not this branch. Until the store branch is
  deployed, the next hourly `run` rebuilds the New feed and drops the extra rows. Running `reel-feed` again
  restores them.

## Interest links (section 2): new sources and tagging

- **Schema (live migrated; backup `papertok.db.bak-interests-20261212T114319Z`):** `papers.source`
  (default `arxiv`), `papers.paper_url`, `papers.license`, and table `paper_interests(paper_id, slug)`.
  Existing arXiv rows get `paper_url = https://arxiv.org/abs/<id>`. `connect()` migrates old databases.
- **medRxiv** (`backend/ingest/medrxiv.py`): bioRxiv details API, 30 per page, 1 request/second. Keeps the
  latest version of each DOI. Id `medrxiv-<DOI suffix>`, track `science`, `arxiv_track` NULL,
  `primary_category` `medrxiv:<category>`, `paper_url` `https://www.medrxiv.org/content/<doi>v<version>`.
  Authors "Fujita, H." become "H. Fujita". Abstract headings glued to the text get a colon. Licence codes are readable.
- **arXiv query source:** `arxiv.search_query` runs an interest's `arxiv_query` (newest 50 hits, 3 s pacing).
  These are stored as normal arXiv papers.
- **Feeds:** medRxiv papers never enter `feed_entries`. The reel-feed step only takes `source = 'arxiv'`.
- **Commands:**
  - `medrxiv --category "<name>" [--from YYYY-MM-DD] [--to YYYY-MM-DD]` backfills one category.
  - `interest-sources [--days 7]` runs every enabled interest in `catalog/interests/*.json`, then retags.
  - `tag-interests` retags every paper (idempotent).
  - The hourly `run` also calls `interest-sources` after the feeds. A failure there is logged and changes nothing else.
- **Tagging** (`backend/ingest/tagging.py`) calls `backend.interests.match(title, abstract, categories)` from the API
  agent's loader. That loader hasn't landed yet, so `tag-interests` fails with an ImportError until it does.
- **Live backfill, 2026-12-12:** medRxiv "dentistry and oral medicine", 2026-01-01 to 2026-12-12: 86 preprints.
  arXiv dental query: 50 hits.

## Amendment: OpenAlex is the main dental source; the old-dental papers

- **OpenAlex** (`backend/ingest/openalex.py`): `primary_topic.field.id:35` (Dentistry), open access, articles, with
  abstracts, published between the window's dates (`to_publication_date` added so future-dated records are out).
  Paged 200 at a time. The abstract is rebuilt from `abstract_inverted_index`. The quality gate is: English,
  abstract ≥ 600 characters, venue in DOAJ or venue h-index ≥ 20 (sources endpoint, cached by Net), and no
  errata, protocols, editorials or letters. At most the best 20 per publication day, by venue h-index.
  Id `openalex-W<number>`, `paper_url` the DOI URL (else the landing page), `primary_category`
  `openalex:Dentistry/<topic>`, licence from `best_oa_location`. Track `science`. No feed rows.
- **Commands:** `openalex [--field N] [--from D] [--to D]` (default: field 35, last 60 days). Interest files with
  `sources.openalex_field` are fetched by `interest-sources` (last 7 days) on every hourly run.
- **Old-dental papers** (18 from `~/coord/old-dental`): resolved to OpenAlex works by id or DOI and stored without
  the gate. The key-to-id map is `~/coord/old-dental-map.json`.
- **Slug:** the canonical interest slug is `dentistry` (aliases `dentist`, `dentists`, `dental`).
