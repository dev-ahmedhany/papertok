// Checks an interest link on the live site: link-preview tags (no JS), the og image, and the app opening on that interest.
// Usage: node check-live-link.mjs [https://paperreels.zadcode.com/dentistry]  -> screenshot in /tmp/live-link.png
import { chromium } from 'playwright';
const url = process.argv[2] ?? 'https://paperreels.zadcode.com/dentistry';
const origin = new URL(url).origin;
let bad = 0;
const check = (ok, what) => { console.log(ok ? 'OK  ' : 'FAIL', what); if (!ok) bad++; };

// 1. What WhatsApp sees: the raw HTML, no JavaScript.
const raw = await (await fetch(url, { headers: { 'User-Agent': 'WhatsApp/2.23' } })).text();
const meta = (p) => raw.match(new RegExp(`<meta[^>]+(?:property|name)="${p}"[^>]+content="([^"]*)"`, 'i'))?.[1];
const title = raw.match(/<title>([^<]*)/i)?.[1];
console.log('title:', title, '| og:title:', meta('og:title'), '| og:image:', meta('og:image'));
check(/dentist/i.test(title ?? '') && /dentist/i.test(meta('og:title') ?? ''), 'title and og:title mention dentists');
check(!!meta('og:description') && !!meta('twitter:card'), 'og:description and twitter:card present');
const img = meta('og:image');
if (img) {
  const r = await fetch(new URL(img, origin));
  check(r.ok && (r.headers.get('content-type') ?? '').includes('image/png'), `og:image loads as PNG (${r.status})`);
} else check(false, 'og:image present');

// 2. The app itself, at phone size.
const b = await chromium.launch({ channel: 'chrome' });
const pg = await b.newPage({ viewport: { width: 390, height: 844 } });
const apiCalls = [];
pg.on('request', (q) => { if (q.url().includes('/v1/interest')) apiCalls.push(q.url()); });
await pg.goto(url);
await pg.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 30000 });
await pg.waitForTimeout(6000);
await pg.screenshot({ path: '/tmp/live-link.png' });
check(apiCalls.some((u) => /\/v1\/interest\/dentistry/.test(u)), 'app asked the API for /v1/interest/dentistry');
await b.close();
console.log(bad ? `${bad} problem(s)` : 'all good — look at /tmp/live-link.png (feed should be on Dentistry, welcome card shown)');
process.exit(bad ? 1 : 0);
