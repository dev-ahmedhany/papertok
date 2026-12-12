// Web performance of the live site on a phone profile (Chrome DevTools protocol).
//   node perf.mjs [--base URL] [--runs 3] [--json out.json]
// Measures, for a cold and a warm (return visit, HTTP cache kept) visit, unthrottled and on throttled "slow 4G, 4x CPU":
//   DOMContentLoaded / load, first Flutter frame, first reel visible (semantics "Like" node), LCP, CLS,
//   transfer total and the biggest files (encoded bytes over the wire).
import { chromium } from 'playwright';
import fs from 'node:fs';

const arg = (k, d) => { const i = process.argv.indexOf(k); return i > 0 ? process.argv[i + 1] : d; };
const BASE = (arg('--base', 'https://paperreels.zadcode.com')).replace(/\/$/, '');
const RUNS = +arg('--runs', 3);
const BLOCK = (arg('--block', '') || '').split(',').filter(Boolean); // hosts to abort, to size what they cost
const COLD_SLOW_ONLY = process.argv.includes('--cold-slow-only');
const PHONE = { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2.625, isMobile: true, hasTouch: true };
const NETS = {
  unthrottled: null,
  // Lighthouse mobile preset: 1.6 Mbps down, 750 kbps up, 150 ms RTT (slow 4G), CPU 4x slower
  'slow-4g-4xcpu': { latency: 150, downloadThroughput: (1.6 * 1024 * 1024) / 8, uploadThroughput: (750 * 1024) / 8, cpu: 4 },
};

const median = (a) => a.slice().sort((x, y) => x - y)[Math.floor(a.length / 2)];

async function visit(browser, net, ctx, page, cdp, warm) {
  const res = new Map(); // requestId -> {url, bytes}
  cdp.on('Network.responseReceived', (e) => res.set(e.requestId, { url: e.response.url, bytes: 0, status: e.response.status, fromCache: e.response.fromDiskCache || e.response.fromServiceWorker }));
  cdp.on('Network.loadingFinished', (e) => { const r = res.get(e.requestId); if (r) r.bytes = e.encodedDataLength; });
  await page.addInitScript(() => {
    window.__cls = 0; window.__lcp = 0;
    new PerformanceObserver((l) => { for (const e of l.getEntries()) if (!e.hadRecentInput) window.__cls += e.value; }).observe({ type: 'layout-shift', buffered: true });
    new PerformanceObserver((l) => { for (const e of l.getEntries()) window.__lcp = e.startTime; }).observe({ type: 'largest-contentful-paint', buffered: true });
  });
  const t0 = Date.now();
  const nav = page.goto(BASE + '/', { waitUntil: 'load' });
  const frame = page.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 120000 }).then(() => Date.now() - t0);
  await nav; const loadMs = Date.now() - t0;
  const firstFrameMs = await frame;
  await page.waitForSelector('flt-semantics-placeholder, flt-semantics', { state: 'attached', timeout: 120000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  let reelMs = null;
  for (let i = 0; i < 600 && reelMs === null; i++) {
    const ok = await page.evaluate(() => [...document.querySelectorAll('[id^="flt-semantic-node"]')].some((e) => !e.querySelector('[id^="flt-semantic-node"]') && /^(Like|Unlike)$/.test(((e.getAttribute('aria-label') || '') || e.textContent || '').trim())));
    if (ok) reelMs = Date.now() - t0; else await page.waitForTimeout(100);
  }
  await page.waitForTimeout(1500);
  const m = await page.evaluate(() => {
    const n = performance.getEntriesByType('navigation')[0] || {};
    const fcp = performance.getEntriesByName('first-contentful-paint')[0];
    return { dcl: Math.round(n.domContentLoadedEventEnd || 0), fcp: Math.round(fcp ? fcp.startTime : 0), lcp: Math.round(window.__lcp), cls: +window.__cls.toFixed(4) };
  });
  const all = [...res.values()];
  const transfer = all.reduce((s, r) => s + (r.bytes || 0), 0);
  const big = all.filter((r) => r.bytes > 50 * 1024).sort((a, b) => b.bytes - a.bytes).slice(0, 8).map((r) => ({ url: r.url.replace(BASE, '').slice(0, 90), kb: Math.round(r.bytes / 1024) }));
  const external = [...new Set(all.map((r) => new URL(r.url).host).filter((h) => !BASE.includes(h)))];
  const revalidated = all.filter((r) => r.status === 304).length;
  return { loadMs, firstFrameMs, reelMs, ...m, transferKB: Math.round(transfer / 1024), requests: all.length, revalidated304: revalidated, big, external };
}

const browser = await chromium.launch({ channel: 'chrome' });
const out = {};
for (const [netName, net] of Object.entries(NETS)) {
  if (COLD_SLOW_ONLY && !net) continue;
  for (const warm of COLD_SLOW_ONLY ? [false] : [false, true]) {
    const runs = [];
    for (let i = 0; i < RUNS; i++) {
      const ctx = await browser.newContext(PHONE);
      for (const h of BLOCK) await ctx.route(`**://${h}/**`, (r) => r.abort());
      const page = await ctx.newPage();
      const cdp = await ctx.newCDPSession(page);
      await cdp.send('Network.enable');
      await cdp.send('Network.setCacheDisabled', { cacheDisabled: false });
      if (net) {
        await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: net.latency, downloadThroughput: net.downloadThroughput, uploadThroughput: net.uploadThroughput });
        await cdp.send('Emulation.setCPUThrottlingRate', { rate: net.cpu });
      }
      if (warm) { // prime the HTTP cache with one full visit, then measure a second navigation
        await page.goto(BASE + '/', { waitUntil: 'load' });
        await page.waitForSelector('flt-glass-pane', { state: 'attached', timeout: 120000 }); await page.waitForTimeout(4000);
        cdp.removeAllListeners();
      }
      runs.push(await visit(browser, net, ctx, page, cdp, warm));
      await ctx.close();
    }
    const key = `${netName} / ${warm ? 'warm (return visit)' : 'cold'}`;
    out[key] = { median: Object.fromEntries(['loadMs', 'firstFrameMs', 'reelMs', 'fcp', 'lcp', 'cls', 'transferKB', 'requests', 'revalidated304'].map((k) => [k, median(runs.map((r) => r[k] ?? 0))])), big: runs[0].big, external: runs[0].external, runs };
    console.log(key, JSON.stringify(out[key].median));
  }
}
await browser.close();
const f = arg('--json'); if (f) fs.writeFileSync(f, JSON.stringify(out, null, 1));
