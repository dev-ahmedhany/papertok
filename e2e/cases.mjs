// Every E2E case. Each is  async ({ browser, profile, name }) => void  and throws on failure.
// `profiles` says where it runs (default: phone and desktop). Fresh context per case.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import * as L from './lib.mjs';
const { assert } = L;

const HERE = path.dirname(fileURLToPath(import.meta.url));
const REPO = path.join(HERE, '..');
const OLD_WEB = process.env.OLD_WEB_DIR || '/tmp/e2e-old-src/app/build/web';
const LEVEL0 = new Set(['hook', 'point', 'stat', 'compare', 'steps', 'why', 'outro']);

const reelTitle = async (p) => (await L.texts(p)).find((t) => /^Scene \d+ of \d+/.test(t)) || '';
const feedReady = (p) => L.waitText(p, /^Like$|Unlike/, { timeout: 30000 });
async function noRuntimeErrors(p) {
  const bad = p.log.errors.filter((e) => !/ResizeObserver/.test(e));
  assert(bad.length === 0, 'page errors: ' + bad.slice(0, 2).join(' || '));
}

export const cases = [
  { name: 'home-reel-plays-with-natural-voice', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/'); await feedReady(p);
      assert(await L.speakCalls(p) === 0, 'speechSynthesis.speak called before voice was on');
      await L.tap(p, 'Voice off'); await L.waitText(p, /^Voice on$/);
      await p.waitForTimeout(8000);
      const audio = L.audioResponses(p);
      assert(audio.length > 0, 'no audio request was made');
      assert(audio.every((r) => r.status === 200 || r.status === 206), 'audio status ' + JSON.stringify(audio.map((r) => r.status)));
      assert(await L.speakCalls(p) === 0, 'speechSynthesis.speak was called (browser TTS fallback)');
      await L.shot(p, `${name}-${profile}`); await noRuntimeErrors(p);
  } },
  { name: 'swipe-and-keys', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/'); await feedReady(p);
      const first = await reelTitle(p);
      await p.keyboard.press('ArrowDown'); await p.waitForTimeout(1500);
      const second = await reelTitle(p);
      assert(second && second !== first, `ArrowDown did not change the reel (${first} -> ${second})`);
      await p.keyboard.press('ArrowUp'); await p.waitForTimeout(1500);
      assert((await reelTitle(p)) === first, 'ArrowUp did not return to the first reel');
      // pointer swipe up (touch on phone, mouse drag on desktop)
      const { width: w, height: h } = L.PROFILES[profile].viewport;
      await p.mouse.move(w / 2, h * 0.7); await p.mouse.down();
      await p.mouse.move(w / 2, h * 0.5, { steps: 6 }); await p.mouse.move(w / 2, h * 0.2, { steps: 6 }); await p.mouse.up();
      await p.waitForTimeout(1500);
      assert((await reelTitle(p)) !== first, 'swipe up did not change the reel');
      await L.shot(p, `${name}-${profile}`);
  } },
  { name: 'like-and-save-survive-reload', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/'); await feedReady(p);
      await L.tap(p, 'Like'); await L.tap(p, 'Save');
      await L.waitText(p, /^Unlike$/); await L.waitText(p, /^Unsave$/);
      await p.reload(); await L.enableSemantics(p); await feedReady(p);
      await L.waitText(p, /^Unlike$/); await L.waitText(p, /^Unsave$/);
      await L.shot(p, `${name}-${profile}`);
  } },
  { name: 'for-you-signed-out', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/'); await feedReady(p);
      await L.tap(p, /^For you/); await p.waitForTimeout(2500);
      const t = (await L.texts(p)).join(' | ');
      assert(/sign in|Sign in|likes/i.test(t), 'For you shows neither a sign-in hint nor reels: ' + t.slice(0, 200));
      await L.shot(p, `${name}-${profile}`); await noRuntimeErrors(p);
  } },
  { name: 'dentistry-link-fresh', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/dentistry');
      await L.waitText(p, /dental research/i); await L.waitText(p, /^Got it$/);
      assert(p.log.requests.some((u) => /\/v1\/interest\/dentistry\/feed/.test(u)), 'dentistry feed was not requested');
      await L.shot(p, `${name}-welcome-${profile}`);
      await L.tap(p, 'Got it'); await p.waitForTimeout(1500);
      await L.waitText(p, /^Like$|Unlike/); await L.shot(p, `${name}-feed-${profile}`);
  } },
  { name: 'dentistry-link-returning', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/dentistry'); await L.tap(p, 'Got it'); await p.waitForTimeout(1000);
      await p.goto(L.BASE + '/dentistry', { waitUntil: 'load' }); await L.enableSemantics(p);
      await L.waitText(p, /^Like$|Unlike/, { timeout: 30000 });
      assert(!(await L.hasText(p, /^Got it$/, { timeout: 2500 })), 'welcome card shown again to a returning visitor');
      await L.shot(p, `${name}-${profile}`);
  } },
  { name: 'dental-alias-opens-dentistry', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/dental'); await L.waitText(p, /dental research/i);
      assert(p.log.requests.some((u) => /\/v1\/interest\/dentistry\/feed/.test(u)), '/dental did not resolve to the dentistry feed');
      await L.shot(p, `${name}-${profile}`);
  } },
  { name: 'unknown-slug-goes-home', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/no-such-interest-xyz'); await feedReady(p);
      assert(!(await L.hasText(p, /dental research/i, { timeout: 1000 })), 'unknown slug opened an interest');
      assert(await L.hasText(p, /^Hot/), 'Hot tab missing: not the home feed');
      await L.shot(p, `${name}-${profile}`);
  } },
  ...['privacy', 'terms', 'support', 'delete-account'].map((slug) => ({
    name: `page-${slug}`, profiles: ['phone', 'desktop'],
    run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      const res = await p.goto(`${L.BASE}/${slug}/`, { waitUntil: 'load' });
      assert(res.status() === 200, 'status ' + res.status());
      const h1 = await p.locator('h1').first().innerText();
      assert(h1.length > 3, 'no h1: this is the app, not the page');
      assert(await p.locator('flt-glass-pane').count() === 0, 'the Flutter app took over the page');
      const body = await p.locator('body').innerText();
      assert(!/SUPPORT_EMAIL_HERE|TODO/.test(body), 'placeholder text on page');
      assert(/support@zadcode\.com/.test(body) || (await p.locator('a[href^="mailto:support@zadcode.com"]').count()) > 0, 'support email missing');
      assert(/Zad Code/.test(body), 'publisher missing');
      if (slug === 'delete-account') assert(/Delete account/.test(body), 'in-app deletion steps missing');
      assert(!/TikTok/i.test(body), 'TikTok brand on page');
      await L.shot(p, `${name}-${profile}`);
  } })),
  { name: 'gallery-renders-every-catalog-type', profiles: ['desktop'], run: async ({ browser, profile, name }) => {
      const want = new Set();
      for (const f of fs.readdirSync(path.join(REPO, 'catalog/scenes'))) {
        if (!f.endsWith('.json')) continue;
        for (const s of JSON.parse(fs.readFileSync(path.join(REPO, 'catalog/scenes', f))).scenes || []) want.add(s.type);
      }
      assert(want.size >= 8, 'repo catalog looks empty');
      const p = await L.openPage(browser, profile);
      await L.go(p, '/gallery'); await L.waitText(p, /Text scale/);
      const seen = new Set();
      for (let i = 0; i < 400; i++) {
        for (const t of await L.texts(p)) { const m = /^([a-z_0-9]+)\s+·\s+level/.exec(t); if (m) seen.add(m[1]); }
        if ([...want].every((t) => seen.has(t))) break;
        await p.mouse.move(720, 500); await p.mouse.wheel(0, 900); await p.waitForTimeout(150);
      }
      await L.shot(p, `${name}-${profile}`);
      const missing = [...want].filter((t) => !seen.has(t));
      assert(missing.length === 0, `gallery is missing ${missing.length} of ${want.size} catalog types: ${missing.slice(0, 12).join(', ')}`);
      assert(p.log.errors.length === 0, 'page errors: ' + p.log.errors[0]);
  } },
  { name: 'force-update-blocking-page', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await p.route(/\/v1\/app-config/, (r) => r.fulfill({ status: 200, contentType: 'application/json',
        headers: { 'access-control-allow-origin': '*' },
        body: JSON.stringify({ min_build: 99, latest_build: 99, url: 'https://paperreels.zadcode.com/', message: { title: 'Update PaperReels', body: 'Please update to keep reading.' } }) }));
      await L.go(p, '/'); await L.waitText(p, /Update PaperReels/, { timeout: 20000 });
      await L.shot(p, `${name}-${profile}`);
  } },
  { name: 'update-available-banner', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await p.route(/\/v1\/app-config/, (r) => r.fulfill({ status: 200, contentType: 'application/json',
        headers: { 'access-control-allow-origin': '*' },
        body: JSON.stringify({ min_build: 1, latest_build: 99, url: 'https://paperreels.zadcode.com/' }) }));
      await L.go(p, '/'); await feedReady(p);
      await L.waitText(p, /newer version of PaperReels/i, { timeout: 20000 });
      assert(await L.hasText(p, /^Like$|Unlike/), 'the banner must not block the feed');
      await L.shot(p, `${name}-${profile}`);
  } },
  { name: 'splash-shows-before-first-frame-and-is-gone-after', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      // hold the app bundle back for 2 s so the page is observable before the first Flutter frame
      await p.route(/\/main\.dart\.js$/, async (r) => { await new Promise((ok) => setTimeout(ok, 2000)); r.continue(); });
      await p.goto(L.BASE + '/', { waitUntil: 'domcontentloaded' });
      const early = await p.evaluate(() => {
        const s = document.getElementById('splash');
        if (!s) return null;
        const r = s.getBoundingClientRect();
        return { text: s.textContent.trim(), covers: r.width >= window.innerWidth - 1 && r.height >= window.innerHeight - 1,
          bg: getComputedStyle(s).backgroundColor, pane: document.querySelectorAll('flt-glass-pane').length };
      });
      assert(early, 'no #splash in the page before the first frame');
      assert(/Loading/.test(early.text), 'splash text is "' + early.text + '"');
      assert(early.covers, 'splash does not cover the viewport');
      assert(early.pane === 0, 'Flutter had already drawn when the splash was checked');
      await L.shot(p, `${name}-splash-${profile}`);
      await L.enableSemantics(p); await feedReady(p);
      await p.waitForFunction(() => !document.getElementById('splash'), null, { timeout: 5000 })
        .catch(() => { throw new Error('splash still in the page after the first reel is visible'); });
      assert(await p.locator('flt-glass-pane').count() === 1, 'the app is not on screen');
      await L.shot(p, `${name}-app-${profile}`); await noRuntimeErrors(p);
  } },
  { name: 'no-google-sign-in-script-at-startup', run: async ({ browser, profile, name }) => {
      const p = await L.openPage(browser, profile);
      await L.go(p, '/'); await L.waitText(p, /^Hot/, { timeout: 30000 }); await p.waitForTimeout(5000);
      const gsi = p.log.requests.filter((u) => /accounts\.google\.com\/gsi/.test(u));
      assert(gsi.length === 0, 'Google sign-in script requested at startup: ' + gsi[0]);
      const scripts = await p.evaluate(() => [...document.scripts].map((s) => s.src).filter((u) => /accounts\.google\.com/.test(u)));
      assert(scripts.length === 0, 'a Google script tag is in the document: ' + scripts[0]);
      await L.shot(p, `${name}-${profile}`);
  } },
  { name: 'old-client-sv0-plays-ten-reels', profiles: ['phone'], run: async ({ browser, profile, name }) => {
      assert(fs.existsSync(path.join(OLD_WEB, 'index.html')), `old build missing at ${OLD_WEB}; run: npm run build-old`);
      const { serveDir } = await import('../showcase/screenshots/lib/serve.mjs');
      const srv = await serveDir(OLD_WEB, 0);
      try {
        const p = await L.openPage(browser, profile);
        const reelResponses = [];
        p.on('response', async (r) => { if (/\/v1\/(feed|reel|interest)\b/.test(r.url()) && r.status() === 200) reelResponses.push(r); });
        await p.goto(srv.url + '/', { waitUntil: 'load' });
        await L.enableSemantics(p); await L.waitText(p, /^Hot/, { timeout: 30000 }); await p.waitForTimeout(3000);
        const titles = new Set();
        for (let i = 0; i < 10; i++) {
          titles.add(await reelTitle(p));
          await p.keyboard.press('ArrowDown'); await p.waitForTimeout(1200);
        }
        assert(titles.size >= 8, 'only ' + titles.size + ' distinct reels were reached');
        assert(p.log.requests.every((u) => !/sv=/.test(u) || /sv=0\b/.test(u)), 'old client sent a non-zero sv');
        const types = new Set();
        for (const r of reelResponses) {
          try { const j = await r.json(); for (const reel of j.reels || j.items || [j]) for (const s of reel.scenes || []) types.add(s.type); } catch {}
        }
        const bad = [...types].filter((t) => !LEVEL0.has(t) && t !== 'quote');
        assert(types.size > 0, 'could not read any scene from the API responses');
        assert(bad.length === 0, 'old client received non-level-0 scene types: ' + bad.join(', '));
        await noRuntimeErrors(p); await L.shot(p, `${name}-${profile}`);
      } finally { srv.server.close(); }
  } },
  { name: 'browser-zoom-200-no-clipped-text', profiles: ['phone', 'desktop'], run: async ({ browser, profile, name }) => {
      // 200% browser zoom = half the CSS pixels at twice the density
      const v = L.PROFILES[profile].viewport;
      const p = await L.openPage(browser, profile, { context: { viewport: { width: Math.round(v.width / 2), height: Math.round(v.height / 2) }, deviceScaleFactor: (L.PROFILES[profile].deviceScaleFactor || 1) * 2 } });
      await L.go(p, '/'); await feedReady(p); await p.waitForTimeout(2500);
      const boxes = await p.evaluate(() => [...document.querySelectorAll('[id^="flt-semantic-node"]')].filter((e) => !e.querySelector('[id^="flt-semantic-node"]') && (e.getAttribute('aria-label') || e.textContent || '').trim())
        .map((e) => { const r = e.getBoundingClientRect(); return { t: (e.getAttribute('aria-label') || e.textContent).trim().slice(0, 40), l: r.left, r: r.right, top: r.top, bot: r.bottom, w: r.width, h: r.height }; }));
      const W = Math.round(v.width / 2);
      // the topic chips scroll sideways on purpose: skip the row that holds "All"
      const chipTops = boxes.filter((b) => /^All( topics)?\b/.test(b.t)).map((b) => b.top);
      const inChips = (b) => chipTops.some((t) => Math.abs(b.top - t) < 8);
      const clipped = boxes.filter((b) => b.w > 0 && !inChips(b) && (b.l < -1 || b.r > W + 1));
      // the reel's action buttons must never sit on top of each other
      const acts = boxes.filter((b) => /^(Like|Unlike|Save|Unsave|Share|Read on arXiv|Discuss on alphaXiv)$/.test(b.t));
      const overlaps = [];
      for (let i = 0; i < acts.length; i++) for (let j = i + 1; j < acts.length; j++) {
        const a1 = acts[i], b1 = acts[j];
        const ox = Math.min(a1.r, b1.r) - Math.max(a1.l, b1.l), oy = Math.min(a1.bot, b1.bot) - Math.max(a1.top, b1.top);
        if (ox > 4 && oy > 4) overlaps.push(`${a1.t} x ${b1.t}`);
      }
      await L.shot(p, `${name}-${profile}`);
      assert(boxes.length > 3, 'no text nodes found');
      assert(clipped.length === 0, 'text outside the viewport: ' + clipped.slice(0, 3).map((b) => `${b.t} [${Math.round(b.l)}..${Math.round(b.r)} of ${W}]`).join('; '));
      assert(overlaps.length === 0, 'action buttons overlap at 200% zoom: ' + overlaps.join('; '));
  } },
];
