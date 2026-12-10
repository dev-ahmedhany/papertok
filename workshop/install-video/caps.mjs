// node caps.mjs → caps/<key>.png (transparent step overlays), caps/intro.png, caps/outro.png
import fs from 'node:fs'; import path from 'node:path';
const { chromium } = await import('/Users/ahmedhany/Projects/mehrab/mehrab-gdg-wt-workshop/node_modules/playwright-chromium/index.mjs');
const C = JSON.parse(fs.readFileSync('captions.json', 'utf8'));
fs.mkdirSync('caps', { recursive: true });
const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1920, height: 1080 } });
const base = 'file://' + path.resolve('caps.html');
for (const [key, c] of Object.entries(C)) {
  await p.goto(`${base}?kind=step&n=${c.n}&title=${encodeURIComponent(c.title)}&note=${encodeURIComponent(c.note)}`);
  await p.waitForTimeout(600);
  await p.screenshot({ path: `caps/${key}.png`, omitBackground: true });
}
for (const kind of ['intro', 'outro']) { await p.goto(`${base}?kind=${kind}`); await p.waitForTimeout(800); await p.screenshot({ path: `caps/${kind}.png` }); }
await b.close(); console.log('caps done');
