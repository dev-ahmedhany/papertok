#!/usr/bin/env python3
"""Bundle the scene catalog for the app's /gallery screen.

Reads catalog/scenes/<family>.json and catalog/samples/<type>[.max].json and writes
app/assets/catalog/gallery.json. Run it after any catalog change (the app only reads the copy).
"""
import json, pathlib

root = pathlib.Path(__file__).resolve().parent.parent
families = []
for fam_file in sorted((root / "catalog/scenes").glob("*.json"), key=lambda p: (p.stem != "core", p.stem)):  # core first
    fam = json.loads(fam_file.read_text())
    scenes = []
    for s in fam["scenes"]:
        samples = {}
        for variant, name in (("sample", f"{s['type']}.json"), ("max", f"{s['type']}.max.json")):
            p = root / "catalog/samples" / name
            if p.exists():
                samples[variant] = json.loads(p.read_text())
        if "sample" not in samples:
            print(f"warning: no sample for {s['type']}")
            continue
        scenes.append({k: s.get(k) for k in ("type", "level", "summary", "fallback", "disabled")} | {"samples": samples})
    families.append({"family": fam["family"], "scenes": scenes})
# core first, the rest alphabetical
families.sort(key=lambda f: (f["family"] != "core", f["family"]))
out = root / "app/assets/catalog/gallery.json"
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text(json.dumps({"families": families}, ensure_ascii=False, indent=1) + "\n")
print(f"wrote {out.relative_to(root)}: {sum(len(f['scenes']) for f in families)} scenes in {len(families)} families")
