"""Mail sender interface + the ZeptoMail adapter. Tests use FakeMailer (see tests/conftest.py)."""
import logging
import os
from typing import Protocol

import httpx

log = logging.getLogger("accounts.mail")
FROM_ADDRESS = "no-reply@zadcode.com"
FROM_NAME = "PaperReels"


class Mailer(Protocol):
    def send_code(self, to: str, code: str) -> None:
        """Send the sign-in code. Raise on failure."""


class ZeptoMailer:
    """ZeptoMail HTTP API. Token = the "Send Mail token" from the ZeptoMail console (env ZEPTOMAIL_TOKEN)."""
    URL = "https://api.zeptomail.com/v1.1/email"

    def __init__(self, token: str):
        # The console shows the token with its "Zoho-enczapikey " prefix; accept it with or without.
        self.auth = token if token.lower().startswith("zoho-enczapikey") else f"Zoho-enczapikey {token}"

    def send_code(self, to: str, code: str) -> None:
        body = {
            "from": {"address": FROM_ADDRESS, "name": FROM_NAME},
            "to": [{"email_address": {"address": to}}],
            "subject": f"Your PaperReels code: {code}",
            "textbody": f"Your PaperReels sign-in code is {code}.\nIt works for 10 minutes. "
                        "If you did not ask for it, ignore this email.",
            "htmlbody": f"<p>Your PaperReels sign-in code is <b style='font-size:22px;letter-spacing:3px'>{code}</b>.</p>"
                        "<p>It works for 10 minutes. If you did not ask for it, ignore this email.</p>",
        }
        r = httpx.post(self.URL, json=body, timeout=15,
                       headers={"Authorization": self.auth, "Accept": "application/json"})
        r.raise_for_status()


def mailer_from_env():
    token = os.environ.get("ZEPTOMAIL_TOKEN", "").strip()
    return ZeptoMailer(token) if token else None


def mask_email(email: str) -> str:
    """For logs only: a***@example.com"""
    local, _, domain = email.partition("@")
    return f"{local[:1]}***@{domain}"
