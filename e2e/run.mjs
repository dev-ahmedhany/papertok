// One command runs every case:  node run.mjs [--base URL] [--only substring] [--profile phone|desktop]
// Pass/fail per case and profile; screenshots land in ~/coord/wave8/e2e/. Exit code 1 if anything failed.
const arg = (k) => { const i = process.argv.indexOf(k); return i > 0 ? process.argv[i + 1] : undefined; };
if (arg('--base')) process.env.BASE_URL = arg('--base'); // must be set before lib.mjs reads it
const { launch, BASE, closeAll } = await import('./lib.mjs');
const { cases } = await import('./cases.mjs');
const only = arg('--only'), onlyProfile = arg('--profile');

const browser = await launch();
const rows = [];
for (const c of cases) {
  if (only && !c.name.includes(only)) continue;
  for (const profile of c.profiles || ['phone', 'desktop']) {
    if (onlyProfile && profile !== onlyProfile) continue;
    const t0 = Date.now();
    let err = null;
    try { await c.run({ browser, profile, name: c.name }); } catch (e) { err = e; }
    await closeAll(browser);
    const row = { name: c.name, profile, ok: !err, secs: ((Date.now() - t0) / 1000).toFixed(1), err: err && String(err.message).split('\n')[0].slice(0, 300) };
    rows.push(row);
    console.log(`${row.ok ? 'PASS' : 'FAIL'}  ${c.name} [${profile}] ${row.secs}s${row.err ? '\n      ' + row.err : ''}`);
  }
}
await browser.close();
const failed = rows.filter((r) => !r.ok);
console.log(`\n${BASE}: ${rows.length - failed.length}/${rows.length} passed`);
process.exit(failed.length ? 1 : 0);
