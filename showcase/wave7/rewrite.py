"""Wave 7 helper (agent 6): rewrite or write a dentistry reel safely.

    python3 showcase/wave7/rewrite.py show <id>...        # abstract + current scenes
    # in a batch file:  from rewrite import put, H, ...   put("<id>", [scenes...])   (accent/emoji kept from the old reel)

put() validates against the abstract, writes atomically into reels-wave7-staged/ and checks sv=0 / sv=2 on a
sandbox copy of the API (store-branch code). `publish` then moves staged reels into the live folder once
~/papertok/catalog knows their scene types: backup, atomic replace, leave audio/<id>/ alone (the voice job re-voices by text hash), check the
LIVE API at sv=0 / sv=2 (restore on failure), log the id in ~/coord/wave7/agent6.done.
Run with backend/.venv/bin/python (FastAPI needed).
"""
import json, subprocess, os, shutil, sqlite3, sys, urllib.request
from pathlib import Path

DATA = Path(os.environ.get("REELS_DATA", Path.home() / "papertok/backend/data"))
os.environ["REELS_DATA"] = str(DATA)
sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
from backend.reels import compose  # noqa: E402  (reads REELS_DATA)
from backend.reels.validate import validate_reel  # noqa: E402

API = os.environ.get("API", "http://127.0.0.1:8787")
BACKUP = DATA / "reels-wave7-backup"
DONE = Path.home() / "coord/wave7/agent6.done"
ORIGINAL = {"hook", "point", "stat", "compare", "steps", "why", "outro"}


def abstract(pid):
    con = sqlite3.connect(f"file:{DATA / 'papertok.db'}?mode=ro", uri=True)
    row = con.execute("SELECT title, abstract, source FROM papers WHERE id=?", (pid,)).fetchone()
    return row


def all_done():
    out = set()
    for f in (Path.home() / "coord/wave7").glob("*.done"):
        out |= {l.strip() for l in f.read_text().splitlines() if l.strip()}
    return out


def show(pid):
    t, a, src = abstract(pid)
    print(f"\n=== {pid} [{src}] {t}\nABSTRACT: {a}\n")
    p = DATA / "reels" / f"{pid}.json"
    if p.exists():
        r = json.loads(p.read_text())
        print("accent", r["accent"], r["emoji"])
        for s in r["scenes"]:
            print("  ", {k: v for k, v in s.items() if k != "ms"})


STAGED = DATA / "reels-wave7-staged"          # validated rewrites waiting for the live API to know the new scene types
SANDBOX = Path("/tmp/wave7-sandbox")           # a throw-away copy of the data folder for the local API check
LIVE_CATALOG = Path.home() / "papertok/catalog/scenes"


def _client():
    """The store-branch API on a COPY of the data (new scene types known), so sv=0 / sv=2 can be checked
    before the live API (running main) knows the types."""
    global _CLIENT
    if "_CLIENT" in globals():
        return _CLIENT
    (SANDBOX / "reels").mkdir(parents=True, exist_ok=True)
    if not (SANDBOX / "papertok.db").exists():
        shutil.copy2(DATA / "papertok.db", SANDBOX / "papertok.db")
        for f in (DATA / "reels").glob("*.json"):
            shutil.copy2(f, SANDBOX / "reels" / f.name)
    os.environ["PAPERTOK_DATA"] = str(SANDBOX)
    from fastapi.testclient import TestClient
    from backend.api.app import app
    _CLIENT = TestClient(app)
    return _CLIENT


def get(pid, sv, live=False):
    if not live:
        r = _client().get(f"/v1/reel/{pid}", params={"sv": sv})
        return r.status_code, (r.json() if r.status_code == 200 else {})
    try:
        with urllib.request.urlopen(f"{API}/v1/reel/{pid}?sv={sv}", timeout=10) as r:
            return r.status, json.load(r)
    except Exception as e:  # noqa: BLE001
        return getattr(e, "code", 0), {}


def check_api(pid, scenes, live=False):
    problems = []
    for sv in (0, 2):
        status, reel = get(pid, sv, live)
        types = [s["type"] for s in reel.get("scenes", [])]
        if status != 200:
            problems.append(f"sv={sv}: HTTP {status}")
        elif sv == 0 and not set(types) <= ORIGINAL:
            problems.append(f"sv=0 has new types: {sorted(set(types) - ORIGINAL)}")
        elif sv == 2 and types != [s["type"] for s in scenes]:
            problems.append(f"sv=2 scenes differ: {types}")
        elif sv == 0 and (len(types) < 5 or types[0] != "hook" or types[-1] != "outro"):
            problems.append(f"sv=0 shape {types}")
    return problems


def put(pid, scenes, accent=None, emoji=None):
    """Validate, write to the staging folder, and check sv=0 / sv=2 on the local sandbox API."""
    old = DATA / "reels" / f"{pid}.json"
    if pid in all_done() and not (STAGED / f"{pid}.json").exists():
        print(f"SKIP {pid}: already in a .done file")
        return False
    if old.exists():
        o = json.loads(old.read_text())
        accent, emoji = accent or o["accent"], emoji or o["emoji"]
    tmp = DATA / ".wave7-tmp"
    shutil.rmtree(tmp, ignore_errors=True)
    errs = compose.write_reel(pid, accent, emoji, scenes, out=str(tmp))
    if errs:
        print(f"FAIL {pid}")
        for e in errs:
            print("   -", e)
        return False
    STAGED.mkdir(exist_ok=True)
    tmp_name = STAGED / f".{pid}.json.tmp"
    shutil.copy2(tmp / f"{pid}.json", tmp_name)
    os.replace(tmp_name, STAGED / f"{pid}.json")
    shutil.rmtree(tmp, ignore_errors=True)
    _client()
    shutil.copy2(STAGED / f"{pid}.json", SANDBOX / "reels" / f"{pid}.json")
    problems = check_api(pid, scenes)
    if problems:
        print(f"STAGED but sandbox API check failed {pid}: {problems}")
        return False
    print(f"staged {pid}: {len(scenes)} scenes, sv=0 -> {len(get(pid, 0)[1]['scenes'])} original-type scenes, sv=2 ok")
    return True


