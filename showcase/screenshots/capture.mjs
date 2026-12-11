// Drives the real PaperReels web build at phone size, against the real API, and saves raw captures to raw/.
//   WEB_DIR=/tmp/paperreels-web API=https://paperreels.zadcode.com/v1 node capture.mjs [shotName ...]
// Each shot picks a real reel (by paper id) so the images show several topics, including non-CS science.
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { serveDir } from './lib/serve.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const WEB_DIR = process.env.WEB_DIR || '/tmp/paperreels-web';
const API = process.env.API || 'https://paperreels.zadcode.com/v1';
const RAW = path.join(here, 'raw');
fs.mkdirSync(RAW, { recursive: true });

export const VIEW = { width: 390, height: 844 };
// CSS-pixel positions of the fixed controls in the 390x844 layout.
const UI = { hot: [131, 26], trending: [200, 26], new: [271, 26], account: [318, 28], saved: [358, 28],
  voice: [316, 133], heart: [258, 808], save: [305, 808], chipSecurity: [177, 70], chipScience: [360, 70] };

// Shots. `id` = a real paper (null = first reel of the feed), `scene` = scene type to stop on,
// `wait` = ms after arriving so the animation has finished, `then` = extra UI steps before the capture.
export const SHOTS = [
  { name: 'feed',    feed: 'hot',      id: '2612.13385', scene: 'hook',    wait: 200 },
  { name: 'physics', feed: 'hot',      id: '2612.13694', scene: 'stat',    wait: 2600 },
  { name: 'compare', feed: 'hot',      id: '2612.10550', scene: 'compare', wait: 2400 },
  { name: 'space',   feed: 'new',      id: '2612.15473', scene: 'point',   wait: 2200 },
  { name: 'steps',   feed: 'trending', id: '2612.13801', scene: 'steps',   wait: 3600 },
  { name: 'voice',   feed: 'hot',      id: '2612.13552', scene: 'point',   wait: 1800, then: async (p) => { await tap(p, UI.voice); await p.waitForTimeout(700); } },
  // Saving works signed out (kept on the device): save three reels by swiping, then open the Saved screen.
  { name: 'saved',   feed: 'hot',      id: '2612.13694', scene: 'hook',    wait: 200, then: async (p) => {
      for (let i = 0; i < 5; i++) { await tap(p, UI.save); await p.mouse.move(195, 400); await p.mouse.wheel(0, 900); await p.waitForTimeout(1300); }
      await tap(p, UI.saved); await p.waitForTimeout(1200); } },
  { name: 'account', feed: 'hot',      id: '2612.12474', scene: 'point',   wait: 1500, then: async (p) => { await tap(p, UI.account); await p.waitForTimeout(1200); } },
];

const tap = async (page, [x, y]) => { await page.mouse.click(x, y); await page.waitForTimeout(450); };
export const nextScene = (page) => tap(page, [VIEW.width * 0.85, VIEW.height * 0.5]);

async function reelById(id) {
  const r = await fetch(`${API}/reel/${id}`);
  if (!r.ok) throw new Error(`reel ${id}: HTTP ${r.status}`);
  return r.json();
}

// Put the wanted reel first in whatever feed the app asks for (real data, just reordered).
async function pinReel(context, reel) {
  await context.route(/\/v1\/feed\//, async (route) => {
    const res = await route.fetch();
    const body = await res.json();
    body.items = [reel, ...body.items.filter((r) => r.paper_id !== reel.paper_id)];
    route.fulfill({ response: res, json: body });
  });
}

export async function openApp(browser, url, reel, feed) {
  const context = await browser.newContext({ viewport: VIEW, deviceScaleFactor: 3, isMobile: true, hasTouch: false });
  if (reel) await pinReel(context, reel);
  const page = await context.newPage();
  await page.goto(url, { waitUntil: 'load' });
  await page.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 60000 });
  await page.waitForTimeout(1800);
  if (feed && feed !== 'hot') { await tap(page, UI[feed]); await page.waitForTimeout(1500); }
  return { context, page };
}

async function main() {
  const only = process.argv.slice(2);
  const { server, url } = await serveDir(WEB_DIR);
  const browser = await chromium.launch({ channel: 'chrome' });
  for (const shot of SHOTS.filter((s) => !only.length || only.includes(s.name))) {
    const reel = shot.id ? await reelById(shot.id) : null;
    const { context, page } = await openApp(browser, url, reel, shot.feed);
    const types = reel ? reel.scenes.map((s) => s.type) : [];
    const idx = Math.max(0, types.indexOf(shot.scene));
    for (let i = 0; i < idx; i++) await nextScene(page);
    await page.waitForTimeout(shot.wait);
    if (shot.then) await shot.then(page);
    await page.screenshot({ path: path.join(RAW, `${shot.name}.png`) });
    console.log('captured', shot.name, reel ? `${reel.paper_id} ${reel.category} scene#${idx}` : '');
    await context.close();
  }
  await browser.close();
  server.close();
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
