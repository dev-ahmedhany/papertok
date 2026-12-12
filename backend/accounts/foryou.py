""""For you" ranking. Pure functions: no HTTP, no database, easy to test.

Score = rel x 0.7 + rel x (freshness x 0.15 + hotness x 0.15)       (wave 8: freshness and hotness only count in proportion
to relevance, so a hot paper nobody in this taste cares about cannot crowd the page)
- rel: with 2+ likes the average of (cosine to the taste centroid) and (best cosine to any single like, so a user who
  likes robotics AND quantum gets both, not their mushy average); then min-max stretched across the candidates.
- MMR: the top MMR_POOL are re-ordered greedily by  0.75 x score - 0.25 x (highest cosine to what is already picked),
  so near-duplicates do not fill the page.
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

W_COSINE, W_FRESH, W_HOT = 0.7, 0.15, 0.15
MMR_LAMBDA, MMR_POOL = 0.75, 80
CLUSTER_COS = 0.65      # likes closer than this (average link) are one interest; bge: same topic 0.65-0.8, different 0.5-0.63
MAX_CLUSTERS = 4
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


def mmr_order(ids: list, scores: dict, vecs: dict, lam: float = MMR_LAMBDA, pool: int = MMR_POOL) -> list:
    """ids best-first. Greedy maximal-marginal-relevance over the first `pool`; the rest keep their order."""
    head, tail = list(ids[:pool]), list(ids[pool:])
    out = []
    while head:
        def gain(i):
            v = vecs.get(i)
            sim = max((float(v @ vecs[j]) for j in out if vecs.get(j) is not None), default=0.0) if v is not None else 0.0
            return lam * scores[i] - (1 - lam) * max(0.0, sim), -head.index(i)
        best = max(head, key=gain)
        head.remove(best)
        out.append(best)
    return out + tail


def cluster_likes(likes: list, threshold: float = CLUSTER_COS, max_clusters: int = MAX_CLUSTERS) -> list:
    """Group liked-paper vectors into interests (average-link agglomerative). -> [(unit centroid, n_likes)], biggest first."""
    groups = [[v] for v in likes]
    def cent(g):
        c = np.sum(g, axis=0); n = np.linalg.norm(c)
        return c / n if n > 1e-9 else c
    while len(groups) > 1:
        cs = [cent(g) for g in groups]
        best, pair = -1.0, None
        for a in range(len(groups)):
            for b in range(a + 1, len(groups)):
                sim = float(np.mean([x @ y for x in groups[a] for y in groups[b]]))
                if sim > best: best, pair = sim, (a, b)
        if best < threshold and len(groups) <= max_clusters:
            break
        a, b = pair
        groups[a] += groups[b]; del groups[b]
    out = sorted(((cent(g), len(g)) for g in groups), key=lambda t: -t[1])
    return out


def _quota_merge(lists: list, weights: list) -> list:
    """lists: per-interest ids best-first; weights: shares. Take from whichever interest is furthest below its share."""
    total = float(sum(weights)); shares = [w / total for w in weights]
    taken, seen, out = [0] * len(lists), set(), []
    pos = [0] * len(lists)
    n = sum(len(l) for l in lists)
    while len(out) < n:
        k = len(out) + 1
        order = sorted(range(len(lists)), key=lambda c: -(shares[c] * k - taken[c]))
        for c in order:
            while pos[c] < len(lists[c]) and lists[c][pos[c]] in seen: pos[c] += 1
            if pos[c] < len(lists[c]):
                pid = lists[c][pos[c]]; seen.add(pid); out.append(pid); taken[c] += 1; break
        else:
            break
    return out


def rank_for_you(cands: list, taste: Optional[np.ndarray], topics: list, today: date, likes: Optional[list] = None) -> list:
    """Candidate ids, best first (diversified). likes: unit vectors of the liked papers (multi-interest users)."""
    if not cands:
        return []
    tracks = {c.id: c.track for c in cands}
    if taste is None:  # cold start
        def key(c):
            return (c.track not in topics, c.trending_rank is None,
                    c.trending_rank if c.trending_rank is not None else 0,
                    -(freshness(c.published, today) + hotness(c)), c.id)
        return diversify([c.id for c in sorted(cands, key=key)], tracks)

    clusters = cluster_likes(likes) if likes and len(likes) >= 2 else []
    if len(clusters) >= 2:      # several interests: each gets a share of the page, in proportion to its likes
        lists, weights = [], []
        for cvec, n in clusters:
            lists.append(_rank_one(cands, cvec, today, [cvec]))
            weights.append(n)
        mine = {}
        for c in cands:         # a candidate competes only in the interest it is closest to
            if c.vec is None: continue
            mine[c.id] = max(range(len(clusters)), key=lambda k: float(clusters[k][0] @ c.vec))
        lists = [[i for i in l if mine.get(i, 0) == k] + [i for i in l if mine.get(i, 0) != k] for k, l in enumerate(lists)]
        return diversify(_quota_merge(lists, weights), tracks)
    cos = np.array([float(taste @ c.vec) if c.vec is not None else 0.0 for c in cands])
    if likes and len(likes) >= 2:
        best = np.array([max((float(l @ c.vec) for l in likes), default=0.0) if c.vec is not None else 0.0 for c in cands])
        cos = 0.5 * cos + 0.5 * best
    if STRETCH_COSINE:
        lo, hi = cos.min(), cos.max()
        cos = (cos - lo) / (hi - lo) if hi - lo > 1e-9 else np.full_like(cos, 0.5)
    scores = {c.id: W_COSINE * cos[i] + cos[i] * (W_FRESH * freshness(c.published, today) + W_HOT * hotness(c))
              for i, c in enumerate(cands)}
    ordered = [i for i, _ in sorted(scores.items(), key=lambda t: (-t[1], t[0]))]
    ordered = mmr_order(ordered, scores, {c.id: c.vec for c in cands})
    return diversify(ordered, tracks)


def _rank_one(cands: list, taste: np.ndarray, today: date, likes: list) -> list:
    """One interest's ranking (ids best-first), same score and MMR as the single-interest path."""
    cos = np.array([float(taste @ c.vec) if c.vec is not None else 0.0 for c in cands])
    lo, hi = cos.min(), cos.max()
    cos = (cos - lo) / (hi - lo) if hi - lo > 1e-9 else np.full_like(cos, 0.5)
    scores = {c.id: W_COSINE * cos[i] + cos[i] * (W_FRESH * freshness(c.published, today) + W_HOT * hotness(c))
              for i, c in enumerate(cands)}
    ordered = [i for i, _ in sorted(scores.items(), key=lambda t: (-t[1], t[0]))]
    return mmr_order(ordered, scores, {c.id: c.vec for c in cands})
