#!/usr/bin/env python3
"""CI check for interest links: assetlinks has both fingerprints, the AASA parses and excludes reserved paths
before the catch-all, the Android intent filter and the iOS associated domain are in place."""
import json, re, sys
from pathlib import Path
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
HOST, PKG, APPID = "paperreels.zadcode.com", "com.zadcode.paperreels", "486D2GX846.com.zadcode.paperreels"
FPS = ["24:5D:C7:A0:E0:BB:03:CE:B8:92:8E:CB:35:1C:D9:41:B8:01:67:A4:1B:81:04:64:C3:06:37:39:25:09:1B:AA",
       "93:BA:AF:CD:E6:68:70:5C:AF:26:4C:15:3D:EC:62:BC:E4:7F:94:C8:BC:A2:1C:02:ED:20:EE:9C:B5:8B:81:56"]
RESERVED = ["gallery", "privacy", "terms", "support", "delete-account", "v1", "og", "well-known", "assets", "icons",
            "canvaskit", "favicon", "manifest", "index", "app", "api", "login", "signin", "me", "admin"]
bad = 0


def check(ok, msg):
    global bad
    bad += not ok
    print(("OK  " if ok else "BAD ") + msg)


wk = ROOT / "app/web/well-known"
try:
    al = json.loads((wk / "assetlinks.json").read_text())
    t = al[0]["target"]
    check(t["package_name"] == PKG, "assetlinks package " + PKG)
    for fp in FPS:
        check(fp in t["sha256_cert_fingerprints"], "assetlinks has fingerprint " + fp[:11] + "...")
    check(all(re.fullmatch(r"([0-9A-F]{2}:){31}[0-9A-F]{2}", f) for f in t["sha256_cert_fingerprints"]), "fingerprints well formed")
except Exception as e:
    check(False, f"assetlinks.json: {e}")
try:
    d = json.loads((wk / "apple-app-site-association").read_text())["applinks"]["details"][0]
    check(APPID in d["appIDs"], "AASA appID " + APPID)
    comps = d["components"]
    paths = [c["/"] for c in comps]
    check(paths[-1] == "/*" and not comps[-1].get("exclude"), "AASA ends with the include-all /*")
    for r in ["/" + x for x in RESERVED] + ["/.well-known/*"]:
        check(r in paths and paths.index(r) < paths.index("/*") and comps[paths.index(r)].get("exclude"), f"AASA excludes {r} before /*")
except Exception as e:
    check(False, f"apple-app-site-association: {e}")
ns = "{http://schemas.android.com/apk/res/android}"
man = ET.parse(ROOT / "app/android/app/src/main/AndroidManifest.xml").getroot()
ok = False
for f in man.iter("intent-filter"):
    datas = [x.attrib for x in f.findall("data")]
    if f.get(ns + "autoVerify") == "true" and any(x.get(ns + "scheme") == "https" and x.get(ns + "host") == HOST for x in datas) \
            and "android.intent.category.BROWSABLE" in [c.get(ns + "name") for c in f.findall("category")]:
        ok = True
check(ok, f"AndroidManifest has an autoVerify https filter for {HOST}")
check(f"applinks:{HOST}" in (ROOT / "app/ios/Runner/Runner.entitlements").read_text(), "Runner.entitlements has applinks:" + HOST)
sys.exit(1 if bad else 0)
