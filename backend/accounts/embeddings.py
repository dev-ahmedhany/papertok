"""One vector per paper (title + abstract) from a small local model: BAAI/bge-small-en-v1.5 through fastembed
(ONNX on CPU, no torch). Vectors live in the `embeddings` table of accounts.db.

    python -m backend.accounts.embeddings backfill [--days 30] [--limit N]   # also the incremental update: run after each ingest
    python -m backend.accounts.embeddings stats

Env: PAPERTOK_DB (papers db), FASTEMBED_CACHE (model files, default backend/data/models/fastembed).
"""
import argparse
import logging
import os
import sys
from datetime import date, timedelta
from pathlib import Path
from typing import Protocol

import numpy as np

from .db import Db
from .papers import PapersDb, papers_db_path

log = logging.getLogger("accounts.embeddings")
MODEL = "BAAI/bge-small-en-v1.5"


class Embedder(Protocol):
    model: str

    def embed(self, texts: list) -> np.ndarray:
        """(n, dim) float32, each row L2-normalised."""


class FastEmbedder:
    model = MODEL

    def __init__(self, cache_dir: Path = None):
        self.cache_dir = str(cache_dir or os.environ.get("FASTEMBED_CACHE")
                             or Path(__file__).resolve().parents[1] / "data" / "models" / "fastembed")
        self._m = None

    def embed(self, texts):
        if self._m is None:  # loaded on first use, so importing the service stays instant
            from fastembed import TextEmbedding
            self._m = TextEmbedding(MODEL, cache_dir=self.cache_dir)
        vecs = np.array(list(self._m.embed(texts)), dtype=np.float32)
        return vecs / np.maximum(np.linalg.norm(vecs, axis=1, keepdims=True), 1e-9)


def paper_text(title: str, abstract: str) -> str:
    return f"{' '.join(title.split())}. {' '.join(abstract.split())}"[:2000]


def to_blob(vec: np.ndarray) -> bytes:
    return np.asarray(vec, dtype=np.float32).tobytes()


def from_blob(blob: bytes) -> np.ndarray:
    return np.frombuffer(blob, dtype=np.float32)


def embed_missing(db: Db, papers: PapersDb, embedder: Embedder, ids: list, cap: int = None, batch: int = 32) -> int:
    """Embed the papers in `ids` that have no vector yet (at most `cap`). Returns how many were added."""
    have = db.embedded_ids(embedder.model)
    todo = [i for i in dict.fromkeys(ids) if i not in have]
    if cap is not None:
        todo = todo[:cap]
    rows = {r["id"]: r for r in papers.texts(todo)}
    todo = [i for i in todo if i in rows]
    done = 0
    for k in range(0, len(todo), batch):
        chunk = todo[k:k + batch]
        vecs = embedder.embed([paper_text(rows[i]["title"], rows[i]["abstract"]) for i in chunk])
        db.put_embeddings(embedder.model, [(i, vecs.shape[1], to_blob(v)) for i, v in zip(chunk, vecs)])
        done += len(chunk)
    return done


def main(argv=None, embedder: Embedder = None) -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["backfill", "stats"])
    ap.add_argument("--days", type=int, default=30, help="besides feed papers, embed papers published this recently")
    ap.add_argument("--limit", type=int, help="stop after this many new vectors")
    ap.add_argument("--data-dir", default=os.environ.get("ACCOUNTS_DATA_DIR"))
    args = ap.parse_args(argv)
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(name)s %(message)s")
    data_dir = Path(args.data_dir) if args.data_dir else Path(__file__).resolve().parents[1] / "data"
    db, papers = Db(data_dir / "accounts.db"), PapersDb(papers_db_path())
    embedder = embedder or FastEmbedder()
    if args.command == "stats":
        print(f"vectors: {len(db.embedded_ids(embedder.model))}  model: {embedder.model}  papers db: {papers.path}")
        return 0
    since = (date.today() - timedelta(days=args.days)).isoformat()
    ids = papers.backfill_ids(since)
    added = embed_missing(db, papers, embedder, ids, cap=args.limit)
    print(f"embedded {added} new papers ({len(ids)} candidates, {len(db.embedded_ids(embedder.model))} vectors total)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
