// Wave 8 store screenshots: real web build (live site, read-only) at each store size, six shots, captions band.
//   node store-wave8.mjs            captures raw/ and composes ../out/<folder>/NN-name.png + feature graphic
// Controls use the 440-px-wide layout (CSS px); other widths scale x by width/440.
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const OUT = process.env.OUT_DIR ? path.resolve(process.env.OUT_DIR) : path.resolve(here, '../out');
const RAW = path.join(here, 'raw');
const API = 'https://paperreels.zadcode.com/v1';
// SITE_URL can point at a local build of the same commit (the live site may not have it yet).
const SITE = process.env.SITE_URL || 'https://paperreels.zadcode.com/';
fs.mkdirSync(RAW, { recursive: true });
const ICON = 'data:image/png;base64,' + fs.readFileSync(path.resolve(here, '../../app/assets/brand/icon-1024.png')).toString('base64');

// folder: where tool/store_metadata.py looks; canvas = exact store size; vw/vh = CSS viewport at dpr.
const DEVICES = [
  { key: '69', folder: 'appstore-6.9', canvas: [1320, 2868], vw: 440, vh: 956, dpr: 3 },
  { key: '65', folder: 'appstore-6.5', canvas: [1284, 2778], vw: 428, vh: 926, dpr: 3 },
  // Play: 2:1 is the longest side Play accepts, so 1080x2160 (not 1080x2400).
  { key: 'play', folder: 'play', canvas: [1080, 2160], vw: 360, vh: 720, dpr: 3 },
  { key: 'ipad', folder: 'appstore-ipad-13', canvas: [2064, 2752], vw: 1032, vh: 1376, dpr: 2 },
];

// CSS positions in the 440-wide layout (from the live app).
const UI = { hot: [129, 25], trending: [191, 25], new: [254, 25], forYou: [313, 25], account: [368, 25],
  saved: [407, 28], voice: [300, 133], save: [355, 'bottom'] };

const SHOTS = [
  { name: 'chart', caption: 'Numbers from the paper, charted.', feed: 'hot', id: '2612.13385', scene: 'bar', wait: 1800 },
  { name: 'story', caption: 'Takeaways, quizzes and surprises.', feed: 'hot', id: '2612.16829', scene: 'hot_take', wait: 2400 },
  { name: 'dentistry', caption: 'Dental research in 30-second reels.', dentistry: true, wait: 2500 },
  // Shows the real "All topics" archive picker (chip row under the track chips), not a plain Hot feed.
  { name: 'all-topics', caption: 'Every topic, one feed.', feed: 'hot', id: '2612.13385', picker: /^All topics/, wait: 2400 },
  { name: 'for-you', caption: 'For you, from what you like.', feed: 'forYou', id: '2612.13385', scene: 'bar', wait: 1800 },
  { name: 'saved', caption: 'Save papers for later.', feed: 'hot', id: '2612.13694', wait: 300, then: 'saved' },
];
const COLOURS = { chart: ['#FFB020', '#6B4A0A'], story: ['#8B5CF6', '#2B1B6B'], dentistry: ['#2EC4B6', '#0B4A44'],
  'all-topics': ['#4DA3FF', '#123A6B'], 'for-you': ['#FF5C8A', '#6B1B3A'], saved: ['#8B5CF6', '#2B1B6B'] };

async function reelById(id) {
  const r = await fetch(`${API}/reel/${id}?sv=2`, { headers: { 'User-Agent': 'PaperTok/0.1 (workshop demo)' } });
  if (!r.ok) throw new Error(`reel ${id}: HTTP ${r.status}`);
  return r.json();
}

async function pinReel(context, reel) {
  // Hot/Trending/New use /v1/feed/...; the signed-out For you feed POSTs /v1/recommend.
  await context.route(/\/v1\/(feed\/|recommend)/, async (route) => {
    const res = await route.fetch();
    const body = await res.json();
    body.items = [reel, ...body.items.filter((r) => r.paper_id !== reel.paper_id)];
    route.fulfill({ response: res, json: body });
  });
}

// The app column is at most 440 CSS px and centred; y='bottom' means the bottom action row.
const scale = (dev, [x, y]) => {
  const L = Math.min(dev.vw, 440), off = (dev.vw - L) / 2;
  return [off + x * L / 440, y === 'bottom' ? dev.vh - 36 : y];
};
async function tap(page, dev, pos) { const [x, y] = scale(dev, pos); await page.mouse.click(x, y); await page.waitForTimeout(450); }

