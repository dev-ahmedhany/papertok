import json, os, sqlite3, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
import factcheck as fc


def setup(tmp_path, monkeypatch, reel):
    d = tmp_path / "data"; (d / "reels").mkdir(parents=True)
    db = sqlite3.connect(d / "papertok.db"); db.execute("create table papers(id,title,abstract)")
    db.execute("insert into papers values('2612.00001','T','A tool cut costs by up to 12% in tests.')"); db.commit()
    json.dump(reel, open(d / "reels" / "2612.00001.json", "w"))
    monkeypatch.setattr(fc, "DATA", str(d)); monkeypatch.setattr(fc, "REELS", str(d / "reels"))
    monkeypatch.setattr(fc, "BACKUP", str(d / "bk")); monkeypatch.setattr(fc, "LOGS", str(tmp_path / "logs"))
    return d


REEL = {"scenes": [{"type": "hook", "text": "Costs fall 12%.", "ms": 3500}, {"type": "why", "text": "Some text.", "ms": 4000}]}


def test_share_is_a_partition():
    ids = [f"2612.{n:05d}" for n in range(300)]
    assert sorted(i for a in range(1, 7) for i in ids if fc.share_of(i) == a) == ids


def test_patch_by_content_not_index(tmp_path, monkeypatch, mocker=None):
    d = setup(tmp_path, monkeypatch, REEL)
    monkeypatch.setattr("backend.reels.validate.validate_reel", lambda r, ab: [], raising=False)
    # another agent inserts a scene before ours: an index-based patch would hit the wrong scene
    r = json.load(open(d / "reels" / "2612.00001.json")); r["scenes"].insert(0, {"type": "point", "text": "New", "ms": 4000})
    json.dump(r, open(d / "reels" / "2612.00001.json", "w"))
    res = fc.apply_findings(1, [{"id": "2612.00001", "old": "Costs fall 12%.", "new": "Costs fall by up to 12%."}])
    out = json.load(open(d / "reels" / "2612.00001.json"))
    assert res["fixed"] == 1 and out["scenes"][1]["text"] == "Costs fall by up to 12%." and out["scenes"][0]["text"] == "New"
    assert os.path.exists(d / "bk" / "2612.00001.json")


def test_rewritten_reel_is_stale_not_patched(tmp_path, monkeypatch):
    d = setup(tmp_path, monkeypatch, REEL)
    res = fc.apply_findings(1, [{"id": "2612.00001", "old": "Text that is gone.", "new": "x"}])
    assert res["fixed"] == 0 and res["stale"] and json.load(open(d / "reels" / "2612.00001.json")) == REEL
