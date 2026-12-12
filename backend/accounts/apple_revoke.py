"""Sign in with Apple: keep the user's refresh token and revoke it when the account is deleted (App Store rule 5.1.1(v)).

Flow: the app sends the `authorization_code` next to the identity token. We exchange it at Apple's /auth/token for a
refresh token (client secret = a short-lived ES256 JWT signed with our Apple key) and store it ENCRYPTED. On account
deletion we call /auth/revoke with it. Everything here is best effort: a missing config, a missing data key or an Apple
error is logged and skipped, it never fails a sign-in or a deletion.

Env: APPLE_TEAM_ID, APPLE_SIGNIN_KEY_ID, APPLE_SIGNIN_KEY_P8 (path of the .p8 file), PAPERTOK_DATA_KEY (any long
random string; the Fernet key is derived from it). Without PAPERTOK_DATA_KEY no token is stored (and none is exchanged).
"""
import base64
import hashlib
import logging
import os
import time
from typing import Optional

import httpx
import jwt
from cryptography.fernet import Fernet, InvalidToken

log = logging.getLogger("accounts")
APPLE_BASE = "https://appleid.apple.com"
SECRET_TTL = 300        # the client secret only has to live for one request


def fernet_from(data_key: str) -> Optional[Fernet]:
    """A Fernet built from PAPERTOK_DATA_KEY (None if unset). The key never leaves the process or the env file."""
    if not data_key:
        return None
    return Fernet(base64.urlsafe_b64encode(hashlib.sha256(("papertok-apple-token|" + data_key).encode()).digest()))


class AppleAuth:
    def __init__(self, team_id: str, key_id: str, key_pem: str, data_key: str, http: httpx.Client = None,
                 base: str = APPLE_BASE, clock=time.time):
        self.team_id, self.key_id, self.key_pem, self.base, self.clock = team_id, key_id, key_pem, base.rstrip("/"), clock
        self.fernet = fernet_from(data_key)
        self.http = http or httpx.Client(timeout=10, headers={"User-Agent": "PaperReels-accounts/0.1"})

    @classmethod
    def from_env(cls) -> Optional["AppleAuth"]:
        team, key_id, path = (os.environ.get(k, "").strip() for k in ("APPLE_TEAM_ID", "APPLE_SIGNIN_KEY_ID", "APPLE_SIGNIN_KEY_P8"))
        if not (team and key_id and path):
            return None
        try:
            pem = open(path, encoding="utf-8").read()
        except OSError:
            log.warning("apple revoke: APPLE_SIGNIN_KEY_P8 is not readable: token revocation is off")
            return None
        return cls(team, key_id, pem, os.environ.get("PAPERTOK_DATA_KEY", ""))

    @property
    def can_store(self) -> bool:
        return self.fernet is not None

    # ---- encryption at rest ---------------------------------------------------------------------------
    def encrypt(self, token: str) -> str:
        return self.fernet.encrypt(token.encode()).decode()

    def decrypt(self, blob: str) -> Optional[str]:
        try:
            return self.fernet.decrypt(blob.encode()).decode() if self.fernet else None
        except InvalidToken:
            return None

    # ---- Apple calls ----------------------------------------------------------------------------------
    def client_secret(self, client_id: str) -> str:
        now = int(self.clock())
        return jwt.encode({"iss": self.team_id, "iat": now, "exp": now + SECRET_TTL, "aud": APPLE_BASE, "sub": client_id},
                          self.key_pem, algorithm="ES256", headers={"kid": self.key_id})

    def exchange(self, code: str, client_id: str) -> Optional[str]:
        """authorization_code -> refresh token (None on any failure)."""
        try:
            r = self.http.post(f"{self.base}/auth/token", data={
                "client_id": client_id, "client_secret": self.client_secret(client_id), "code": code,
                "grant_type": "authorization_code"})
            token = r.json().get("refresh_token") if r.status_code == 200 else None
            if not token:
                log.warning("apple token exchange refused (HTTP %s)", r.status_code)
            return token if isinstance(token, str) and token else None
        except (httpx.HTTPError, ValueError, jwt.PyJWTError) as e:
            log.warning("apple token exchange failed: %s", type(e).__name__)
            return None

    def revoke(self, refresh_token: str, client_id: str) -> bool:
        try:
            r = self.http.post(f"{self.base}/auth/revoke", data={
                "client_id": client_id, "client_secret": self.client_secret(client_id), "token": refresh_token,
                "token_type_hint": "refresh_token"})
            if r.status_code != 200:
                log.warning("apple revoke refused (HTTP %s)", r.status_code)
            return r.status_code == 200
        except (httpx.HTTPError, jwt.PyJWTError) as e:
            log.warning("apple revoke failed: %s", type(e).__name__)
            return False
