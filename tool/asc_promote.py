#!/usr/bin/env python3
"""App Store: attach the latest processed TestFlight build to a version and submit it for review.

usage: tool/asc_promote.py [--version 1.0] [--bundle com.zadcode.paperreels] [--submit]
Without --submit it is a dry run: it only READS from App Store Connect and prints the plan.
env:   ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH (AuthKey .p8). Needs `pip install pyjwt cryptography`.
"""
import argparse
import json
import os
import sys
import urllib.parse
import urllib.request

sys.path.insert(0, os.path.dirname(__file__))
from asc_team_id import make_token  # noqa: E402

BASE = "https://api.appstoreconnect.apple.com"


def http_api(token):
    def call(method, path, body=None, **query):
        url = BASE + path + ("?" + urllib.parse.urlencode(query) if query else "")
        req = urllib.request.Request(url, method=method, headers={
            "Authorization": f"Bearer {token}", "Content-Type": "application/json"},
            data=json.dumps(body).encode() if body is not None else None)
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                raw = r.read()
        except urllib.error.HTTPError as e:
            sys.exit(f"{method} {path} -> {e.code}: {e.read().decode()[:600]}")
        return json.loads(raw) if raw else {}
    return call


def plan(api, bundle, version, submit, say=print):
    app = api("GET", "/v1/apps", **{"filter[bundleId]": bundle})["data"]
    if not app:
        sys.exit(f"no app with bundle id {bundle} in App Store Connect")
    app_id = app[0]["id"]
    builds = api("GET", "/v1/builds", **{"filter[app]": app_id, "filter[processingState]": "VALID",
                                          "filter[expired]": "false", "sort": "-uploadedDate", "limit": "1"})["data"]
    if not builds:
        sys.exit("no processed (VALID) TestFlight build yet; wait for processing, then retry")
    build = builds[0]
    b = build["attributes"]
    say(f"latest processed build: id={build['id']} number={b.get('version')} uploaded={b.get('uploadedDate')}")
    if b.get("usesNonExemptEncryption") is None:
        say("WARNING: export compliance is not answered for this build (set ITSAppUsesNonExemptEncryption=false in Info.plist)")
    versions = api("GET", f"/v1/apps/{app_id}/appStoreVersions",
                   **{"filter[versionString]": version, "filter[platform]": "IOS"})["data"]
    if versions:
        v = versions[0]
        state = v["attributes"]["appStoreState"]
        say(f"version {version}: id={v['id']} state={state}")
        if state not in ("PREPARE_FOR_SUBMISSION", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED"):
            sys.exit(f"version {version} is {state}; it can no longer take a new build")
        vid = v["id"]
    else:
        say(f"version {version} does not exist yet: it would be created")
        vid = None
    say(f"plan: attach build {b.get('version')} to {version}, then create a review submission and submit it")
    if not submit:
        say("DRY RUN: nothing changed")
        return
    if vid is None:
        vid = api("POST", "/v1/appStoreVersions", {"data": {"type": "appStoreVersions",
            "attributes": {"platform": "IOS", "versionString": version},
            "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})["data"]["id"]
    api("PATCH", f"/v1/appStoreVersions/{vid}/relationships/build", {"data": {"type": "builds", "id": build["id"]}})
    sub = api("POST", "/v1/reviewSubmissions", {"data": {"type": "reviewSubmissions", "attributes": {"platform": "IOS"},
        "relationships": {"app": {"data": {"type": "apps", "id": app_id}}}}})["data"]["id"]
    api("POST", "/v1/reviewSubmissionItems", {"data": {"type": "reviewSubmissionItems", "relationships": {
        "reviewSubmission": {"data": {"type": "reviewSubmissions", "id": sub}},
        "appStoreVersion": {"data": {"type": "appStoreVersions", "id": vid}}}}})
    api("PATCH", f"/v1/reviewSubmissions/{sub}", {"data": {"type": "reviewSubmissions", "id": sub,
                                                              "attributes": {"submitted": True}}})
    say(f"SUBMITTED for review: version {version}, build {b.get('version')}")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--version", default="1.0")
    p.add_argument("--bundle", default="com.zadcode.paperreels")
    p.add_argument("--submit", action="store_true")
    a = p.parse_args()
    key = open(os.environ["ASC_KEY_PATH"]).read()
    plan(http_api(make_token(os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"], key)), a.bundle, a.version, a.submit)


if __name__ == "__main__":
    main()
