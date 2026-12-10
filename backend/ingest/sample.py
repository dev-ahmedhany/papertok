"""Sample mode: about 100 recent papers spread across every arXiv archive track.

Each archive track gets at least SAMPLE_MIN_PER_TRACK papers. The rest is shared out in
proportion to the archive's size (arXiv's total paper count for its categories).
A paper belongs to the track of its primary category, so cross-listed papers are not
double-counted.
"""

from . import arxiv
from .config import (
    ARXIV_TRACKS, SAMPLE_MIN_PER_TRACK, SAMPLE_POOL, SAMPLE_QUERY_BATCH, SAMPLE_TOTAL,
    arxiv_track_of, track_of,
)


def allocate(sizes: dict[str, int], available: dict[str, int], total: int, minimum: int) -> dict[str, int]:
    """How many papers each track gets. Sums to `total` unless the tracks run out of papers."""
    tracks = list(sizes)
    alloc = {t: min(minimum, available[t]) for t in tracks}
    spare = total - sum(alloc.values())
    if spare < 0:
        raise ValueError(f"{total} papers cannot cover {minimum} per track")

    weight = sum(sizes.values()) or 1
    shares = {t: spare * sizes[t] / weight for t in tracks}
    for t in tracks:
        alloc[t] += min(int(shares[t]), available[t] - alloc[t])

    # Hand out what rounding left over, largest fraction first, then biggest archive first.
    leftover = total - sum(alloc.values())
    order = sorted(tracks, key=lambda t: (-(shares[t] - int(shares[t])), -sizes[t]))
    while leftover > 0:
        gave = False
        for t in order:
            if leftover and alloc[t] < available[t]:
                alloc[t] += 1
                leftover -= 1
                gave = True
        if not gave:
            break  # every track is out of papers
    return alloc


def collect_track(net, categories: list[str], track_id: str) -> tuple[list[dict], int]:
    """Newest papers whose primary category is in this archive, and the archive's total size."""
    seen: dict[str, dict] = {}
    size = 0
    for start in range(0, len(categories), SAMPLE_QUERY_BATCH):
        batch = categories[start:start + SAMPLE_QUERY_BATCH]
        records, total = arxiv.search_categories(net, batch, SAMPLE_POOL)
        size += total
        for record in records:
            if arxiv_track_of(record["primary_category"]) == track_id:
                seen.setdefault(record["id"], record)
    newest_first = sorted(seen.values(), key=lambda r: (r["published"], r["id"]), reverse=True)
    return newest_first, size


def build_sample(net, total: int = SAMPLE_TOTAL, minimum: int = SAMPLE_MIN_PER_TRACK,
                 log=print) -> tuple[list[dict], dict[str, int], dict[str, int]]:
    """Return (picks newest first, picks per track, archive sizes). Writes nothing."""
    pools: dict[str, list[dict]] = {}
    sizes: dict[str, int] = {}
    for track_id, title, categories in ARXIV_TRACKS:
        pools[track_id], sizes[track_id] = collect_track(net, categories, track_id)
        log(f"{track_id:<8} {len(pools[track_id]):>3} recent papers, archive size {sizes[track_id]:,}")

    alloc = allocate(sizes, {t: len(p) for t, p in pools.items()}, total, minimum)
    picks = []
    for track_id, _, _ in ARXIV_TRACKS:
        for record in pools[track_id][:alloc[track_id]]:
            record["arxiv_track"] = track_id
            record["track"] = track_of(record["primary_category"])
            picks.append(record)
    picks.sort(key=lambda r: (r["published"], r["id"]), reverse=True)
    return picks, alloc, sizes


def format_picks(picks: list[dict]) -> str:
    lines = [f"{'#':>3}  {'track':<8} {'id':<14} {'published':<10} {'primary':<18} title"]
    for n, r in enumerate(picks, 1):
        title = r["title"] if len(r["title"]) <= 70 else r["title"][:67] + "..."
        lines.append(f"{n:>3}  {r['arxiv_track']:<8} {r['id']:<14} {r['published']:<10} "
                     f"{r['primary_category']:<18} {title}")
    return "\n".join(lines)