// Tap a control by its semantics label (works at any width). Returns false if there is no such node.
// Names are matched EXACTLY: a substring match made "Save" hit "Saved reels" (opened the empty list).
async function semTap(page, name) {
  const b = page.getByRole('button', { name, exact: typeof name === 'string' }).first();
  if (!(await b.count())) return false;
  await b.click({ force: true });
  await page.waitForTimeout(450);
  return true;
}

async function captureOne(browser, dev, shot) {
  const context = await browser.newContext({ viewport: { width: dev.vw, height: dev.vh }, deviceScaleFactor: dev.dpr, isMobile: dev.vw < 700, hasTouch: false });
  // Normal motion on purpose: reduced motion makes the player finish every scene at once (it opens on the end card).
  // Scene shots are taken ~2.5 s into the target scene, when its entrance animation has settled.
  const reel = shot.id ? await reelById(shot.id) : null;
  if (reel) await pinReel(context, reel);
  const page = await context.newPage();
  await page.goto(shot.dentistry ? SITE + 'dentistry' : SITE, { waitUntil: 'load' });
  await page.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 60000 });
  await page.waitForTimeout(1800);
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await page.waitForTimeout(1500);
  if (shot.feed && shot.feed !== 'hot') {
    const label = { forYou: /^For you/ }[shot.feed];
    if (!label || !(await semTap(page, label))) await tap(page, dev, UI[shot.feed]);
    await page.waitForTimeout(1500);
  }
  if (shot.picker) {
    if (!(await semTap(page, shot.picker))) throw new Error(`no "${shot.picker}" control`);
    await page.mouse.move(dev.vw / 2, dev.vh * 0.7); // move the pointer off the chip so its tooltip stays out of the frame
    await page.waitForTimeout(600);
  }
  if (reel && shot.scene) {
    // The reel auto-advances while the page loads, so step by the on-screen counter ("Scene N of M"), not by a fixed count.
    const want = Math.max(0, reel.scenes.map((s) => s.type).indexOf(shot.scene)) + 1;
    for (let i = 0; i < 12; i++) {
      const m = (await page.locator('body').ariaSnapshot()).match(/Scene (\d+) of/);
      const now = m ? Number(m[1]) : 0;
      if (now === want) break; // shot.wait is short enough to land inside this 5 s scene (pausing shows a "Paused" pill)
      if (now > want) break; // the reel moved on while the page loaded; take the shot where it is
      await page.mouse.click(dev.vw * 0.85, dev.vh * 0.5); await page.waitForTimeout(350);
    }
  }
  await page.waitForTimeout(shot.wait);
  if (shot.then === 'saved') {
    for (let i = 0; i < 4; i++) {
      if (!(await semTap(page, 'Save'))) await tap(page, dev, UI.save);
      await page.mouse.move(dev.vw / 2, dev.vh / 2); await page.mouse.wheel(0, 900); await page.waitForTimeout(1200);
    }
    if (!(await semTap(page, 'Saved reels'))) await tap(page, dev, UI.saved);
    await page.waitForTimeout(1200);
  }
  const file = path.join(RAW, `store-${dev.key}-${shot.name}.png`);
  // (shot.wait runs after the pause, so the Paused pill has faded by the capture)
  await page.screenshot({ path: file });
  await context.close();
  return file;
}

