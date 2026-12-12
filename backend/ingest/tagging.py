"""Tag every paper with the interests it matches (paper_interests). Idempotent: every run rewrites the table.

The matching rules live in backend/interests.py (the API agent's loader): interests.match(title,
abstract, categories) returns the set of interest slugs. It is imported here, not at module load, so
the ingest package works on its own until that loader lands.
"""

import json


def retag(conn) -> dict[str, int]:
    """Rewrite paper_interests for every paper. Returns the number of papers per slug."""
    from .. import interests  # the loader from the API agent

    pairs = []
    for row in conn.execute("SELECT id, title, abstract, categories FROM papers").fetchall():
        for slug in sorted(interests.match(row["title"], row["abstract"], json.loads(row["categories"]))):
            pairs.append((row["id"], slug))

    counts: dict[str, int] = {}
    conn.execute("BEGIN")
    try:
        conn.execute("DELETE FROM paper_interests")
        conn.executemany("INSERT INTO paper_interests (paper_id, slug) VALUES (?, ?)", pairs)
        conn.execute("COMMIT")
    except BaseException:
        conn.execute("ROLLBACK")
        raise
    for _, slug in pairs:
        counts[slug] = counts.get(slug, 0) + 1
    return counts