def live_knows(reel):
    have = set()
    for f in LIVE_CATALOG.glob("*.json"):
        have |= {d["type"] for d in json.loads(f.read_text())["scenes"]}
    return {s["type"] for s in reel["scenes"]} <= have


def publish():
    """Move every staged reel into the live data folder, once the live catalog knows its scene types.
    Backup first (only if none yet), atomic replace, NEVER touch audio/<id>/ (the voice job re-voices changed scenes by text hash),
    check the LIVE API at sv=0 and sv=2, then log the id in agent6.done. A failing check restores the backup."""
    published = []
    for f in sorted(STAGED.glob("*.json")):
        pid = f.stem
        reel = json.loads(f.read_text())
        if not live_knows(reel):
            print(f"wait {pid}: live catalog does not know its scene types yet")
            continue
        live = DATA / "reels" / f.name
        if live.exists():
            BACKUP.mkdir(exist_ok=True)
            if not (BACKUP / f.name).exists():
                shutil.copy2(live, BACKUP / f.name)
        tmp = DATA / "reels" / f".{f.name}.tmp"
        shutil.copy2(f, tmp)
        os.replace(tmp, live)
        problems = check_api(pid, reel["scenes"], live=True)
        if problems:
            print(f"LIVE CHECK FAILED {pid}: {problems}")
            if (BACKUP / f.name).exists():
                shutil.copy2(BACKUP / f.name, tmp)
                os.replace(tmp, live)
                print("  restored the backup")
            else:
                live.unlink()
            continue
        DONE.parent.mkdir(exist_ok=True)
        with open(DONE, "a") as d:
            d.write(pid + "\n")
        f.unlink()
        print(f"published {pid}")
        published.append(pid)
    if published:
        # one voice run for the whole batch; the timer would also catch it within 10 minutes
        subprocess.run(["systemctl", "--user", "start", "--no-block", "papertok-voice.service"], check=False)
        print(f"started papertok-voice.service for {len(published)} reels")


# scene constructors, the new ones (core ones: compose.H P S C St W O)
from backend.reels.compose import H, P, S, C, St, W, O  # noqa: E402,F401
def Q(question, options, answer, explain, caption, ms=6500): return dict(type="quiz", question=question, options=options, answer=answer, explain=explain, caption=caption, ms=ms)
def TF(statement, answer, explain, caption, ms=6000): return dict(type="true_false", statement=statement, answer=answer, explain=explain, caption=caption, ms=ms)
def GN(question, answer, low, high, explain, caption, unit="", ms=6500):
    d = dict(type="guess_number", question=question, answer=answer, low=low, high=high, explain=explain, caption=caption, ms=ms)
    if unit: d["unit"] = unit
    return d
def FC(front, back, caption, ms=6000): return dict(type="flip_card", front=front, back=back, caption=caption, ms=ms)
def SC(before_label, before, after_label, after, caption, title=None, ms=6000):
    d = dict(type="slider_compare", before_label=before_label, before=before, after_label=after_label, after=after, caption=caption, ms=ms)
    if title: d["title"] = title
    return d
def DL(lines, caption, ms=7000): return dict(type="dialogue", lines=[dict(who=w, text=t) for w, t in lines], caption=caption, ms=ms)
def HL(kicker, headline, caption, source=None, ms=5000):
    d = dict(type="headline", kicker=kicker, headline=headline, caption=caption, ms=ms)
    if source: d["source"] = source
    return d
def TK(text, caption, detail=None, ms=5500):
    d = dict(type="takeaway", text=text, caption=caption, ms=ms)
    if detail: d["detail"] = detail
    return d
def HT(claim, verdict, evidence, caption, ms=6000): return dict(type="hot_take", claim=claim, verdict=verdict, evidence=evidence, caption=caption, ms=ms)
def SS(lt, ltext, rt, rtext, caption, ms=5500): return dict(type="split_screen", left_title=lt, left_text=ltext, right_title=rt, right_text=rtext, caption=caption, ms=ms)
def QN(question, answer, caption, ms=6000): return dict(type="question", question=question, answer=answer, caption=caption, ms=ms)
def SF(teaser, fact, caption, ms=5500): return dict(type="surprise_fact", teaser=teaser, fact=fact, caption=caption, ms=ms)
def RC(title, items, caption, ms=7000): return dict(type="recap", title=title, items=items, caption=caption, ms=ms)
def DK(fact, caption, more=None, ms=5500):
    d = dict(type="did_you_know", fact=fact, caption=caption, ms=ms)
    if more: d["more"] = more
    return d

if __name__ == "__main__":
    if sys.argv[1] == "publish":
        publish()
    if sys.argv[1] == "show":
        for p in sys.argv[2:]:
            show(p)
