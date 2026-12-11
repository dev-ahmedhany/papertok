#!/usr/bin/env python3
"""Google Play: promote one versionCode from the internal track to production at 100%.

usage: tool/play_promote.py --version-code 12 [--package com.zadcode.paperreels] [--promote]
Without --promote it is a dry run: it opens an edit, READS the tracks, deletes the edit and prints the plan.
env:   PLAY_SERVICE_ACCOUNT_JSON (the service account key, as text). Needs `pip install pyjwt cryptography`.
Which countries the app is available in is a Play Console setting (Production > Countries/regions); this
script does not change it.
"""
import argparse
import json
import os
import sys
import time
import urllib.parse
import urllib.request

import jwt

API = "https://androidpublisher.googleapis.com/androidpublisher/v3/applications"


def access_token(sa):
    now = int(time.time())
    assertion = jwt.encode({"iss": sa["client_email"], "scope": "https://www.googleapis.com/auth/androidpublisher",
                            "aud": "https://oauth2.googleapis.com/token", "iat": now, "exp": now + 600},
                           sa["private_key"], algorithm="RS256")
    data = urllib.parse.urlencode({"grant_type": "urn:ietf:params:oauth:grant-type:jwt-bearer", "assertion": assertion}).encode()
    with urllib.request.urlopen("https://oauth2.googleapis.com/token", data, timeout=60) as r:
        return json.load(r)["access_token"]


def http_api(token):
    def call(method, path, body=None):
        req = urllib.request.Request(path, method=method, headers={
            "Authorization": f"Bearer {token}", "Content-Type": "application/json"},
            data=json.dumps(body).encode() if body is not None else None)
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                raw = r.read()
        except urllib.error.HTTPError as e:
            sys.exit(f"{method} {path} -> {e.code}: {e.read().decode()[:600]}")
        return json.loads(raw) if raw else {}
    return call


def plan(api, package, code, promote, say=print):
    base = f"{API}/{package}"
    edit = api("POST", f"{base}/edits", {})["id"]
    try:
        internal = api("GET", f"{base}/edits/{edit}/tracks/internal")
        found = [r for r in internal.get("releases", []) if str(code) in [str(c) for c in r.get("versionCodes", [])]]
        if not found:
            have = [r.get("versionCodes") for r in internal.get("releases", [])]
            sys.exit(f"versionCode {code} is not on the internal track (found: {have})")
        rel = found[0]
        say(f"internal release: versionCodes={rel['versionCodes']} name={rel.get('name')} status={rel.get('status')}")
        if rel.get("status") != "completed":
            sys.exit(f"the internal release is '{rel.get('status')}', not completed")
        say(f"plan: release versionCode {code} to production, 100% (no userFraction), release notes copied")
        if not promote:
            say("DRY RUN: nothing changed")
            return
        release = {"versionCodes": [str(code)], "status": "completed"}
        for k in ("name", "releaseNotes"):
            if rel.get(k):
                release[k] = rel[k]
        api("PUT", f"{base}/edits/{edit}/tracks/production", {"track": "production", "releases": [release]})
        api("POST", f"{base}/edits/{edit}:commit")
        edit = None
        say(f"PROMOTED versionCode {code} to production at 100%")
    finally:
        if edit:
            api("DELETE", f"{base}/edits/{edit}")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--version-code", type=int, required=True)
    p.add_argument("--package", default="com.zadcode.paperreels")
    p.add_argument("--promote", action="store_true")
    a = p.parse_args()
    sa = json.loads(os.environ["PLAY_SERVICE_ACCOUNT_JSON"])
    plan(http_api(access_token(sa)), a.package, a.version_code, a.promote)


if __name__ == "__main__":
    main()
