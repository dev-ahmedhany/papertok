// Drives the real Flutter web build at phone size and saves raw captures to raw/.
//   WEB_DIR=/tmp/papertok-web API_MODE=real|fixture node capture.mjs
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { serveDir } from './lib/serve.mjs';
import { installApi, FIXTURE } from './lib/api.mjs';

const here = path.dirname(fileURLToPath(import.meta.url));
const WEB_DIR = process.env.WEB_DIR || '/tmp/papertok-web';
const MODE = process.env.API_MODE || 'fixture';
const RAW = path.join(here, 'raw');
fs.mkdirSync(RAW, { recursive: true });

export const VIEW = { width: 390, height: 844 };

// Which scene to capture for each store image, and how long to wait after arriving
// on it so the animation has finished (see SPEC §6 for the animations).
export const SHOTS = [
  { name: 'feed',    scene: 'point',   wait: 1800 },
  { name: 'hook',    scene: 'hook',    wait: 1000 },
  { name: 'stat',    scene: 'stat',    wait: 2600 },
  { name: 'compare', scene: 'compare', wait: 2400 },
  { name: 'badge',   scene: 'steps',   wait: 3600 },
];

async function pickScenes() {
  if (MODE !== 'real') return JSON.parse(fs.readFileSync(FIXTURE, 'utf8')).items[0].scenes.map((s) => s.type);
  const items = (await (await fetch('http://127.0.0.1:8787/v1/feed/hot?limit=20')).json()).items;
  const need = ['hook', 'point', 'stat', 'compare', 'steps'];
  const r = items.find((x) => need.every((t) => x.scenes.some((s) => s.type === t))) || items[0];
  console.log('using reel', r.paper_id, r.title);
  return r.scenes.map((s) => s.type);
}

export async function openApp(browser, url, extra = {}) {
  const context = await browser.newContext({
    viewport: VIEW, deviceScaleFactor: 3, isMobile: true, hasTouch: false, ...extra,
  });
  await installApi(context, MODE);
  const page = await context.newPage();
  await page.goto(url, { waitUntil: 'load' });
  await page.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 60000 });
  await page.waitForTimeout(1500);
  return { context, page };
}

// Tap the right edge: next scene (SPEC §6).
export async function nextScene(page) {
  await page.mouse.click(VIEW.width * 0.85, VIEW.height * 0.5);
  await page.waitForTimeout(450);
}

async function main() {
  const sceneOrder = await pickScenes();
  const { server, url } = await serveDir(WEB_DIR);
  const browser = await chromium.launch({ channel: 'chrome', args: ['--enable-unsafe-swiftshader', '--use-gl=angle'] });
  for (const shot of SHOTS) {
    const { context, page } = await openApp(browser, url);
    const idx = sceneOrder.indexOf(shot.scene);
    for (let i = 0; i < idx; i++) await nextScene(page);
    await page.waitForTimeout(shot.wait);
    await page.screenshot({ path: path.join(RAW, `${shot.name}.png`) });
    console.log('captured', shot.name);
    await context.close();
  }
  await browser.close();
  server.close();
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
