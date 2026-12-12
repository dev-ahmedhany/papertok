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
MEDRXIV_API = "https://api.biorxiv.org/details/medrxiv"
OPENALEX_API = "https://api.openalex.org"
OPENALEX_PER_PAGE = 200
OPENALEX_MIN_H_INDEX = 20   # venue h-index needed unless the venue is in DOAJ
OPENALEX_MIN_ABSTRACT = 600  # characters
OPENALEX_PER_DAY = 20        # best N per publication day, by venue h-index
OPENALEX_DENTISTRY = 35      # OpenAlex field id for Dentistry
OPENALEX_BACKFILL_DAYS = 60
MEDRXIV_PAGE = 30          # the details API returns 30 items per page
MEDRXIV_BACKFILL_FROM = "2026-01-01"
ARXIV_QUERY_HITS = 50      # newest hits kept per interest arXiv query
INTEREST_WINDOW_DAYS = 7   # medRxiv window on every hourly run
INTEREST_DIR = REPO / "catalog" / "interests"  # interest files (owned by the API agent)

HOT_LIMIT = 100
HF_LIMIT = 100
NEW_PER_TRACK = 15
NEW_FETCH_PER_CATEGORY = 30
ARXIV_BATCH = 50

# Seconds between two requests to the same host (arXiv asks for 3 s).
MIN_INTERVAL = {"export.arxiv.org": 3.0, "api.biorxiv.org": 1.0, "api.openalex.org": 0.5}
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


# Sample mode: how many papers, the minimum per archive track, and how many
# papers to read per archive query (the newest ones are kept).
SAMPLE_TOTAL = 100
SAMPLE_MIN_PER_TRACK = 3
SAMPLE_POOL = 80
SAMPLE_QUERY_BATCH = 8  # categories per arXiv query (keeps each URL short)

# The full arXiv taxonomy at archive level. Each archive is one track with a display
# name and its categories. A paper's arXiv track comes from its primary category.
ARXIV_TRACKS = [
    ("cs", "Computer Science", [
        "cs.AI", "cs.AR", "cs.CC", "cs.CE", "cs.CG", "cs.CL", "cs.CR", "cs.CV", "cs.CY",
        "cs.DB", "cs.DC", "cs.DL", "cs.DM", "cs.DS", "cs.ET", "cs.FL", "cs.GL", "cs.GR",
        "cs.GT", "cs.HC", "cs.IR", "cs.IT", "cs.LG", "cs.LO", "cs.MA", "cs.MM", "cs.MS",
        "cs.NA", "cs.NE", "cs.NI", "cs.OH", "cs.OS", "cs.PF", "cs.PL", "cs.RO", "cs.SC",
        "cs.SD", "cs.SE", "cs.SI", "cs.SY",
    ]),
    ("math", "Mathematics", [
        "math.AG", "math.AP", "math.AT", "math.CA", "math.CO", "math.CT", "math.CV",
        "math.DG", "math.DS", "math.FA", "math.GM", "math.GN", "math.GR", "math.GT",
        "math.HO", "math.IT", "math.KT", "math.LO", "math.MG", "math.MP", "math.NA",
        "math.NT", "math.OA", "math.OC", "math.PR", "math.QA", "math.RA", "math.RT",
        "math.SG", "math.SP", "math.ST",
    ]),
    ("physics", "Physics", [
        "physics.acc-ph", "physics.ao-ph", "physics.app-ph", "physics.atm-clus",
        "physics.atom-ph", "physics.bio-ph", "physics.chem-ph", "physics.class-ph",
        "physics.comp-ph", "physics.data-an", "physics.ed-ph", "physics.flu-dyn",
        "physics.gen-ph", "physics.geo-ph", "physics.hist-ph", "physics.ins-det",
        "physics.med-ph", "physics.optics", "physics.plasm-ph", "physics.pop-ph",
        "physics.soc-ph", "physics.space-ph",
        "astro-ph.CO", "astro-ph.EP", "astro-ph.GA", "astro-ph.HE", "astro-ph.IM", "astro-ph.SR",
        "cond-mat.dis-nn", "cond-mat.mes-hall", "cond-mat.mtrl-sci", "cond-mat.other",
        "cond-mat.quant-gas", "cond-mat.soft", "cond-mat.stat-mech", "cond-mat.str-el",
        "cond-mat.supr-con",
        "gr-qc", "hep-ex", "hep-lat", "hep-ph", "hep-th", "math-ph",
        "nlin.AO", "nlin.CD", "nlin.CG", "nlin.PS", "nlin.SI",
        "nucl-ex", "nucl-th", "quant-ph",
    ]),
    ("q-bio", "Quantitative Biology", [
        "q-bio.BM", "q-bio.CB", "q-bio.GN", "q-bio.MN", "q-bio.NC", "q-bio.OT",
        "q-bio.PE", "q-bio.QM", "q-bio.SC", "q-bio.TO",
    ]),
    ("q-fin", "Quantitative Finance", [
        "q-fin.CP", "q-fin.EC", "q-fin.GN", "q-fin.MF", "q-fin.PM", "q-fin.PR",
        "q-fin.RM", "q-fin.ST", "q-fin.TR",
    ]),
    ("stat", "Statistics", ["stat.AP", "stat.CO", "stat.ME", "stat.ML", "stat.OT", "stat.TH"]),
    ("eess", "Electrical Engineering and Systems Science", ["eess.AS", "eess.IV", "eess.SP", "eess.SY"]),
    ("econ", "Economics", ["econ.EM", "econ.GN", "econ.TH"]),
]
ARXIV_TRACK_IDS = [track_id for track_id, _, _ in ARXIV_TRACKS]

# Archive prefix ("astro-ph", "hep-th", "cs", …) -> arXiv track id, built from the lists above.
ARCHIVE_TRACK = {
    category.split(".")[0]: track_id
    for track_id, _, categories in ARXIV_TRACKS
    for category in categories
}


def arxiv_track_of(primary_category: str) -> str | None:
    """The arXiv archive track of a primary category, or None if the archive is not in the taxonomy."""
    return ARCHIVE_TRACK.get(primary_category.split(".")[0])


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
