// Where the app gets its data while we film it.
//  API_MODE=real     -> pass requests through to the real API (agent 3) on 127.0.0.1:8787
//  API_MODE=fixture  -> answer /v1/* from fixtures/sample-feed.json (used before the API exists)
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
export const FIXTURE = path.resolve(here, '../../../fixtures/sample-feed.json');

const FEEDS = [
  { id: 'hot', title: 'Hot on alphaXiv', subtitle: 'Most discussed this month' },
  { id: 'trending', title: 'Trending today', subtitle: 'Hugging Face upvotes' },
  { id: 'new', title: 'New', subtitle: 'Submitted this week' },
];
const TRACKS = ['ai:AI', 'security:Security', 'cloud:Cloud', 'apps:Apps & Software', 'robotics:Robotics', 'science:Science']
  .map((s) => ({ id: s.split(':')[0], title: s.split(':')[1] }));

export async function realReel(apiBase = 'http://127.0.0.1:8787/v1') {
  const r = await fetch(`${apiBase}/feed/hot?limit=10`);
  return (await r.json()).items;
}

export async function installApi(context, mode) {
  if (mode === 'real') {
    // Real data, but put the best showcase reel first: one that has every scene type we film.
    const need = ['hook', 'point', 'stat', 'compare', 'steps'];
    const best = (items) => items.find((r) => need.every((t) => r.scenes.some((s) => s.type === t))) || items[0];
    await context.route(/\/v1\/feed\/(hot|trending|new)/, async (route) => {
      const res = await route.fetch();
      const body = await res.json();
      const first = best(body.items);
      body.items = [first, ...body.items.filter((r) => r !== first)];
      globalThis.__showcaseReel = first;
      route.fulfill({ response: res, json: body });
    });
    return;
  }
  const fx = JSON.parse(fs.readFileSync(FIXTURE, 'utf8'));
  const json = (body) => ({ status: 200, contentType: 'application/json', headers: { 'access-control-allow-origin': '*' }, body: JSON.stringify(body) });
  await context.route(/\/v1\//, (route) => {
    const u = new URL(route.request().url());
    const p = u.pathname.replace(/^.*\/v1/, '');
    if (p === '/healthz') return route.fulfill(json({ ok: true, papers: 2, reels: 2, chaos: false }));
    if (p === '/feeds') return route.fulfill(json(FEEDS));
    if (p === '/tracks') return route.fulfill(json(TRACKS));
    if (p.startsWith('/feed/')) return route.fulfill(json({ items: fx.items, next_cursor: null }));
    if (p.startsWith('/reel/')) return route.fulfill(json(fx.items[0]));
    return route.fulfill({ status: 404, body: '{"error":"not_found"}' });
  });
}
