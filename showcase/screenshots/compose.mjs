// Wraps each raw capture in a CSS device frame + caption + wordmark -> out/play and out/appstore.
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.resolve(here, '../out');
// Brand: the store app is "PaperReels" (logo from app/assets/brand/).
const ICON = 'data:image/png;base64,' + fs.readFileSync(path.resolve(here, '../../app/assets/brand/icon-1024.png')).toString('base64');
// play: Google Play phone; appstore: 6.7"; appstore-6.9 / appstore-6.5: the sizes App Store Connect asks for.
const SIZES = { play: [1080, 1920], appstore: [1290, 2796], 'appstore-6.9': [1320, 2868], 'appstore-6.5': [1284, 2778] };

const CAPTIONS = [
  { name: 'feed',    caption: 'Research, as reels.',              hue: '#8B5CF6', hue2: '#2B1B6B' },
  { name: 'physics', caption: 'Real papers, from physics to AI.', hue: '#F43F5E', hue2: '#6B1B3A' },
  { name: 'compare', caption: 'Before and now, at a glance.',     hue: '#FFB020', hue2: '#6B4A0A' },
  { name: 'space',   caption: 'Science, from space to maths.',    hue: '#8B5CF6', hue2: '#2B1B6B' },
  { name: 'steps',   caption: 'Hot, trending, brand new.',        hue: '#4DA3FF', hue2: '#123A6B' },
  { name: 'voice',   caption: 'Listen with natural voice.',       hue: '#2EC4B6', hue2: '#0B4A44' },
  { name: 'saved',   caption: 'Save papers for later.',           hue: '#FF5C8A', hue2: '#6B1B3A' },
  { name: 'account', caption: 'Optional account. Picks for you.', hue: '#8B5CF6', hue2: '#2B1B6B' },
];

function html([W, H], c, imgUrl) {
  // Phone is 78% of the canvas width and bleeds off the bottom edge.
  const top = Math.round(H * 0.19), pw = Math.round(Math.min(W * 0.8, (H * 0.96 - top) / (844 / 390))), ph = Math.round(pw * (844 / 390)), r = Math.round(pw * 0.13), bezel = Math.round(pw * 0.028);
  const capSize = Math.round(W * 0.075), markSize = Math.round(W * 0.036);
  return `<!doctype html><meta charset="utf-8"><style>
  *{box-sizing:border-box;margin:0}
  body{width:${W}px;height:${H}px;overflow:hidden;font-family:'Inter','Helvetica Neue',Arial,sans-serif;color:#fff;position:relative;
    background:radial-gradient(120% 70% at 50% 100%,${c.hue}55 0%,transparent 60%),linear-gradient(180deg,#0B0B14 0%,${c.hue2} 140%)}
  .mark img{width:1.5em;height:1.5em;border-radius:22%;vertical-align:middle;margin-right:.6em}
  .mark{position:absolute;top:${Math.round(H*0.03)}px;left:0;right:0;text-align:center;font-weight:800;font-size:${markSize}px;letter-spacing:.14em;text-transform:uppercase;opacity:.85}
  .mark b{color:${c.hue}}
  .cap{position:absolute;top:${Math.round(H*0.08)}px;left:${Math.round(W*0.08)}px;right:${Math.round(W*0.08)}px;text-align:center;font-weight:800;font-size:${capSize}px;line-height:1.1;letter-spacing:-.02em;text-wrap:balance}
  .phone{position:absolute;left:${(W-pw)/2}px;top:${top}px;width:${pw}px;height:${ph}px;border-radius:${r}px;background:#101018;padding:${bezel}px;
    box-shadow:0 0 0 ${Math.round(bezel*0.18)}px #3a3a48,0 ${Math.round(H*0.03)}px ${Math.round(H*0.08)}px #000a,0 0 ${Math.round(H*0.12)}px ${c.hue}40}
  .screen{width:100%;height:100%;border-radius:${r-bezel}px;overflow:hidden;position:relative;background:#000}
  .screen img{width:100%;height:100%;display:block;object-fit:cover}
  .island{position:absolute;top:${Math.round(bezel*1.2)}px;left:50%;width:${Math.round(pw*0.26)}px;height:${Math.round(pw*0.075)}px;margin-left:-${Math.round(pw*0.13)}px;border-radius:99px;background:#000}
  </style>
  <div class="mark"><img src="${ICON}">Paper<b>Reels</b></div>
  <div class="cap">${c.caption}</div>
  <div class="phone"><div class="screen"><img src="${imgUrl}"></div></div>`;
}

const browser = await chromium.launch({ channel: 'chrome' });
for (const [store, size] of Object.entries(SIZES)) {
  fs.mkdirSync(path.join(OUT, store), { recursive: true });
  const page = await browser.newPage({ viewport: { width: size[0], height: size[1] }, deviceScaleFactor: 1 });
  for (const [i, c] of CAPTIONS.entries()) {
    const raw = path.join(here, 'raw', `${c.name}.png`);
    if (!fs.existsSync(raw)) { console.log('missing raw', c.name); continue; }
    const img = 'data:image/png;base64,' + fs.readFileSync(raw).toString('base64');
    await page.setContent(html(size, c, img), { waitUntil: 'load' });
    const file = path.join(OUT, store, `${String(i + 1).padStart(2, '0')}-${c.name}.png`);
    await page.screenshot({ path: file });
    // Both stores reject transparency: re-encode as 24-bit RGB (no alpha).
    execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', file, '-pix_fmt', 'rgb24', file + '.tmp.png']);
    fs.renameSync(file + '.tmp.png', file);
    console.log('wrote', path.relative(OUT, file));
  }
}
await browser.close();
