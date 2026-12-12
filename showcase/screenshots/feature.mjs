// Google Play feature graphic, 1024x500 (PNG, no alpha) -> ../out/store/feature-graphic-1024x500.png
// Uses the PaperReels logo and, if present, raw/feed.png + raw/stat.png (captures of the store build).
import { chromium } from 'playwright';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const out = path.resolve(here, '../out/store');
fs.mkdirSync(out, { recursive: true });
const b64 = (f) => 'data:image/png;base64,' + fs.readFileSync(f).toString('base64');
const icon = b64(path.resolve(here, '../../app/assets/brand/icon-1024.png'));
const raw = (n) => { const f = path.join(here, 'raw', n + '.png'); return fs.existsSync(f) ? b64(f) : null; };
const phone = (img, rot, left, top) => img ? `<div class="phone" style="left:${left}px;top:${top}px;transform:rotate(${rot}deg)"><img src="${img}"></div>` : '';

const html = `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0}
body{width:1024px;height:500px;overflow:hidden;position:relative;color:#fff;font-family:'Inter','Helvetica Neue',Arial,sans-serif;
  background:radial-gradient(70% 120% at 85% 60%,#F43F5E55 0%,transparent 60%),radial-gradient(80% 120% at 10% 0%,#8B5CF688 0%,transparent 60%),linear-gradient(135deg,#22134a,#0b0a16)}
.logo{position:absolute;left:64px;top:70px;width:132px;height:132px;border-radius:30px;box-shadow:0 14px 40px #0008}
h1{position:absolute;left:64px;top:222px;font-size:76px;font-weight:800;letter-spacing:-.03em;line-height:1}
h1 b{background:linear-gradient(90deg,#8B5CF6,#F43F5E);-webkit-background-clip:text;color:transparent}
p{position:absolute;left:66px;top:318px;width:430px;text-wrap:balance;font-size:31px;line-height:1.25;color:#d9d3f2}
.phone{position:absolute;width:190px;height:412px;border-radius:30px;padding:7px;background:#101018;box-shadow:0 0 0 2px #3a3a48,0 24px 50px #000a}
.phone img{width:100%;height:100%;border-radius:23px;object-fit:cover;display:block}
</style>
<img class="logo" src="${icon}"><h1>Paper<b>Reels</b></h1><p>Research papers, as one-minute reels.</p>
${phone(raw('physics'), 7, 790, 120)}${phone(raw('feed'), -6, 585, 62)}`;

const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: 1024, height: 500 } });
await page.setContent(html, { waitUntil: 'load' });
const tmp = path.join(out, '.tmp.png');
await page.screenshot({ path: tmp });
await browser.close();
// Google Play wants 24-bit PNG without alpha.
execFileSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', tmp, '-pix_fmt', 'rgb24', path.join(out, 'feature-graphic-1024x500.png')]);
fs.unlinkSync(tmp);
console.log('wrote out/store/feature-graphic-1024x500.png');
