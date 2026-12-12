// Opens /gallery in the built web app (flutter build web first) and saves screenshots to /tmp.
// Usage: node gallery-shot.mjs
import { serveDir } from './lib/serve.mjs';
import { chromium } from 'playwright';
const s = await serveDir('/home/demo/papertok-store/app/build/web');
const b = await chromium.launch({ channel: 'chrome' });
const pg = await b.newPage({ viewport: { width: 1000, height: 900 } });
await pg.goto(`${s.url}/gallery`);
await pg.waitForSelector('flt-glass-pane', { state: 'attached' });
await pg.waitForTimeout(3000);
await pg.screenshot({ path: '/tmp/gallery-top.png' });
await pg.mouse.click(487, 84); // text scale 2.0
await pg.waitForTimeout(3500);
await pg.screenshot({ path: '/tmp/gallery-top-2.0.png' });
await pg.mouse.move(500, 500);
for (let i = 0; i < 12; i++) { await pg.mouse.wheel(0, 1200); await pg.waitForTimeout(150); } // end of list: the quote row has a fallback
await pg.waitForTimeout(3500);
await pg.screenshot({ path: '/tmp/gallery-quote-2.0.png' });
await b.close(); process.exit(0);
