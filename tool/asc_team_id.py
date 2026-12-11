#!/usr/bin/env python3
"""Print the Apple team id (the bundle id's seedId) via the App Store Connect API.

usage: tool/asc_team_id.py com.zadcode.paperreels
env:   ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (the AuthKey .p8). Needs `pip install pyjwt cryptography`.
The App ID must already be registered in the developer portal (docs/store-release.md, App Store Connect step 2).
"""
import json
import os
import sys
import time
import urllib.parse
import urllib.request

import jwt


def make_token(key_id, issuer, key_pem, now=None):
    now = int(now or time.time())
    claims = {"iss": issuer, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}
    return jwt.encode(claims, key_pem, algorithm="ES256", headers={"kid": key_id, "typ": "JWT"})


def pick_team(payload, bundle):
    for item in payload.get("data", []):
        attrs = item.get("attributes", {})
        if attrs.get("identifier") == bundle and attrs.get("seedId"):
            return attrs["seedId"]
    return None


def main():
    bundle = sys.argv[1]
    with open(os.environ["ASC_KEY_PATH"]) as f:
        token = make_token(os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"], f.read())
    query = urllib.parse.urlencode({"filter[identifier]": bundle, "limit": 50})
    req = urllib.request.Request(
        "https://api.appstoreconnect.apple.com/v1/bundleIds?" + query,
        headers={"Authorization": "Bearer " + token},
    )
    with urllib.request.urlopen(req, timeout=30) as r:
        team = pick_team(json.load(r), bundle)
    if not team:
        sys.exit(f"error: bundle id {bundle} is not registered (or has no seedId); register the App ID or set APPLE_TEAM_ID")
    print(team)


if __name__ == "__main__":
    main()
