// Records ~35 s of the real web build with Playwright recordVideo -> public/clips/reel.mp4
//   WEB_DIR=/tmp/papertok-web API_MODE=real|fixture node record.mjs
import { chromium } from '../screenshots/node_modules/playwright/index.mjs';
import { serveDir } from '../screenshots/lib/serve.mjs';
import { installApi } from '../screenshots/lib/api.mjs';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const WEB_DIR = process.env.WEB_DIR || '/tmp/papertok-web';
const clips = path.join(here, 'public/clips');
fs.mkdirSync(clips, { recursive: true });
const tmp = fs.mkdtempSync('/tmp/papertok-rec-');

const { server, url } = await serveDir(WEB_DIR);
const browser = await chromium.launch({ channel: 'chrome', args: ['--force-device-scale-factor=2'] });
const context = await browser.newContext({
  viewport: { width: 390, height: 844 }, deviceScaleFactor: 2,
  recordVideo: { dir: tmp, size: { width: 780, height: 1688 } },
});
await installApi(context, process.env.API_MODE || 'fixture');
const page = await context.newPage();
await page.goto(url);
await page.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 60000 });
// Let the reel play on its own (auto-advance) — about 34 s covers all scene types.
await page.waitForTimeout(34000);
const video = page.video();
await context.close();
await browser.close();
server.close();
const webm = await video.path();
fs.copyFileSync(webm, path.join(clips, 'reel.webm'));
execFileSync('ffmpeg', ['-y', '-i', webm, '-r', '30', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '18', '-an', path.join(clips, 'reel.mp4')], { stdio: 'inherit' });
console.log('clip ready');
