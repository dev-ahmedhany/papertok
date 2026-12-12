#!/usr/bin/env python3
"""Fact-check every live reel against its abstract (checker packets, safe patching, log).

  python tool/factcheck.py share  AGENT           ids in this agent's share (int(sha1(id),16) % 6 == AGENT-1)
  python tool/factcheck.py pack   OUT.json ID...  packets {id,title,abstract,reel} for checker subagents
  python tool/factcheck.py prompt                 the prompt to give each checker subagent
  python tool/factcheck.py apply  AGENT FINDINGS.json   patch reels, validate, back up, log
  python tool/factcheck.py log    AGENT ID STATUS [N]   log a line by hand (e.g. "ok 0")
  python tool/factcheck.py todo   AGENT           ids of the share with no log line yet
  python tool/factcheck.py status                 how many ids are logged, by status
  python tool/factcheck.py changed                logged ids whose reel file changed since they were logged (re-check them)

Patching is by CONTENT, never by index: a finding names the exact old text; the reel is read fresh from disk, the
string is looked up in every scene field (also inside lists and objects), and it must be found exactly once.
If another agent has rewritten the reel meanwhile the old text is gone and the finding is skipped as "stale".
Data folder: $REELS_DATA or ~/papertok/backend/data.   Logs: ~/coord/wave8/factcheck/<agent>.log
"""
import hashlib, json, os, shutil, sqlite3, sys

DATA = os.environ.get("REELS_DATA") or os.path.expanduser("~/papertok/backend/data")
REELS = os.path.join(DATA, "reels")
BACKUP = os.path.join(DATA, "reels-factcheck-backup")
LOGS = os.path.expanduser("~/coord/wave8/factcheck")
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

PROMPT = """You are an independent fact-checker for short "reels" (research-paper summaries shown to real people).
READ-ONLY: edit no file. Read PACKET_FILE (a list of {id,title,abstract,reel}). For EACH entry compare every scene
of the reel with its abstract. Check:
1. every number, percentage, count, name, date and unit in the reel (also in quiz options, sliders, dialogue,
   captions, chart values and labels) appears in the abstract with the same value and unit;
2. qualifiers are kept: "up to", "about", "on average", "in this study", "may", "only on X"; nothing invented or
   overclaimed (causes, "first", "proves", "all", "fixed", a direction or a group the abstract does not state);
3. no clinical or treatment advice; preprints (arXiv ids, medrxiv-... ids) say "Preprint" somewhere visible; sample
   size and limits are stated when the abstract gives them; quiz and true/false answers are correct;
4. the text reads as natural English (no broken sentence, no repeated caption, no truncation);
5. no scene feels empty (blank field, one-item list, a chart that says nothing).
The abstract may be cut off; a claim you cannot verify from the visible text is type "unverified" (report it).
Be strict, but ignore harmless paraphrase. Output ONLY a JSON object:
{"findings":[{"id":..., "type":"invented_number|overclaim|advice|readability|empty|unverified|wrong_answer",
  "old":"the EXACT current text of ONE string field, copied character for character",
  "new":"the corrected text for that same field (keep the field's length limits; empty string = cannot fix, needs a rewrite)",
  "why":"what the abstract says"}], "ok":[ids with no finding]}
Every id must appear in findings or in ok. One finding per string field."""


def share_of(i): return int(hashlib.sha1(i.encode()).hexdigest(), 16) % 6 + 1
def all_ids(): return sorted(f[:-5] for f in os.listdir(REELS) if f.endswith(".json"))
def log_path(a): return os.path.join(LOGS, f"agent{a}.log")


def logged(a=None):
    out = {}
    for f in sorted(os.listdir(LOGS)) if os.path.isdir(LOGS) else []:
        if f.endswith(".log") and (a is None or f == f"agent{a}.log"):
            for ln in open(os.path.join(LOGS, f)):
                p = ln.split()
                if len(p) >= 2: out[p[0]] = p[1]
    return out


def reel_sha(i):
    try: return hashlib.sha1(open(os.path.join(REELS, i + ".json"), "rb").read()).hexdigest()[:10]
    except OSError: return "-"


def log(a, i, status, n=0):
    """Line format: id status findings sha(reel file as it is NOW). `changed` finds reels edited after their check."""
    os.makedirs(LOGS, exist_ok=True)
    with open(log_path(a), "a") as f: f.write(f"{i} {status} {n} {reel_sha(i)}\n")


