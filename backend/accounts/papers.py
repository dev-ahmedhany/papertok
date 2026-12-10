"""Read-only view of the papers database (env PAPERTOK_DB), owned by the ingest agent."""
import os
import sqlite3
from pathlib import Path

DEFAULT_DB = Path(__file__).resolve().parents[1] / "data" / "papertok.db"


def papers_db_path() -> Path:
    return Path(os.environ.get("PAPERTOK_DB") or DEFAULT_DB)


class PapersDb:
    def __init__(self, path: Path):
        self.path = Path(path)
        self.reels_dir = self.path.parent / "reels"

    def _query(self, sql, args=()):
        try:
            con = sqlite3.connect(f"file:{self.path}?mode=ro", uri=True, timeout=5)
        except sqlite3.Error:
            return []
        con.row_factory = sqlite3.Row
        try:
            return con.execute(sql, args).fetchall()
        except sqlite3.Error:
            return []
        finally:
            con.close()

    def recent(self, since: str) -> list:
        """Papers published on/after `since` (YYYY-MM-DD) that have a reel file."""
        rows = self._query("SELECT id, title, abstract, track, published FROM papers WHERE published >= ?", (since,))
        return [r for r in rows if (self.reels_dir / f"{r['id']}.json").is_file()]

    def ranks(self) -> dict:
        """{'hot': {paper_id: rank}, 'trending': {...}, 'new': {...}}"""
        out = {"hot": {}, "trending": {}, "new": {}}
        for r in self._query("SELECT feed, paper_id, rank FROM feed_entries"):
            out.setdefault(r["feed"], {})[r["paper_id"]] = r["rank"]
        return out

    def texts(self, ids: list) -> list:
        """[(id, title, abstract)] for the ids that exist."""
        out = []
        for i in range(0, len(ids), 500):
            chunk = ids[i:i + 500]
            out += self._query(f"SELECT id, title, abstract FROM papers WHERE id IN ({','.join('?' * len(chunk))})", chunk)
        return out

    def backfill_ids(self, since: str) -> list:
        """Everything worth having a vector for: all feed papers, plus anything recent. Feed papers first."""
        rows = self._query(
            "SELECT p.id FROM papers p LEFT JOIN (SELECT paper_id, MIN(rank) r FROM feed_entries GROUP BY paper_id) f "
            "ON f.paper_id = p.id WHERE f.paper_id IS NOT NULL OR p.published >= ? "
            "ORDER BY f.r IS NULL, f.r, p.published DESC", (since,))
        return [r["id"] for r in rows]
