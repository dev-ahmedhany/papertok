"""SQLite storage for accounts. One connection per call: simple and safe across threads.

Privacy: session tokens, email codes and rate-limit keys are stored hashed. Deleting an
account removes every row that belongs to it (no soft delete); secure_delete overwrites the pages.
"""
import hashlib
import hmac
import secrets
import sqlite3
import time
from datetime import datetime, timezone
from pathlib import Path

SESSION_DAYS = 180
CODE_TTL = 600        # seconds
CODE_MAX_TRIES = 5


def sha256(s: str) -> str:
    return hashlib.sha256(s.encode()).hexdigest()


def now_iso() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


SCHEMA = """
CREATE TABLE IF NOT EXISTS accounts (
  id TEXT PRIMARY KEY, email TEXT NOT NULL UNIQUE, name TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS identities (
  provider TEXT NOT NULL, subject TEXT NOT NULL,
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  PRIMARY KEY (provider, subject));
CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  created_at TEXT NOT NULL, expires_at INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS email_codes (
  email_hash TEXT PRIMARY KEY, code_hash TEXT NOT NULL, expires_at INTEGER NOT NULL, tries INTEGER NOT NULL DEFAULT 0);
CREATE TABLE IF NOT EXISTS saved (
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  paper_id TEXT NOT NULL, position INTEGER NOT NULL, PRIMARY KEY (account_id, paper_id));
CREATE TABLE IF NOT EXISTS devices (
  fcm_token TEXT PRIMARY KEY, account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  platform TEXT NOT NULL, tz TEXT NOT NULL, created_at TEXT NOT NULL, last_push_day TEXT,
  lang TEXT NOT NULL DEFAULT 'en');                 -- the app's language: the daily push is worded in it
CREATE TABLE IF NOT EXISTS likes (
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  paper_id TEXT NOT NULL, liked_at REAL NOT NULL, PRIMARY KEY (account_id, paper_id));
CREATE TABLE IF NOT EXISTS topics (
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  track TEXT NOT NULL, PRIMARY KEY (account_id, track));
CREATE TABLE IF NOT EXISTS interests (          -- the interest links the user picked (catalog/interests slugs)
  account_id TEXT NOT NULL REFERENCES accounts(id) ON DELETE CASCADE,
  slug TEXT NOT NULL, position INTEGER NOT NULL, PRIMARY KEY (account_id, slug));
CREATE TABLE IF NOT EXISTS embeddings (          -- public paper data, not tied to any account
  paper_id TEXT PRIMARY KEY, model TEXT NOT NULL, dim INTEGER NOT NULL, vec BLOB NOT NULL);
CREATE TABLE IF NOT EXISTS apple_tokens (        -- the Sign in with Apple refresh token, encrypted (see apple_revoke.py)
  account_id TEXT PRIMARY KEY REFERENCES accounts(id) ON DELETE CASCADE,
  client_id TEXT NOT NULL, token_enc TEXT NOT NULL, created_at TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS hits (k TEXT NOT NULL, ts REAL NOT NULL);
CREATE INDEX IF NOT EXISTS hits_k ON hits (k, ts);
CREATE INDEX IF NOT EXISTS sessions_account ON sessions (account_id);
"""


