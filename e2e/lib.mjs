// Shared helpers for the PaperReels E2E suite (Playwright + Chrome, Flutter web build).
import { chromium } from 'playwright';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

export const BASE = (process.env.BASE_URL || 'https://paperreels.zadcode.com').replace(/\/$/, '');
export const SHOTS = process.env.E2E_SHOTS || path.join(os.homedir(), 'coord/wave8/e2e');
export const PROFILES = {
  phone: { viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true },
  desktop: { viewport: { width: 1440, height: 900 }, deviceScaleFactor: 1 },
};

export async function launch() {
  return chromium.launch({ channel: 'chrome' });
}

/** A fresh browser context + page per test. Counts speechSynthesis.speak calls and records /v1 traffic. */
export async function openPage(browser, profile = 'phone', opts = {}) {
  const ctx = await browser.newContext({ ...PROFILES[profile], ...(opts.context || {}) });
  const page = await ctx.newPage();
  (browser.__ctxs ||= []).push(ctx);
  page.log = { requests: [], responses: [], errors: [], consoleErrors: [] };
  page.on('request', (r) => page.log.requests.push(r.url()));
  page.on('response', (r) => page.log.responses.push({ url: r.url(), status: r.status() }));
  page.on('pageerror', (e) => page.log.errors.push(String(e)));
  page.on('console', (m) => { if (m.type() === 'error') page.log.consoleErrors.push(m.text()); });
  await page.addInitScript(() => {
    window.__speak = 0;
    const s = window.speechSynthesis;
    if (s) { const o = s.speak.bind(s); s.speak = (u) => { window.__speak++; return o(u); }; }
  });
  return page;
}

export async function go(page, p = '/', { semantics = true } = {}) {
  await page.goto(BASE + p, { waitUntil: 'load' });
  if (semantics) await enableSemantics(page);
  return page;
}

/** Flutter builds its semantics tree only after the hidden placeholder is clicked. */
export async function enableSemantics(page) {
  await page.waitForSelector('flt-semantics-placeholder, flt-semantics', { state: 'attached', timeout: 30000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await page.waitForSelector('flt-semantics', { state: 'attached', timeout: 15000 });
  await page.waitForTimeout(800);
}

/** All visible text/labels Flutter exposes, one entry per semantics node (leaf-ish nodes only). */
export async function texts(page) {
  return page.evaluate(() => {
    const out = [];
    for (const e of document.querySelectorAll('[id^="flt-semantic-node"]')) {
      const label = (e.getAttribute('aria-label') || '').trim();
      if (e.querySelector('[id^="flt-semantic-node"]')) { if (label) out.push(label); continue; } // containers: own label only
      const t = (label || e.textContent || '').trim();
      if (t) out.push(t);
    }
    return out;
  });
}

export async function hasText(page, re, { timeout = 15000 } = {}) {
  const rx = re instanceof RegExp ? re : new RegExp(re.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i');
  const end = Date.now() + timeout;
  while (Date.now() < end) {
    if ((await texts(page)).some((t) => rx.test(t))) return true;
    await page.waitForTimeout(300);
  }
  return false;
}

export async function waitText(page, re, opts) {
  if (!(await hasText(page, re, opts))) {
    const seen = (await texts(page)).slice(0, 12).join(' | ');
    throw new Error(`text ${re} not found; saw: ${seen}`);
  }
}

/** Click a semantics node whose text matches `label` (string = whole text, RegExp = any match). */
export async function tap(page, label, { timeout = 10000 } = {}) {
  const rx = label instanceof RegExp ? label : new RegExp('^' + label.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '$');
  const loc = page.locator('flt-semantics').filter({ hasText: rx }).last();
  await loc.waitFor({ state: 'attached', timeout });
  await loc.click({ timeout: 4000, force: true });
}

export const audioResponses = (page) => page.log.responses.filter((r) => /\/audio\/|\.mp3/.test(r.url));
export const speakCalls = (page) => page.evaluate(() => window.__speak);

export async function shot(page, name) {
  fs.mkdirSync(SHOTS, { recursive: true });
  const f = path.join(SHOTS, name.replace(/[^a-z0-9._-]+/gi, '_') + '.png');
  await page.screenshot({ path: f });
  return f;
}

export function assert(cond, msg) { if (!cond) throw new Error(msg || 'assertion failed'); }

/** Close every context a case opened (open Flutter pages exhaust the GPU and break later cases). */
export async function closeAll(browser) {
  for (const c of browser.__ctxs || []) await c.close().catch(() => {});
  browser.__ctxs = [];
}
