"""FCM HTTP v1 sender (service-account OAuth, no extra libraries) and a dry-run stand-in."""
import json
import logging
import os
import time
from pathlib import Path
from typing import Protocol

import httpx
import jwt

log = logging.getLogger("accounts.push")
SCOPE = "https://www.googleapis.com/auth/firebase.messaging"
OK, UNREGISTERED, ERROR = "ok", "unregistered", "error"


class PushSender(Protocol):
    dry_run: bool

    def send(self, token: str, title: str, body: str, data: dict) -> str:
        """Return 'ok', 'unregistered' (drop this token) or 'error' (try again later)."""


def mask(token: str) -> str:
    return f"{token[:4]}…({len(token)})"


class DryRunSender:
    """No credentials: only log what would be sent."""
    dry_run = True

    def send(self, token, title, body, data):
        log.info("DRY RUN would push to %s: %s | %s %s", mask(token), title, body, data)
        return OK


class FcmV1Sender:
    dry_run = False

    def __init__(self, service_account: dict, client: httpx.Client = None):
        self.sa = service_account
        self.project = service_account["project_id"]
        self.token_uri = service_account.get("token_uri", "https://oauth2.googleapis.com/token")
        self.http = client or httpx.Client(timeout=15)
        self._access = (None, 0.0)  # (token, expires_at)

    def _access_token(self) -> str:
        token, exp = self._access
        if token and exp - 60 > time.time():
            return token
        now = int(time.time())
        assertion = jwt.encode({"iss": self.sa["client_email"], "scope": SCOPE, "aud": self.token_uri,
                                "iat": now, "exp": now + 3600}, self.sa["private_key"], algorithm="RS256")
        r = self.http.post(self.token_uri, data={"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer",
                                                 "assertion": assertion})
        r.raise_for_status()
        self._access = (r.json()["access_token"], time.time() + int(r.json().get("expires_in", 3600)))
        return self._access[0]

    def send(self, token, title, body, data):
        message = {"message": {"token": token, "notification": {"title": title, "body": body},
                               "data": {k: str(v) for k, v in data.items()}}}
        try:
            r = self.http.post(f"https://fcm.googleapis.com/v1/projects/{self.project}/messages:send",
                               json=message, headers={"Authorization": f"Bearer {self._access_token()}"})
        except (httpx.HTTPError, KeyError) as e:
            log.warning("FCM request failed for %s: %s", mask(token), type(e).__name__)
            return ERROR
        if r.status_code == 200:
            return OK
        try:
            err = r.json().get("error", {})
        except ValueError:
            err = {}
        codes = {d.get("errorCode") for d in err.get("details", []) if isinstance(d, dict)}
        if "UNREGISTERED" in codes or r.status_code == 404 or err.get("status") == "NOT_FOUND":
            return UNREGISTERED
        log.warning("FCM %s for %s: %s", r.status_code, mask(token), err.get("status", ""))
        return ERROR


def sender_from_env() -> PushSender:
    path = os.environ.get("FCM_SERVICE_ACCOUNT", "").strip()
    if not path:
        return DryRunSender()
    try:
        return FcmV1Sender(json.loads(Path(path).read_text()))
    except (OSError, ValueError, KeyError):
        log.warning("FCM_SERVICE_ACCOUNT is set but unreadable or invalid: falling back to dry run")
        return DryRunSender()