function html([W, H], shot, imgUrl, rawAspect) {
  const [hue, hue2] = COLOURS[shot.name];
  const capSize0 = Math.round(W * 0.075), top = Math.round(Math.max(H * 0.19, H * 0.08 + capSize0 * 2.7)), pw = Math.round(Math.min(W * 0.8, (H * 0.96 - top) / rawAspect)), ph = Math.round(pw * rawAspect);
  const r = Math.round(pw * 0.13), bezel = Math.round(pw * 0.028), capSize = Math.round(W * 0.075), markSize = Math.round(W * 0.036);
  return `<!doctype html><meta charset="utf-8"><style>*{box-sizing:border-box;margin:0}
  body{width:${W}px;height:${H}px;overflow:hidden;font-family:'Inter','Helvetica Neue',Arial,sans-serif;color:#fff;position:relative;
    background:radial-gradient(120% 70% at 50% 100%,${hue}55 0%,transparent 60%),linear-gradient(180deg,#0B0B14 0%,${hue2} 140%)}
  .mark img{width:1.5em;height:1.5em;border-radius:22%;vertical-align:middle;margin-right:.6em}
  .mark{position:absolute;top:${Math.round(H*0.03)}px;left:0;right:0;text-align:center;font-weight:800;font-size:${markSize}px;letter-spacing:.14em;text-transform:uppercase;opacity:.85}
  .mark b{color:${hue}}
  .cap{position:absolute;top:${Math.round(H*0.08)}px;left:${Math.round(W*0.08)}px;right:${Math.round(W*0.08)}px;text-align:center;font-weight:800;font-size:${capSize}px;line-height:1.1;letter-spacing:-.02em;text-wrap:balance}
  .phone{position:absolute;left:${(W-pw)/2}px;top:${top}px;width:${pw}px;height:${ph}px;border-radius:${r}px;background:#101018;padding:${bezel}px;
    box-shadow:0 0 0 ${Math.round(bezel*0.18)}px #3a3a48,0 ${Math.round(H*0.03)}px ${Math.round(H*0.08)}px #000a,0 0 ${Math.round(H*0.12)}px ${hue}40}
  .screen{width:100%;height:100%;border-radius:${r-bezel}px;overflow:hidden;position:relative;background:#000}
  .screen img{width:100%;height:100%;display:block;object-fit:cover}</style>
  <div class="mark"><img src="${ICON}">Paper<b>Reels</b></div>
  <div class="cap">${shot.caption}</div>
  <div class="phone"><div class="screen"><img src="${imgUrl}"></div></div>`;
}

async function feature(browser) {
  const page = await browser.newPage({ viewport: { width: 1024, height: 500 }, deviceScaleFactor: 1 });
  await page.setContent(`<!doctype html><meta charset="utf-8"><style>*{margin:0;box-sizing:border-box}
    body{width:1024px;height:500px;overflow:hidden;font-family:'Inter','Helvetica Neue',Arial,sans-serif;color:#fff;
    background:radial-gradient(90% 120% at 85% 20%,#8B5CF6aa 0%,transparent 60%),linear-gradient(120deg,#0B0B14 0%,#2B1B6B 100%);
    display:flex;align-items:center;gap:48px;padding:0 80px}
    img{width:200px;height:200px;border-radius:44px}
    h1{font-size:96px;font-weight:800;letter-spacing:-.03em}h1 b{color:#8B5CF6}
    p{font-size:34px;margin-top:18px;opacity:.9;font-weight:600}</style>
    <img src="${ICON}"><div><h1>Paper<b>Reels</b></h1><p>Research papers as 30-second reels</p></div>`, { waitUntil: 'load' });
  const file = path.join(OUT, 'store', 'feature-graphic-1024x500.png');
  fs.mkdirSync(path.dirname(file), { recursive: true });
  await page.screenshot({ path: file });
  await page.close();
  console.log('wrote', path.relative(OUT, file));
}

async function main() {
  const only = process.argv.slice(2);
  const browser = await chromium.launch({ channel: 'chrome' });
  if (process.env.FEATURE_ONLY) { await feature(browser); await browser.close(); return; } // re-render just the feature graphic
  const pageC = await browser.newPage({ viewport: { width: 1024, height: 500 } });
  for (const dev of DEVICES) {
    const folder = path.join(OUT, dev.folder);
    fs.mkdirSync(folder, { recursive: true });
    const composer = await browser.newPage({ viewport: { width: dev.canvas[0], height: dev.canvas[1] }, deviceScaleFactor: 1 });
    for (const [i, shot] of SHOTS.entries()) {
      if (only.length && !only.includes(shot.name)) continue;
      const raw = await captureOne(browser, dev, shot);
      const { width, height } = await composer.evaluate(async (src) => new Promise((res) => {
        const im = new Image(); im.onload = () => res({ width: im.naturalWidth, height: im.naturalHeight }); im.src = src;
      }), 'data:image/png;base64,' + fs.readFileSync(raw).toString('base64'));
      const img = 'data:image/png;base64,' + fs.readFileSync(raw).toString('base64');
      await composer.setContent(html(dev.canvas, shot, img, height / width), { waitUntil: 'load' });
      const file = path.join(folder, `${String(i + 1).padStart(2, '0')}-${shot.name}.png`);
      await composer.screenshot({ path: file });
      execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', file, '-pix_fmt', 'rgb24', file + '.tmp.png']);
      fs.renameSync(file + '.tmp.png', file);
      console.log('wrote', path.relative(OUT, file));
    }
    await composer.close();
  }
  if (!only.length) await feature(browser);
  await pageC.close();
  await browser.close();
}

main().catch((e) => { console.error(e); process.exit(1); });
