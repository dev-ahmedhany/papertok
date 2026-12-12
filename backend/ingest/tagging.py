"""Tag every paper with the interests it matches (paper_interests). Idempotent: every run rewrites the table.

The matching rules live in backend/interests.py (the API agent's loader). It is imported here, not at module
load, so the ingest package works on its own until that loader lands.

Two rules:
- A paper from an interest source (medRxiv, OpenAlex: the sources an interest is built from) is matched as the
  loader matches it: a category or a keyword in the title or abstract.
- Any other paper (arXiv and the rest) needs a keyword in its TITLE, or at least two different keywords in its
  ABSTRACT. One stray word in an abstract (a dental-pain dataset in an EDA paper) is not enough.
"""

import json
import re

INTEREST_SOURCES = frozenset({"medrxiv", "openalex"})
MIN_ABSTRACT_KEYWORDS = 2


def _word_regex(keyword: str):
    return re.compile(r"\b" + r"\s+".join(re.escape(w) for w in keyword.split()) + r"\b", re.I)


def strict_slugs(title, abstract, rules) -> set:
    """Slugs whose keywords hit the title, or hit at least MIN_ABSTRACT_KEYWORDS distinct keywords in the abstract.
    `rules` = [(slug, [compiled keyword regexes])]."""
    slugs = set()
    for slug, words in rules:
        if any(w.search(title or "") for w in words):
            slugs.add(slug)
            continue
        hits = sum(1 for w in words if w.search(abstract or ""))
        if hits >= MIN_ABSTRACT_KEYWORDS:
            slugs.add(slug)
    return slugs


def retag(conn) -> dict[str, int]:
    """Rewrite paper_interests for every paper. Returns the number of papers per slug."""
    from .. import interests  # the loader from the API agent

    rules = [(d["slug"], [_word_regex(k) for k in d.get("match", {}).get("keywords", [])])
             for d in interests.enabled()]
    pairs = []
    rows = conn.execute("SELECT id, source, title, abstract, categories FROM papers").fetchall()
    for row in rows:
        if row["source"] in INTEREST_SOURCES:
            slugs = interests.match(row["title"], row["abstract"], json.loads(row["categories"]))
        else:
            slugs = strict_slugs(row["title"], row["abstract"], rules)
        for slug in sorted(slugs):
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