class Db:
    def __init__(self, path: Path):
        path.parent.mkdir(parents=True, exist_ok=True)
        self.path = path
        con = self.connect()
        con.execute("PRAGMA journal_mode=WAL")
        con.executescript(SCHEMA)
        # devices.lang came with the ten languages (2026-12-14): an older database gets the column, English
        if "lang" not in {r[1] for r in con.execute("PRAGMA table_info(devices)")}:
            con.execute("ALTER TABLE devices ADD COLUMN lang TEXT NOT NULL DEFAULT 'en'")
        con.close()

    def connect(self):
        con = sqlite3.connect(self.path, timeout=5, isolation_level=None)
        con.row_factory = sqlite3.Row
        con.execute("PRAGMA foreign_keys=ON")
        con.execute("PRAGMA secure_delete=ON")
        con.execute("PRAGMA synchronous=NORMAL")
        return con

    def _tx(self):
        con = self.connect()
        con.execute("BEGIN IMMEDIATE")
        return con

    # ---- rate limits -------------------------------------------------------------------------
    def hit(self, bucket: str, limit: int, window: float, now: float = None) -> bool:
        """Sliding window. Records one hit and says whether the bucket is still within `limit`."""
        now = time.time() if now is None else now
        con = self._tx()
        try:
            con.execute("DELETE FROM hits WHERE k=? AND ts<=?", (bucket, now - window))
            con.execute("DELETE FROM hits WHERE ts<=?", (now - 86400,))  # nothing (hashed IPs included) outlives a day
            (n,) = con.execute("SELECT COUNT(*) FROM hits WHERE k=?", (bucket,)).fetchone()
            ok = n < limit
            if ok:
                con.execute("INSERT INTO hits VALUES (?,?)", (bucket, now))
            con.execute("COMMIT")
            return ok
        finally:
            con.close()

    # ---- email codes -------------------------------------------------------------------------
    def put_code(self, email_hash: str, code_hash: str, now: int = None):
        now = int(time.time()) if now is None else now
        con = self.connect()
        con.execute("INSERT INTO email_codes VALUES (?,?,?,0) ON CONFLICT(email_hash) DO UPDATE "
                    "SET code_hash=?, expires_at=?, tries=0", (email_hash, code_hash, now + CODE_TTL, code_hash, now + CODE_TTL))
        con.close()

    def check_code(self, email_hash: str, code_hash: str, now: int = None) -> str:
        """'ok' | 'bad_code' | 'expired' | 'too_many_tries'. Every attempt uses up one try."""
        now = int(time.time()) if now is None else now
        con = self._tx()
        try:
            row = con.execute("SELECT * FROM email_codes WHERE email_hash=?", (email_hash,)).fetchone()
            if row is None:
                result = "bad_code"
            elif row["expires_at"] < now:
                con.execute("DELETE FROM email_codes WHERE email_hash=?", (email_hash,))
                result = "expired"
            elif row["tries"] >= CODE_MAX_TRIES:
                result = "too_many_tries"
            else:
                con.execute("UPDATE email_codes SET tries=tries+1 WHERE email_hash=?", (email_hash,))
                if hmac.compare_digest(row["code_hash"], code_hash):
                    con.execute("DELETE FROM email_codes WHERE email_hash=?", (email_hash,))
                    result = "ok"
                else:
                    result = "bad_code"
            con.execute("COMMIT")
            return result
        finally:
            con.close()

    # ---- accounts + sessions -----------------------------------------------------------------
    def resolve_account(self, provider: str, subject: str, email: str, name: str = "") -> sqlite3.Row:
        """The account for a verified sign-in: known identity, else same verified email, else new.
        This is why Google + email for one person give ONE account."""
        con = self._tx()
        try:
            row = con.execute("SELECT a.* FROM identities i JOIN accounts a ON a.id=i.account_id "
                              "WHERE i.provider=? AND i.subject=?", (provider, subject)).fetchone()
            if row is None and email:
                row = con.execute("SELECT * FROM accounts WHERE email=?", (email,)).fetchone()
            if row is None:
                if not email:
                    con.execute("ROLLBACK")
                    return None
                account_id = secrets.token_hex(16)
                con.execute("INSERT INTO accounts VALUES (?,?,?,?)", (account_id, email, name, now_iso()))
                row = con.execute("SELECT * FROM accounts WHERE id=?", (account_id,)).fetchone()
            elif name and not row["name"]:
                con.execute("UPDATE accounts SET name=? WHERE id=?", (name, row["id"]))
                row = con.execute("SELECT * FROM accounts WHERE id=?", (row["id"],)).fetchone()
            con.execute("INSERT OR IGNORE INTO identities VALUES (?,?,?)", (provider, subject, row["id"]))
            con.execute("COMMIT")
            return row
        finally:
            con.close()

    def create_session(self, account_id: str, token_hash: str, now: int = None) -> int:
        now = int(time.time()) if now is None else now
        expires = now + SESSION_DAYS * 86400
        con = self.connect()
        con.execute("DELETE FROM sessions WHERE expires_at<?", (now,))  # tidy expired ones
        con.execute("INSERT INTO sessions VALUES (?,?,?,?)", (token_hash, account_id, now_iso(), expires))
        con.close()
        return expires

    def account_for_session(self, token_hash: str, now: int = None):
        now = int(time.time()) if now is None else now
        con = self.connect()
        try:
            return con.execute("SELECT a.* FROM sessions s JOIN accounts a ON a.id=s.account_id "
                               "WHERE s.token_hash=? AND s.expires_at>=?", (token_hash, now)).fetchone()
        finally:
            con.close()

    def put_apple_token(self, account_id: str, client_id: str, token_enc: str):
        con = self.connect()
        con.execute("INSERT INTO apple_tokens VALUES (?,?,?,?) ON CONFLICT(account_id) DO UPDATE "
                    "SET client_id=?, token_enc=?, created_at=?", (account_id, client_id, token_enc, now_iso(),
                                                                 client_id, token_enc, now_iso()))
        con.close()

    def get_apple_token(self, account_id: str):
        con = self.connect()
        try:
            return con.execute("SELECT client_id, token_enc FROM apple_tokens WHERE account_id=?", (account_id,)).fetchone()
        finally:
            con.close()

    def delete_session(self, token_hash: str):
        con = self.connect()
        con.execute("DELETE FROM sessions WHERE token_hash=?", (token_hash,))
        con.close()

    def providers(self, account_id: str) -> list:
        con = self.connect()
        try:
            return sorted({r["provider"] for r in con.execute(
                "SELECT provider FROM identities WHERE account_id=?", (account_id,))})
        finally:
            con.close()

    def delete_account(self, account_id: str, email_hash: str):
        """Hard delete: the account and everything hanging off it."""
        con = self._tx()
        try:
            for table in ("sessions", "devices", "saved", "likes", "topics", "interests", "identities", "apple_tokens"):
                con.execute(f"DELETE FROM {table} WHERE account_id=?", (account_id,))
            con.execute("DELETE FROM email_codes WHERE email_hash=?", (email_hash,))
            con.execute("DELETE FROM accounts WHERE id=?", (account_id,))
            con.execute("COMMIT")
        finally:
            con.close()

    # ---- saved papers ------------------------------------------------------------------------
    def get_saved(self, account_id: str) -> list:
        con = self.connect()
        try:
            return [r["paper_id"] for r in con.execute(
                "SELECT paper_id FROM saved WHERE account_id=? ORDER BY position", (account_id,))]
        finally:
            con.close()

    def set_saved(self, account_id: str, paper_ids: list):
        con = self._tx()
        try:
            con.execute("DELETE FROM saved WHERE account_id=?", (account_id,))
            con.executemany("INSERT INTO saved VALUES (?,?,?)", [(account_id, p, i) for i, p in enumerate(paper_ids)])
            con.execute("COMMIT")
        finally:
            con.close()

    # ---- devices -----------------------------------------------------------------------------
    def upsert_device(self, account_id: str, fcm_token: str, platform: str, tz: str, lang: str = "en"):
        con = self.connect()
        # A token belongs to one account: signing in as someone else on the same phone moves it.
        con.execute("INSERT INTO devices (fcm_token, account_id, platform, tz, created_at, last_push_day, lang) "
                    "VALUES (?,?,?,?,?,NULL,?) ON CONFLICT(fcm_token) DO UPDATE "
                    "SET account_id=?, platform=?, tz=?, lang=?",
                    (fcm_token, account_id, platform, tz, now_iso(), lang, account_id, platform, tz, lang))
        con.close()

    def delete_device(self, account_id: str, fcm_token: str):
        con = self.connect()
        con.execute("DELETE FROM devices WHERE fcm_token=? AND account_id=?", (fcm_token, account_id))
        con.close()

    def all_devices(self) -> list:
        con = self.connect()
        try:
            return con.execute("SELECT * FROM devices").fetchall()
        finally:
            con.close()

    def drop_device_token(self, fcm_token: str):
        con = self.connect()
        con.execute("DELETE FROM devices WHERE fcm_token=?", (fcm_token,))
        con.close()

    def mark_pushed(self, fcm_token: str, day: str):
        con = self.connect()
        con.execute("UPDATE devices SET last_push_day=? WHERE fcm_token=?", (day, fcm_token))
        con.close()

    # ---- likes + topics (For you) --------------------------------------------------------------
    def like(self, account_id: str, paper_id: str, ts: float, max_likes: int) -> bool:
        """Idempotent; liking again refreshes the time. False if the account is at its like limit."""
        con = self._tx()
        try:
            known = con.execute("SELECT 1 FROM likes WHERE account_id=? AND paper_id=?", (account_id, paper_id)).fetchone()
            (n,) = con.execute("SELECT COUNT(*) FROM likes WHERE account_id=?", (account_id,)).fetchone()
            if not known and n >= max_likes:
                con.execute("ROLLBACK")
                return False
            con.execute("INSERT INTO likes VALUES (?,?,?) ON CONFLICT(account_id, paper_id) DO UPDATE SET liked_at=?",
                        (account_id, paper_id, ts, ts))
            con.execute("COMMIT")
            return True
        finally:
            con.close()

    def unlike(self, account_id: str, paper_id: str):
        con = self.connect()
        con.execute("DELETE FROM likes WHERE account_id=? AND paper_id=?", (account_id, paper_id))
        con.close()

    def get_likes(self, account_id: str) -> list:
        """[(paper_id, liked_at)] newest first."""
        con = self.connect()
        try:
            return [(r["paper_id"], r["liked_at"]) for r in con.execute(
                "SELECT paper_id, liked_at FROM likes WHERE account_id=? ORDER BY liked_at DESC, paper_id", (account_id,))]
        finally:
            con.close()

    def set_topics(self, account_id: str, tracks: list):
        con = self._tx()
        try:
            con.execute("DELETE FROM topics WHERE account_id=?", (account_id,))
            con.executemany("INSERT INTO topics VALUES (?,?)", [(account_id, t) for t in tracks])
            con.execute("COMMIT")
        finally:
            con.close()

    def get_topics(self, account_id: str) -> list:
        con = self.connect()
        try:
            return [r["track"] for r in con.execute("SELECT track FROM topics WHERE account_id=? ORDER BY rowid", (account_id,))]
        finally:
            con.close()

    def set_interests(self, account_id: str, slugs: list):
        con = self._tx()
        try:
            con.execute("DELETE FROM interests WHERE account_id=?", (account_id,))
            con.executemany("INSERT INTO interests VALUES (?,?,?)", [(account_id, s, i) for i, s in enumerate(slugs)])
            con.execute("COMMIT")
        finally:
            con.close()

    def get_interests(self, account_id: str) -> list:
        con = self.connect()
        try:
            return [r["slug"] for r in con.execute("SELECT slug FROM interests WHERE account_id=? ORDER BY position", (account_id,))]
        finally:
            con.close()

    # ---- embeddings ----------------------------------------------------------------------------
    def put_embeddings(self, model: str, rows: list):
        """rows: [(paper_id, dim, blob)]"""
        con = self.connect()
        con.executemany("INSERT OR REPLACE INTO embeddings VALUES (?,?,?,?)", [(p, model, d, b) for p, d, b in rows])
        con.close()

    def get_embeddings(self, model: str, paper_ids: list) -> dict:
        """{paper_id: (dim, blob)} for ids that have a vector of this model."""
        out, con = {}, self.connect()
        try:
            for i in range(0, len(paper_ids), 500):
                chunk = paper_ids[i:i + 500]
                q = f"SELECT paper_id, dim, vec FROM embeddings WHERE model=? AND paper_id IN ({','.join('?' * len(chunk))})"
                out.update({r["paper_id"]: (r["dim"], r["vec"]) for r in con.execute(q, [model, *chunk])})
            return out
        finally:
            con.close()

    def embedded_ids(self, model: str) -> set:
        con = self.connect()
        try:
            return {r[0] for r in con.execute("SELECT paper_id FROM embeddings WHERE model=?", (model,))}
        finally:
            con.close()
