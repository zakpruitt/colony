// node props_extract.js <world dir> <out dir>: writes each prop's and icon's .px from base.js + pass7 + pass8.
const fs = require('fs'), vm = require('vm'), path = require('path');
const SRC = process.argv[2], OUT = process.argv[3];
vm.runInThisContext(['base.js', 'pass7.js', 'pass8.js'].map(f => fs.readFileSync(path.join(SRC, f), 'utf8')).join('\n'));
const AREA_ID = { moss: 'mossy_hollow', clay: 'claypits', crypt: 'old_crypt', deep: 'ember_deep' };
const LIST = [
  ['chest', 'moss', 'prop', 'A locked chest (Lockpicker). Gold seam under the lid; the lid opens on its pivot.'],
  ['locked_gate', 'clay', 'prop', 'A locked gate (Gate). Dark bars; the lock is the only gold in the room.'],
  ['rune_seal', 'crypt', 'prop', 'A rune seal (Runereader). Its six runes are drawn by code (base.js fx), not in the sheet.'],
  ['rubble', 'clay', 'prop', 'Rubble (Strongarm). A dark heap with glowcaps on it; the caps glow in the area light.'],
  ['wanderer', 'moss', 'prop', 'A hurt wanderer (Mender): one of the little folk by a gold lamp.'],
  ['campfire', 'moss', 'prop', 'The camp: tent and logs; the fire and the pennant are drawn by code (base.js fx), ember and gold.'],
  ['i_gold', 'moss', 'item', 'Gold, 16x16 icon. Spins (scale x) and bobs; glints.'],
  ['i_glowcap', 'moss', 'item', 'Glowcaps (Mossy Hollow), 16x16 icon.'],
  ['i_clay', 'clay', 'item', 'Clay (Claypits), 16x16 icon.'],
  ['i_bone', 'crypt', 'item', 'Old bones (Old Crypt), 16x16 icon.'],
  ['i_ember', 'deep', 'item', 'Embers (Ember Deep), 16x16 icon; the flames are drawn by code (base.js fx).'],
];
const SYMBOLS = ['#', '+', 'o', 'O', 'm', 'e', 'r', 'R', 'd'];
function canvas(w, h, at, rows) {
  const g = []; for (let y = 0; y < h; y++) g.push(new Array(w).fill('.'));
  rows.forEach((row, r) => { for (let c = 0; c < row.length; c++) { const ch = row[c]; if (ch === '.' || ch === ' ') continue; const x = at[0] + c, y = at[1] + r; if (x < 0 || y < 0 || x >= w || y >= h) throw new Error('out ' + x + ',' + y); g[y][x] = ch; } });
  return g.map(r => r.join(''));
}
fs.mkdirSync(OUT, { recursive: true });
for (const [id, area0, cat, words] of LIST) {
  const T = THINGS[id], area = T.pale || area0, light = AREA_ID[area] + '_light', alt = T.alt ? 'ember' : 'gold';
  const name = { '#': 'fill', '+': 'mid', o: light, O: light + '_hot', m: light + '_dim', e: light, r: alt, R: alt + '_hot', d: alt + '_dim' };
  const [w, h] = T.size, pivot = T.pivot || [w >> 1, h - 1];
  const parts = typeof T.parts === 'function' ? T.parts() : T.parts;
  const blocks = [], used = new Set();
  for (const pn in parts) { const p = parts[pn]; const g = canvas(w, h, p.at, p.rows); g.forEach(r => [...r].forEach(ch => ch !== '.' && used.add(ch))); blocks.push('', '[' + pn + ']' + (p.pivot ? ' pivot=' + p.pivot[0] + ',' + p.pivot[1] : ''), ...g); }
  const file = id.replace(/^i_/, '');
  const lines = ['# ' + file + ': Deepglow ' + (cat === 'item' ? 'icon' : 'prop') + ' from .shots/art_poc/world/base.js (world-2.html), rows pasted at their mock-up offsets.',
    '# ' + words, '# `o`/`O`/`m` are the light of the area it was drawn in (' + AREA_ID[area] + '); `r`/`R`/`d` are ' + alt + '.',
    'category = ' + cat, 'size = ' + w + 'x' + h, 'pivot = ' + pivot[0] + ',' + pivot[1], 'palette = deepglow'];
  for (const s of SYMBOLS) if (used.has(s)) lines.push('colour ' + s + ' = ' + name[s]);
  for (const s of used) if (!SYMBOLS.includes(s)) throw new Error(id + ' symbol ' + s);
  fs.writeFileSync(path.join(OUT, file + '.px'), lines.concat(blocks).join('\n') + '\n');
  console.log(file, w + 'x' + h, Object.keys(parts).join('/'), [...used].join(''));
}
