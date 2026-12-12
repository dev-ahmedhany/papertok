""""For you" ranking. Pure functions: no HTTP, no database, easy to test.

Score = cosine(taste, paper) x 0.6 + freshness x 0.2 + hotness x 0.2
- taste: sum of the liked papers' vectors, each weighted 0.5^(age_days / 7) (half-life 7 days), normalised.
- cosine is min-max stretched across the candidates to 0..1 (raw bge cosines sit in a narrow 0.5-0.8 band, so
  unstretched they would be drowned out by freshness and hotness). Set STRETCH_COSINE = False for the literal formula.
- freshness: 1 for today, 0 at 14 days old.
- hotness: 1 / (1 + rank / 10) for the better of the Hot and Trending ranks (rank 0 = 1.0); not in either = 0.
Interest seed: with fewer than 3 likes the centroid of the chosen interests' papers counts as (3 - likes) extra likes.
Cold start (no usable likes and no seed): papers in the chosen topics first, then the rest; each group in Trending order.
Diversity: never more than 3 papers of the same track in a row.
"""
from dataclasses import dataclass
from datetime import date
from typing import Optional

import numpy as np

W_COSINE, W_FRESH, W_HOT = 0.6, 0.2, 0.2
WINDOW_DAYS = 14
HALF_LIFE_DAYS = 7.0
MAX_RUN = 3
STRETCH_COSINE = True


@dataclass
class Candidate:
    id: str
    track: str
    published: date
    vec: Optional[np.ndarray] = None
    hot_rank: Optional[int] = None
    trending_rank: Optional[int] = None


def freshness(published: date, today: date) -> float:
    return min(1.0, max(0.0, 1.0 - (today - published).days / WINDOW_DAYS))


def hotness(c: Candidate) -> float:
    ranks = [r for r in (c.hot_rank, c.trending_rank) if r is not None]
    return 1.0 / (1.0 + min(ranks) / 10.0) if ranks else 0.0


SEED_LIKES = 3   # below this many likes, the interest centroid still steers For you


def taste_vector(likes: list, now: float, seed: Optional[np.ndarray] = None, n_likes: int = 0) -> Optional[np.ndarray]:
    """likes: [(vec, liked_at_epoch)] -> unit vector, or None if there is nothing to go on.
    `seed` (unit centroid of the user's interest papers) counts as (3 - n_likes) likes while they have fewer than 3."""
    total = seed * (SEED_LIKES - n_likes) if seed is not None and n_likes < SEED_LIKES else None
    for vec, liked_at in likes:
        age_days = max(0.0, (now - liked_at) / 86400.0)
        weighted = vec * (0.5 ** (age_days / HALF_LIFE_DAYS))
        total = weighted if total is None else total + weighted
    if total is None:
        return None
    norm = np.linalg.norm(total)
    return total / norm if norm > 1e-9 else None


def diversify(ordered: list, tracks: dict, max_run: int = MAX_RUN) -> list:
    """Keep the order as much as possible, but never put more than `max_run` same-track papers in a row.
    If only one track is left, it has to go through."""
    remaining, out = list(ordered), []
    while remaining:
        run = out[-max_run:]
        blocked = len(run) == max_run and len({tracks[i] for i in run}) == 1 and tracks[run[0]]
        pick = next((i for i in remaining if not blocked or tracks[i] != tracks[run[0]]), remaining[0])
        remaining.remove(pick)
        out.append(pick)
    return out


def rank_for_you(cands: list, taste: Optional[np.ndarray], topics: list, today: date) -> list:
    """Candidate ids, best first (diversified)."""
    if not cands:
        return []
    tracks = {c.id: c.track for c in cands}
    if taste is None:  # cold start
        def key(c):
            return (c.track not in topics, c.trending_rank is None,
                    c.trending_rank if c.trending_rank is not None else 0,
                    -(freshness(c.published, today) + hotness(c)), c.id)
        return diversify([c.id for c in sorted(cands, key=key)], tracks)

    cos = np.array([float(taste @ c.vec) if c.vec is not None else 0.0 for c in cands])
    if STRETCH_COSINE:
        lo, hi = cos.min(), cos.max()
        cos = (cos - lo) / (hi - lo) if hi - lo > 1e-9 else np.full_like(cos, 0.5)
    scored = [(W_COSINE * cos[i] + W_FRESH * freshness(c.published, today) + W_HOT * hotness(c), c.id)
              for i, c in enumerate(cands)]
    scored.sort(key=lambda t: (-t[0], t[1]))
    return diversify([i for _, i in scored], tracks)
