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

    def _has(self, table: str, column: str = None) -> bool:
        """The ingest agent migrates the db; until it has, the new table/columns are simply not there."""
        if column is None:
            return bool(self._query("SELECT 1 FROM sqlite_master WHERE type='table' AND name=?", (table,)))
        return any(r["name"] == column for r in self._query(f"PRAGMA table_info({table})"))

    def recent(self, since: str, medrxiv: bool = False) -> list:
        """Papers published on/after `since` (YYYY-MM-DD) that have a reel file. Papers from other sources (medRxiv,
        OpenAlex) only if `medrxiv` (clients with scene level >= 2; older apps would build a broken arxiv.org link
        from the id)."""
        where = "" if medrxiv or not self._has("papers", "source") else " AND COALESCE(source, 'arxiv') = 'arxiv'"
        rows = self._query(f"SELECT id, title, abstract, track, published FROM papers WHERE published >= ?{where}", (since,))
        return [r for r in rows if (self.reels_dir / f"{r['id']}.json").is_file()]

    def interest_paper_ids(self, slug: str, limit: int = 200) -> list:
        """The newest papers tagged with an interest (any source, any age), for the taste centroid."""
        if not self._has("paper_interests"):
            return []
        rows = self._query("SELECT p.id FROM paper_interests pi JOIN papers p ON p.id = pi.paper_id WHERE pi.slug = ? "
                           "ORDER BY p.published DESC, p.id DESC LIMIT ?", (slug, limit))
        return [r["id"] for r in rows]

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
        """Everything worth having a vector for: all feed papers, anything recent (medRxiv included) and every paper
        tagged with an interest (their centroid seeds For you). Feed papers first."""
        tagged = " OR p.id IN (SELECT paper_id FROM paper_interests)" if self._has("paper_interests") else ""
        rows = self._query(
            "SELECT p.id FROM papers p LEFT JOIN (SELECT paper_id, MIN(rank) r FROM feed_entries GROUP BY paper_id) f "
            f"ON f.paper_id = p.id WHERE f.paper_id IS NOT NULL OR p.published >= ?{tagged} "
            "ORDER BY f.r IS NULL, f.r, p.published DESC", (since,))
        return [r["id"] for r in rows]
