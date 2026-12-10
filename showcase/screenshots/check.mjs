// Checks every store image against the store rules. Exit code 1 if anything is off.
//   node check.mjs
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const out = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../out');
const MB = 1024 * 1024;

function png(file) {
  const b = fs.readFileSync(file);
  if (b.readUInt32BE(0) !== 0x89504e47) return null;
  const colorType = b[25]; // IHDR colour type: 4 = grey+alpha, 6 = RGBA
  return { w: b.readUInt32BE(16), h: b.readUInt32BE(20), alpha: colorType === 4 || colorType === 6, bytes: b.length };
}

// folder -> rule
const RULES = {
  play: (i) => {
    const e = [];
    // Google Play phone screenshots: PNG/JPEG, <= 8 MB, each side 320-3840 px, long side <= 2x the short side.
    if (Math.min(i.w, i.h) < 320 || Math.max(i.w, i.h) > 3840) e.push('side outside 320-3840 px');
    if (Math.max(i.w, i.h) > 2 * Math.min(i.w, i.h)) e.push('aspect ratio beyond 2:1');
    if (i.bytes > 8 * MB) e.push('larger than 8 MB');
    return e;
  },
  'appstore-6.9': (i) => (i.w === 1320 && i.h === 2868 ? [] : [`must be 1320x2868 (6.9")`]),
  'appstore-6.5': (i) => (i.w === 1284 && i.h === 2778 ? [] : [`must be 1284x2778 (6.5")`]),
  appstore: (i) => (i.w === 1290 && i.h === 2796 ? [] : ['must be 1290x2796 (6.7")']),
  store: (i) => (i.w === 1024 && i.h === 500 ? [] : ['feature graphic must be 1024x500']),
};

let bad = 0, n = 0;
for (const [dir, rule] of Object.entries(RULES)) {
  const d = path.join(out, dir);
  if (!fs.existsSync(d)) { console.log(`-    ${dir}/ (missing)`); continue; }
  for (const f of fs.readdirSync(d).filter((x) => x.endsWith('.png')).sort()) {
    const i = png(path.join(d, f));
    const errs = i ? [...rule(i), ...(i.alpha ? ['has an alpha channel'] : []), ...(i.bytes > 8 * MB ? ['> 8 MB'] : [])] : ['not a PNG'];
    n++; bad += errs.length ? 1 : 0;
    console.log(`${errs.length ? 'BAD' : 'OK '}  ${dir}/${f}  ${i ? `${i.w}x${i.h}` : ''}  ${errs.join('; ')}`);
  }
}
const play = fs.existsSync(path.join(out, 'play')) ? fs.readdirSync(path.join(out, 'play')).filter((x) => x.endsWith('.png')).length : 0;
if (play < 2 || play > 8) { console.log(`BAD  Google Play needs 2-8 phone screenshots, found ${play}`); bad++; }
console.log(`${n} images checked, ${bad} problem(s)`);
process.exit(bad ? 1 : 0);
