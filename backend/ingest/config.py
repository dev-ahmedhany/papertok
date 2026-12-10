"""Paths, endpoints and the track rules shared by the ingest package."""

import os
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
DATA_DIR = REPO / "backend" / "data"
DB_PATH = DATA_DIR / "papertok.db"
REELS_DIR = DATA_DIR / "reels"
CACHE_DIR = DATA_DIR / "cache"
ENV_FILE = Path.home() / ".papertok.env"

USER_AGENT = "PaperTok/0.1 (workshop demo)"

ALPHAXIV_URL = "https://api.alphaxiv.org/mcp/v1"
HF_DAILY_URL = "https://huggingface.co/api/daily_papers"
ARXIV_API = "https://export.arxiv.org/api/query"

HOT_LIMIT = 100
HF_LIMIT = 100
NEW_PER_TRACK = 15
NEW_FETCH_PER_CATEGORY = 30
ARXIV_BATCH = 50

# Seconds between two requests to the same host (arXiv asks for 3 s).
MIN_INTERVAL = {"export.arxiv.org": 3.0}
# Cached responses older than this are fetched again. Must stay well under the
# hourly timer interval, or the timer would stamp last hour's data as fresh.
# A manual re-run within 15 minutes still reuses the responses.
CACHE_TTL = 15 * 60
# When a host answers 429 (rate limit) or 503, wait and retry this many times.
# The wait is Retry-After if the host sends it, else BACKOFF_SECONDS doubled per retry.
RETRY_LIMIT = 4
BACKOFF_SECONDS = 20

TRACKS = [
    ("ai", "AI"),
    ("security", "Security"),
    ("cloud", "Cloud"),
    ("apps", "Apps & Software"),
    ("robotics", "Robotics"),
    ("science", "Science"),
]

TRACK_OF_CATEGORY = {
    "cs.AI": "ai", "cs.LG": "ai", "cs.CL": "ai", "cs.CV": "ai", "stat.ML": "ai",
    "cs.CR": "security",
    "cs.DC": "cloud", "cs.NI": "cloud", "cs.PF": "cloud",
    "cs.SE": "apps", "cs.HC": "apps", "cs.PL": "apps",
    "cs.RO": "robotics",
}

# arXiv categories queried for the New feed. Anything whose primary category
# is not in TRACK_OF_CATEGORY lands in "science", so the science entries here
# are just a spread of other arXiv areas.
NEW_CATEGORIES = [
    "cs.AI", "cs.LG", "cs.CL", "cs.CV", "stat.ML",
    "cs.CR",
    "cs.DC", "cs.NI", "cs.PF",
    "cs.SE", "cs.HC", "cs.PL",
    "cs.RO",
    "q-bio.NC", "quant-ph", "astro-ph.CO", "cond-mat.mes-hall", "hep-th",
    "math.OC", "econ.EM", "eess.SP", "gr-qc", "math.ST", "cs.DS",
]


def track_of(primary_category: str) -> str:
    """Every paper gets exactly one track from its primary arXiv category."""
    return TRACK_OF_CATEGORY.get(primary_category, "science")


def alphaxiv_key() -> str | None:
    """ALPHAXIV_API_KEY from the environment, else from ~/.papertok.env. Never printed."""
    key = os.environ.get("ALPHAXIV_API_KEY")
    if not key and ENV_FILE.exists():
        for line in ENV_FILE.read_text(encoding="utf-8").splitlines():
            name, _, value = line.partition("=")
            if name.strip() == "ALPHAXIV_API_KEY":
                key = value.strip().strip("'\"")
    return key or None
