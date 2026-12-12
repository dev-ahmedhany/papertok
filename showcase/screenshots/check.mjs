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
};

let bad = 0, n = 0;
function report(label, i, errs) {
  n++; bad += errs.length ? 1 : 0;
  console.log(`${errs.length ? 'BAD' : 'OK '}  ${label}  ${i ? `${i.w}x${i.h}` : ''}  ${errs.join('; ')}`);
}
const alphaBytes = (i) => [...(i.alpha ? ['has an alpha channel'] : []), ...(i.bytes > 8 * MB ? ['> 8 MB'] : [])];
// the generator's feature graphic(s) only: other images in out/store (gallery shots) are not store assets
const storeOut = path.join(out, 'store');
if (fs.existsSync(storeOut)) for (const f of fs.readdirSync(storeOut).filter((x) => /^feature-graphic.*\.png$/.test(x))) {
  const i = png(path.join(storeOut, f));
  report(`store/${f}`, i, i ? [...(i.w === 1024 && i.h === 500 ? [] : ['feature graphic must be 1024x500']), ...alphaBytes(i)] : ['not a PNG']);
}
// the final images the listing-as-code ships (repo store/ folder)
const repoStore = path.join(out, '..', '..', 'store');
const ASC = path.join(repoStore, 'appstore/screenshots/en-US');
if (fs.existsSync(ASC)) for (const f of fs.readdirSync(ASC).filter((x) => x.endsWith('.png')).sort()) {
  const want = f.startsWith('65-') ? [1284, 2778] : f.startsWith('69-') ? [1320, 2868] : null;
  const i = png(path.join(ASC, f));
  report(`repo store/appstore/${f}`, i, !i ? ['not a PNG'] : [...(want && (i.w !== want[0] || i.h !== want[1]) ? [`must be ${want.join('x')}`] : []), ...(want ? [] : ['unknown size prefix']), ...alphaBytes(i)]);
}
const PLAY = path.join(repoStore, 'play/metadata/android/en-US/images');
let playRepo = 0;
if (fs.existsSync(PLAY)) {
  for (const f of fs.readdirSync(path.join(PLAY, 'phoneScreenshots')).filter((x) => x.endsWith('.png')).sort()) {
    const i = png(path.join(PLAY, 'phoneScreenshots', f)); playRepo++;
    report(`repo store/play/phone/${f}`, i, i ? [...RULES.play(i), ...alphaBytes(i)] : ['not a PNG']);
  }
  const fg = png(path.join(PLAY, 'featureGraphic.png'));
  report('repo store/play/featureGraphic.png', fg, fg ? [...(fg.w === 1024 && fg.h === 500 ? [] : ['must be 1024x500']), ...alphaBytes(fg)] : ['missing/not a PNG']);
  const ic = png(path.join(PLAY, 'icon.png'));
  report('repo store/play/icon.png', ic, ic ? [...(ic.w === 512 && ic.h === 512 ? [] : ['Play icon must be 512x512'])] : ['missing/not a PNG']);
  if (playRepo < 2 || playRepo > 8) { console.log(`BAD  repo Play listing has ${playRepo} phone screenshots (needs 2-8)`); bad++; }
}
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
