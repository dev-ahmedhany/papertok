// Static server for A/B performance runs: brotli, ETag/304 and cache headers like the live site.
//   node perfserve.mjs <dir> <port> [headers-file]     (headers-file = a Cloudflare-style _headers file, optional)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import crypto from 'node:crypto';

const [dir, port, hfile] = [process.argv[2], +process.argv[3], process.argv[4]];
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.wasm': 'application/wasm',
  '.css': 'text/css', '.png': 'image/png', '.otf': 'font/otf', '.ttf': 'font/ttf', '.svg': 'image/svg+xml', '.ico': 'image/x-icon' };
const COMPRESS = new Set(['.html', '.js', '.json', '.wasm', '.css', '.svg', '.otf', '.ttf']);

// _headers: "/path/*\n  Header: value" blocks
const rules = [];
if (hfile) {
  let cur = null;
  for (const ln of fs.readFileSync(hfile, 'utf8').split('\n')) {
    if (!ln.trim() || ln.trim().startsWith('#')) continue;
    if (!/^\s/.test(ln)) { cur = { pat: ln.trim(), h: {} }; rules.push(cur); }
    else { const i = ln.indexOf(':'); cur.h[ln.slice(0, i).trim().toLowerCase()] = ln.slice(i + 1).trim(); }
  }
}
const match = (pat, p) => new RegExp('^' + pat.replace(/[.+?^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*') + '$').test(p);
const cache = new Map();

http.createServer((req, res) => {
  let p = decodeURIComponent(new URL(req.url, 'http://x').pathname);
  let file = path.join(dir, p);
  if (fs.existsSync(file) && fs.statSync(file).isDirectory() && fs.existsSync(path.join(file, 'index.html'))) file = path.join(file, 'index.html');
  if (!file.startsWith(path.resolve(dir)) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) file = path.join(dir, 'index.html');
  const ext = path.extname(file);
  let e = cache.get(file);
  if (!e) {
    const raw = fs.readFileSync(file);
    e = { raw, etag: '"' + crypto.createHash('md5').update(raw).digest('hex').slice(0, 16) + '"',
      br: COMPRESS.has(ext) ? zlib.brotliCompressSync(raw, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 5 } }) : null };
    cache.set(file, e);
  }
  const headers = { 'content-type': TYPES[ext] || 'application/octet-stream', etag: e.etag, 'cache-control': 'public, max-age=0, must-revalidate', vary: 'accept-encoding' };
  for (const r of rules) if (match(r.pat, p)) Object.assign(headers, r.h);
  if (req.headers['if-none-match'] === e.etag) { res.writeHead(304, headers); return res.end(); }
  const useBr = e.br && /\bbr\b/.test(req.headers['accept-encoding'] || '');
  if (useBr) headers['content-encoding'] = 'br';
  res.writeHead(200, headers);
  res.end(useBr ? e.br : e.raw);
}).listen(port, '127.0.0.1', () => console.log(`serving ${dir} on ${port}`));