def abstract(i):
    db = sqlite3.connect(os.path.join(DATA, "papertok.db"))
    r = db.execute("select title, abstract from papers where id=?", (i,)).fetchone()
    return r or ("", "")


def find_strings(node, path=()):
    """Yield (path, string) for every string value in a scene (dicts and lists, any depth)."""
    if isinstance(node, str): yield path, node
    elif isinstance(node, dict):
        for k, v in node.items(): yield from find_strings(v, path + (k,))
    elif isinstance(node, list):
        for n, v in enumerate(node): yield from find_strings(v, path + (n,))


def set_path(node, path, value):
    for p in path[:-1]: node = node[p]
    node[path[-1]] = value


def apply_findings(agent, findings, quiet=False):
    from backend.reels.validate import validate_reel
    by_id = {}
    for f in findings: by_id.setdefault(f["id"], []).append(f)
    res = {"fixed": 0, "stale": [], "invalid": [], "skipped": []}
    for i, fs in by_id.items():
        path = os.path.join(REELS, i + ".json")
        reel = json.load(open(path))                                   # always fresh
        orig = json.dumps(reel, ensure_ascii=False)
        title, ab = abstract(i)
        done = 0
        for f in fs:
            if not f.get("new") or f["new"] == f["old"]: res["skipped"].append((i, f["old"][:40])); continue
            hits = [(si, p) for si, s in enumerate(reel["scenes"]) for p, t in find_strings(s) if t == f["old"]]
            if len(hits) != 1:
                res["stale"].append((i, f["old"][:40], len(hits))); continue
            si, p = hits[0]
            set_path(reel["scenes"][si], p, f["new"]); done += 1
        if not done: log(agent, i, "stale" if any(s[0] == i for s in res["stale"]) else "ok", 0); continue
        err = validate_reel(reel, ab)
        if err:
            res["invalid"].append((i, err[:3])); log(agent, i, "invalid", len(fs)); continue
        os.makedirs(BACKUP, exist_ok=True)
        b = os.path.join(BACKUP, i + ".json")
        if not os.path.exists(b): open(b, "w").write(orig)
        open(path + ".tmp", "w").write(json.dumps(reel, ensure_ascii=False, indent=1)); os.replace(path + ".tmp", path)
        log(agent, i, "fixed", done); res["fixed"] += done
    return res


if __name__ == "__main__":
    a = sys.argv[1:]
    if not a: print(__doc__); sys.exit(1)
    if a[0] == "share": print("\n".join(i for i in all_ids() if share_of(i) == int(a[1])))
    elif a[0] == "todo":
        done = logged(); print("\n".join(i for i in all_ids() if share_of(i) == int(a[1]) and i not in done))
    elif a[0] == "pack":
        out = []
        for i in a[2:]:
            t, ab = abstract(i); out.append({"id": i, "title": t, "abstract": ab, "reel": json.load(open(os.path.join(REELS, i + ".json")))})
        json.dump(out, open(a[1], "w"), ensure_ascii=False, indent=1); print(len(out), "packets ->", a[1])
    elif a[0] == "prompt": print(PROMPT)
    elif a[0] == "apply":
        d = json.load(open(a[2])); r = apply_findings(int(a[1]), d["findings"] if isinstance(d, dict) else d)
        for i in json.load(open(a[2])).get("ok", []) if isinstance(d, dict) else []:
            if i not in logged(): log(int(a[1]), i, "ok", 0)
        print(json.dumps(r, ensure_ascii=False, indent=1))
    elif a[0] == "log": log(int(a[1]), a[2], a[3], int(a[4]) if len(a) > 4 else 0)
    elif a[0] == "changed":
        last = {}
        for f in sorted(os.listdir(LOGS)) if os.path.isdir(LOGS) else []:
            if f.endswith(".log"):
                for ln in open(os.path.join(LOGS, f)):
                    p = ln.split()
                    if len(p) >= 4: last[p[0]] = p[3]
        print("\n".join(i for i, h in last.items() if h != reel_sha(i)))
    elif a[0] == "status":
        from collections import Counter
        l = logged(); ids = all_ids()
        print(len(ids), "reels;", len([i for i in ids if i in l]), "logged;", dict(Counter(l.values())))
    else: print(__doc__)
