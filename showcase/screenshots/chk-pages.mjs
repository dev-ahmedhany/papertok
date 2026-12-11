import { serveDir } from './lib/serve.mjs';
import { chromium } from 'playwright';
const s = await serveDir('/home/demo/papertok-store/app/build/web');
const port = new URL(s.url).port;
const b = await chromium.launch({ channel: 'chrome' });
for (const p of ['privacy','terms','support','delete-account']) {
  for (const scheme of ['light','dark']) {
    const pg = await b.newPage({ viewport:{width:390,height:844}, colorScheme: scheme });
    await pg.goto(`http://127.0.0.1:${port}/${p}/`);
    const h1 = await pg.textContent('h1');
    const flutter = await pg.locator('flt-glass-pane').count();
    console.log(p, scheme, '|', h1, '| flutter panes:', flutter, '| mailto:', await pg.locator('a[href^=mailto]').count());
    if (scheme==='dark' || p==='privacy') await pg.screenshot({ path:`/tmp/pg-${p}-${scheme}.png`, fullPage:false });
  }
}
await b.close(); process.exit(0);
