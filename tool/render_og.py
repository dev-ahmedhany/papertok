#!/usr/bin/env python3
"""Render the link-preview images (Open Graph, 1200x630) for the interest links.

  python3 tool/render_og.py            # every catalog/interests/*.json  ->  app/web/og/<slug>.png + default.png
  python3 tool/render_og.py dentistry   # only some slugs (default.png is always refreshed)

One HTML template, rendered with headless Chrome (no extra Python packages). Text is big on purpose:
WhatsApp shows the image as a small thumbnail. Set CHROME=/path/to/chrome to override the browser.
"""
import html, json, os, pathlib, shutil, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "app/web/og"
ICON = ROOT / "app/assets/brand/icon-1024.png"

TEMPLATE = """<!doctype html><html><head><meta charset="utf-8"><style>
  * { box-sizing: border-box; margin: 0; }
  body { width: 1200px; height: 630px; overflow: hidden; background: #0A0A0F; color: #fff;
         font-family: "Space Grotesk", "Inter", "DejaVu Sans", system-ui, sans-serif; position: relative; }
  .glow { position: absolute; right: -120px; top: -100px; width: 820px; height: 820px; border-radius: 50%;
          background: radial-gradient(circle, rgba(139,92,246,.55), rgba(139,92,246,0) 65%); }
  .glow2 { position: absolute; left: -200px; bottom: -300px; width: 700px; height: 700px; border-radius: 50%;
           background: radial-gradient(circle, rgba(244,63,94,.25), rgba(244,63,94,0) 65%); }
  .left { position: absolute; left: 70px; top: 60px; width: 700px; }
  .brand { display: flex; align-items: center; gap: 18px; font-size: 40px; font-weight: 700; }
  .brand img { width: 64px; height: 64px; border-radius: 15px; }
  .brand b { color: #F43F5E; }
  h1 { font-size: 92px; line-height: 1.02; margin-top: 70px; letter-spacing: -2px; }
  h1 span { color: #A78BFA; }
  p { font-size: 40px; line-height: 1.25; margin-top: 34px; color: #D8D8E6; }
  .card { position: absolute; right: 90px; top: 70px; width: 310px; height: 490px; border-radius: 34px;
          background: linear-gradient(160deg, #1d1633, #0e0e16); border: 3px solid rgba(255,255,255,.22);
          transform: rotate(4deg); padding: 34px 28px; box-shadow: 0 30px 80px rgba(0,0,0,.6); }
  .tag { display: inline-block; background: rgba(139,92,246,.28); color: #C4B5FD; font-size: 26px; font-weight: 700;
         padding: 6px 18px; border-radius: 20px; }
  .bar { display: flex; gap: 8px; margin-bottom: 26px; }
  .bar i { flex: 1; height: 6px; border-radius: 3px; background: rgba(255,255,255,.25); }
  .bar i:first-child { background: #8B5CF6; }
  .q { font-size: 40px; line-height: 1.15; font-weight: 700; margin-top: 110px; }
  .q span { color: #A78BFA; }
</style></head><body>
<div class="glow"></div><div class="glow2"></div>
<div class="left">
  <div class="brand"><img src="__ICON__" alt=""><span>Paper<b>Reels</b></span></div>
  <h1>__TITLE__</h1>
  <p>__HEADLINE__</p>
</div>
<div class="card">
  <div class="bar"><i></i><i></i><i></i><i></i></div>
  <span class="tag">__TAG__</span>
  <div class="q">__CARD__</div>
</div>
</body></html>"""


def chrome():
    for c in (os.environ.get("CHROME"), "google-chrome", "chromium", "chromium-browser", "chrome"):
        if c and shutil.which(c):
            return shutil.which(c)
    sys.exit("no Chrome found: install google-chrome or set CHROME=/path/to/chrome")


def page(title_html, headline, tag, card_html):
    return (TEMPLATE.replace("__ICON__", ICON.as_uri()).replace("__TITLE__", title_html)
            .replace("__HEADLINE__", html.escape(headline)).replace("__TAG__", html.escape(tag))
            .replace("__CARD__", card_html))


def shoot(doc, out):
    with tempfile.TemporaryDirectory() as tmp:
        f = pathlib.Path(tmp, "og.html")
        f.write_text(doc)
        subprocess.run([chrome(), "--headless=new", "--disable-gpu", "--hide-scrollbars", "--no-sandbox",
                        "--window-size=1200,630", "--force-device-scale-factor=1", "--virtual-time-budget=3000",
                        f"--screenshot={out}", f.as_uri()], check=True, capture_output=True)
    print("wrote", out.relative_to(ROOT))


def main():
    only = set(sys.argv[1:])
    OUT.mkdir(parents=True, exist_ok=True)
    shoot(page("Research papers, as reels.", "Free. New science in 30-second reels.", "Hot on alphaXiv",
               "What if one AI could <span>rebuild</span> and invent 3D worlds?"), OUT / "default.png")
    for f in sorted((ROOT / "catalog/interests").glob("*.json")):
        it = json.loads(f.read_text())
        if it.get("disabled") or (only and it["slug"] not in only):
            continue
        audience = html.escape(it.get("audience", it["title"]))
        doc = page(f"PaperReels for <span>{audience}</span>", it["headline"], it["title"],
                   f"What do new <span>{html.escape(it['title'].lower())}</span> studies say?")
        shoot(doc, OUT / f"{it['slug']}.png")


if __name__ == "__main__":
    main()
