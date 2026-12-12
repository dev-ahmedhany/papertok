"""SQLite storage. Schema is exactly SPEC §3."""

import json
import sqlite3
from pathlib import Path

from .config import DB_PATH, arxiv_track_of
from backend.ingest.clean_text import clean  # LaTeX -> plain text (wave 8)

SCHEMA = """
CREATE TABLE IF NOT EXISTS papers (
  id TEXT PRIMARY KEY,            -- arXiv id without version, e.g. 2612.12474
  title TEXT NOT NULL,
  authors TEXT NOT NULL,          -- JSON array of names
  abstract TEXT NOT NULL,
  primary_category TEXT NOT NULL, -- e.g. cs.CL
  categories TEXT NOT NULL,       -- JSON array
  track TEXT NOT NULL,            -- ai | security | cloud | apps | robotics | science
  arxiv_track TEXT,               -- arXiv archive track: cs | math | physics | q-bio | q-fin | stat | eess | econ
  published TEXT NOT NULL,        -- ISO date YYYY-MM-DD
  hf_upvotes INTEGER,             -- NULL unless from Hugging Face
  fetched_at TEXT NOT NULL,
  source TEXT NOT NULL DEFAULT 'arxiv',  -- arxiv | medrxiv
  paper_url TEXT,                 -- where the paper lives (arxiv.org or medrxiv.org)
  license TEXT                    -- e.g. CC BY 4.0; NULL when unknown
);
CREATE TABLE IF NOT EXISTS paper_interests (
  paper_id TEXT NOT NULL,
  slug TEXT NOT NULL,             -- interest slug from catalog/interests
  PRIMARY KEY (paper_id, slug)
);
CREATE TABLE IF NOT EXISTS feed_entries (
  feed TEXT NOT NULL,             -- hot | trending | new
  paper_id TEXT NOT NULL REFERENCES papers(id),
  rank INTEGER NOT NULL,          -- 0 = top
  fetched_at TEXT NOT NULL,
  PRIMARY KEY (feed, paper_id)
);
"""

UPSERT_PAPER = """
INSERT INTO papers (id, title, authors, abstract, primary_category, categories,
                    track, arxiv_track, published, hf_upvotes, fetched_at,
                    source, paper_url, license)
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
ON CONFLICT(id) DO UPDATE SET
  arxiv_track = COALESCE(excluded.arxiv_track, papers.arxiv_track),
  title = excluded.title,
  authors = excluded.authors,
  abstract = excluded.abstract,
  primary_category = excluded.primary_category,
  categories = excluded.categories,
  track = excluded.track,
  published = excluded.published,
  hf_upvotes = COALESCE(excluded.hf_upvotes, papers.hf_upvotes),
  fetched_at = excluded.fetched_at,
  source = excluded.source,
  paper_url = COALESCE(excluded.paper_url, papers.paper_url),
  license = COALESCE(excluded.license, papers.license)
"""


def connect(path: Path = DB_PATH) -> sqlite3.Connection:
    path.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(path, isolation_level=None)  # transactions are explicit below
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA foreign_keys = ON")
    conn.executescript(SCHEMA)
    _add_missing_columns(conn)
    return conn


def _add_missing_columns(conn: sqlite3.Connection) -> None:
    """Databases made before a column existed get it added (no data is lost)."""
    columns = {row["name"] for row in conn.execute("PRAGMA table_info(papers)")}
    if "arxiv_track" not in columns:
        conn.execute("ALTER TABLE papers ADD COLUMN arxiv_track TEXT")
    if "source" not in columns:
        conn.execute("ALTER TABLE papers ADD COLUMN source TEXT NOT NULL DEFAULT 'arxiv'")
    if "paper_url" not in columns:
        conn.execute("ALTER TABLE papers ADD COLUMN paper_url TEXT")
        conn.execute("UPDATE papers SET paper_url = 'https://arxiv.org/abs/' || id "
                     "WHERE source = 'arxiv' AND paper_url IS NULL")
    if "license" not in columns:
        conn.execute("ALTER TABLE papers ADD COLUMN license TEXT")


def _transaction(conn: sqlite3.Connection, work) -> None:
    conn.execute("BEGIN")
    try:
        work()
        conn.execute("COMMIT")
    except BaseException:
        conn.execute("ROLLBACK")
        raise


def arxiv_track_for(r: dict) -> str | None:
    """The arXiv archive track: the value the caller set, else derived from an arXiv paper's primary category."""
    if r.get("arxiv_track"):
        return r["arxiv_track"]
    if r.get("source", "arxiv") == "arxiv":
        return arxiv_track_of(r["primary_category"])
    return None


def upsert_papers(conn, records: list[dict], upvotes: dict[str, int | None], fetched_at: str) -> None:
    def work():
        for r in records:
            conn.execute(UPSERT_PAPER, (
                r["id"], clean(r["title"]), json.dumps(r["authors"]), clean(r["abstract"]),
                r["primary_category"], json.dumps(r["categories"]), r["track"],
                arxiv_track_for(r), r["published"], upvotes.get(r["id"]), fetched_at,
                r.get("source", "arxiv"), r.get("paper_url"), r.get("license"),
            ))
    _transaction(conn, work)


def replace_feed(conn, feed: str, paper_ids: list[str], fetched_at: str) -> None:
    """Swap a feed's rows in one transaction: readers never see a half-written feed."""
    def work():
        conn.execute("DELETE FROM feed_entries WHERE feed = ?", (feed,))
        for rank, paper_id in enumerate(paper_ids):
            conn.execute(
                "INSERT INTO feed_entries (feed, paper_id, rank, fetched_at) VALUES (?, ?, ?, ?)",
                (feed, paper_id, rank, fetched_at),
            )
    _transaction(conn, work)


def known_paper_ids(conn) -> set[str]:
    return {row["id"] for row in conn.execute("SELECT id FROM papers")}
