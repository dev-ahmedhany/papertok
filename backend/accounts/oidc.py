"""Google and Apple id_token verification against their published JWKS.

`KeyProvider` is the seam: production fetches (and caches) the provider's JWKS; tests hand in a
locally generated key. Only RS256 is accepted, so `alg: none` and HS256-with-public-key tricks fail.
"""
import hashlib
import hmac
from dataclasses import dataclass
from typing import Optional, Protocol

import jwt

GOOGLE_JWKS = "https://www.googleapis.com/oauth2/v3/certs"
GOOGLE_ISSUERS = ["https://accounts.google.com", "accounts.google.com"]
APPLE_JWKS = "https://appleid.apple.com/auth/keys"
APPLE_ISSUER = "https://appleid.apple.com"
RELAY_DOMAIN = "privaterelay.appleid.com"


class KeyProvider(Protocol):
    def signing_key(self, token: str):
        """Return the public key that signed `token` (matched by its `kid`). Raise jwt.PyJWTError if unknown."""


class JwksKeyProvider:
    def __init__(self, url: str):
        self._client = jwt.PyJWKClient(url, cache_keys=True, lifespan=3600, timeout=10)

    def signing_key(self, token: str):
        return self._client.get_signing_key_from_jwt(token).key


class TokenError(Exception):
    """The token is not acceptable (bad signature, audience, issuer, expired, unverified email...)."""


@dataclass
class Identity:
    provider: str          # google | apple
    subject: str           # the provider's stable user id
    email: Optional[str]   # lower-cased, verified; None if the token carries none
    name: str = ""
    private_relay: bool = False
    audience: str = ""     # which of our client ids the token was issued for (needed to exchange its authorization code)


def _truthy(v) -> bool:
    return v is True or (isinstance(v, str) and v.lower() == "true")


def _decode(token, keys: KeyProvider, audiences, issuer):
    if not audiences:
        raise TokenError("no audiences configured")
    try:
        key = keys.signing_key(token)
        return jwt.decode(token, key, algorithms=["RS256"], audience=list(audiences), issuer=issuer,
                          leeway=30, options={"require": ["exp", "iat", "iss", "aud", "sub"]})
    except jwt.PyJWTError as e:
        raise TokenError(type(e).__name__) from e


def verify_google(token: str, keys: KeyProvider, audiences) -> Identity:
    claims = _decode(token, keys, audiences, GOOGLE_ISSUERS)
    email = (claims.get("email") or "").strip().lower()
    if not email or not _truthy(claims.get("email_verified")):
        raise TokenError("email not verified")
    return Identity("google", str(claims["sub"]), email, str(claims.get("name") or ""))


def verify_apple(token: str, keys: KeyProvider, audiences, name: str = "", nonce: Optional[str] = None) -> Identity:
    claims = _decode(token, keys, audiences, APPLE_ISSUER)
    if nonce is not None:
        # The app sent Apple sha256(nonce) (iOS/web) or the nonce itself; the token must carry one of them. This
        # stops a stolen identity token from being replayed by another client that never saw our nonce.
        got = claims.get("nonce")
        want = {nonce, hashlib.sha256(nonce.encode()).hexdigest()}
        if not isinstance(got, str) or not any(hmac.compare_digest(got.encode(), w.encode()) for w in want):
            raise TokenError("nonce mismatch")
    email = (claims.get("email") or "").strip().lower() or None
    if email and not _truthy(claims.get("email_verified")):
        raise TokenError("email not verified")
    # "Hide My Email" gives an address like xyz@privaterelay.appleid.com: real and stable per app, so we
    # accept it as the account email. It only merges with an account that used the same relay address.
    relay = bool(email) and (_truthy(claims.get("is_private_email")) or email.endswith("@" + RELAY_DOMAIN))
    aud = claims.get("aud")
    aud = next((a for a in ([aud] if isinstance(aud, str) else aud or []) if a in audiences), "")
    return Identity("apple", str(claims["sub"]), email, name.strip()[:100], relay, aud)
