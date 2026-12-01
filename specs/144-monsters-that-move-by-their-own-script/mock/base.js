// Colony art-style proof of concept: a software pixel renderer shared by every style.
// Runs in a browser (blits to a canvas) and in node (frames to PNG) from the same code.
var W = 320, H = 180, FLOOR = 140, LOOP = 9.0;

function hex(s) { var n = parseInt(s, 16); return [((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255]; }
function mix(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]; }
function mul(a, k) { return [a[0] * k, a[1] * k, a[2] * k]; }
function clamp(v, a, b) { return v < a ? a : v > b ? b : v; }
function lerp(a, b, t) { return a + (b - a) * t; }
function sstep(a, b, v) { var t = clamp((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
function seg(a, b, v) { return clamp((v - a) / (b - a), 0, 1); }
function easeOut(t) { return 1 - (1 - t) * (1 - t); }
function easeIn(t) { return t * t; }
function backOut(t) { var c = 2.2; return 1 + (c + 1) * Math.pow(t - 1, 3) + c * Math.pow(t - 1, 2); }
function hash2(x, y) { var n = (x * 374761393 + y * 668265263) | 0; n = (n ^ (n >>> 13)) * 1274126177 | 0; return ((n ^ (n >>> 16)) >>> 0) / 4294967296; }
function makeRng(seed) { var s = seed >>> 0; return function () { s = (s + 0x6D2B79F5) | 0; var t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; }; }
var BAYER = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];
function bayer(x, y) { return (BAYER[(x & 3) + ((y & 3) << 2)] + 0.5) / 16; }

// ---- frame --------------------------------------------------------------------------------
function makeFrame() {
  return {
    col: new Float32Array(W * H * 3),   // the world, before light
    solid: new Uint8Array(W * H),       // 1 where the pixel is earth (takes less light)
    acol: new Float32Array(W * H * 3),  // the characters
    aid: new Uint8Array(W * H),         // 0 none, else actor id
    emit: new Float32Array(W * H * 3),  // what glows (bloom source)
    over: new Float32Array(W * H * 3),  // unlit overlay (effects, numbers)
    oa: new Uint8Array(W * H),
    out: new Float32Array(W * H * 3),
    tmp: new Float32Array(W * H * 3),
    tmp2: new Float32Array(W * H * 3)
  };
}
function clearFrame(f) { f.col.fill(0); f.solid.fill(0); f.acol.fill(0); f.aid.fill(0); f.emit.fill(0); f.over.fill(0); f.oa.fill(0); }
function pset(buf, x, y, c) { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= W || y >= H) return; var i = (y * W + x) * 3; buf[i] = c[0]; buf[i + 1] = c[1]; buf[i + 2] = c[2]; }
function padd(buf, x, y, c, k) { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= W || y >= H) return; var i = (y * W + x) * 3; buf[i] += c[0] * k; buf[i + 1] += c[1] * k; buf[i + 2] += c[2] * k; }
function rect(buf, x, y, w, h, c) { for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) pset(buf, x + i, y + j, c); }
// Overlay drawing: unlit pixels over everything, optionally glowing.
function oset(f, x, y, c, glow) { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= W || y >= H) return; var i = y * W + x; f.oa[i] = 1; f.over[i * 3] = c[0]; f.over[i * 3 + 1] = c[1]; f.over[i * 3 + 2] = c[2]; if (glow) padd(f.emit, x, y, c, glow); }
function orect(f, x, y, w, h, c, glow) { for (var j = 0; j < h; j++) for (var i = 0; i < w; i++) oset(f, x + i, y + j, c, glow); }
function odisc(f, cx, cy, r, c, glow) { var R = Math.ceil(r); for (var j = -R; j <= R; j++) for (var i = -R; i <= R; i++) if (i * i + j * j <= r * r + 0.3) oset(f, cx + i, cy + j, c, glow); }
function oline(f, x0, y0, x1, y1, c, glow) { var n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) | 0; for (var i = 0; i <= n; i++) { var t = n ? i / n : 0; oset(f, Math.round(lerp(x0, x1, t)), Math.round(lerp(y0, y1, t)), c, glow); } }

// ---- sprites ------------------------------------------------------------------------------
// A sprite is parts on one shared canvas, as in the game: { w, h, pivot, parts: { name: { px, pivot } }, order }
// px holds a colour index per pixel, -1 for empty. colours is the sprite's own table.
function parsePx(text, palette) {  // the game's .px format
  var lines = text.split(/\r?\n/), sp = { parts: {}, order: [], colors: [], w: 0, h: 0, pivot: null }, cur = null, row = 0, idx = {};
  function ci(ch) { if (!(ch in idx)) { idx[ch] = sp.colors.length; sp.colors.push(palette[ch]); } return idx[ch]; }
  for (var li = 0; li < lines.length; li++) {
    var l = lines[li]; if (!l || l[0] === '#') continue;
    var m;
    if ((m = /^size\s*=\s*(\d+)x(\d+)/.exec(l))) { sp.w = +m[1]; sp.h = +m[2]; continue; }
    if ((m = /^pivot\s*=\s*(\d+),(\d+)/.exec(l))) { sp.pivot = [+m[1], +m[2]]; continue; }
    if (/^category/.test(l)) continue;
    if ((m = /^\[(\w+)\](?:\s*pivot=(\d+),(\d+))?/.exec(l))) {
      if (!sp.pivot) sp.pivot = [sp.w >> 1, sp.h - 1];
      cur = { px: new Int16Array(sp.w * sp.h).fill(-1), pivot: m[2] ? [+m[2], +m[3]] : sp.pivot.slice() };
      sp.parts[m[1]] = cur; sp.order.push(m[1]); row = 0; continue;
    }
    if (cur && row < sp.h) { for (var x = 0; x < sp.w; x++) { var ch = l[x]; if (ch && ch !== '.') cur.px[row * sp.w + x] = ci(ch); } row++; }
  }
  return sp;
}
// Our own compact format: parts given as { at:[x,y], pivot:[x,y], rows:[...] } on a w x h canvas.
function makeSprite(w, h, pivot, palette, parts) {
  var sp = { parts: {}, order: [], colors: [], w: w, h: h, pivot: pivot }, idx = {};
  function ci(ch) { if (!(ch in idx)) { if (!palette[ch]) throw new Error('no colour ' + ch); idx[ch] = sp.colors.length; sp.colors.push(palette[ch]); } return idx[ch]; }
  for (var name in parts) {
    var p = parts[name], px = new Int16Array(w * h).fill(-1);
    for (var r = 0; r < p.rows.length; r++) for (var x = 0; x < p.rows[r].length; x++) {
      var ch = p.rows[r][x]; if (ch === '.' || ch === ' ') continue;
      var X = p.at[0] + x, Y = p.at[1] + r; if (X < 0 || Y < 0 || X >= w || Y >= h) throw new Error(name + ' off canvas');
      px[Y * w + X] = ci(ch);
    }
    sp.parts[name] = { px: px, pivot: p.pivot || pivot.slice() }; sp.order.push(name);
  }
  return sp;
}
// Adds a 1px outline to every part. colourOf(neighbourColour) gives the outline colour (flat ink, or a
// darker shade of what it borders).
function outlineSprite(sp, colourOf, skip) {
  var cache = {};
  for (var n in sp.parts) {
    if (skip && skip[n]) continue;
    var px = sp.parts[n].px, src = px.slice();
    for (var y = 0; y < sp.h; y++) for (var x = 0; x < sp.w; x++) {
      if (src[y * sp.w + x] >= 0) continue;
      var nb = -1, d = [[0, 1], [1, 0], [0, -1], [-1, 0]];
      for (var k = 0; k < 4; k++) { var X = x + d[k][0], Y = y + d[k][1]; if (X >= 0 && Y >= 0 && X < sp.w && Y < sp.h && src[Y * sp.w + X] >= 0) { nb = src[Y * sp.w + X]; break; } }
      if (nb < 0) continue;
      if (!(nb in cache)) { cache[nb] = sp.colors.length; sp.colors.push(colourOf(sp.colors[nb])); }
      px[y * sp.w + x] = cache[nb];
    }
  }
  return sp;
}

// 2x3 affine: [a, b, c, d, e, f] maps (x, y) to (a x + c y + e, b x + d y + f)
function mId() { return [1, 0, 0, 1, 0, 0]; }
function mMul(m, n) { return [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3], m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]]; }
function mT(x, y) { return [1, 0, 0, 1, x, y]; }
function mS(x, y) { return [x, 0, 0, y, 0, 0]; }
function mR(deg) { var a = deg * Math.PI / 180, c = Math.cos(a), s = Math.sin(a); return [c, s, -s, c, 0, 0]; }
function mAbout(m, px, py) { return mMul(mT(px, py), mMul(m, mT(-px, -py))); }
function mApply(m, x, y) { return [m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]]; }
function mInv(m) { var det = m[0] * m[3] - m[1] * m[2]; var a = m[3] / det, b = -m[1] / det, c = -m[2] / det, d = m[0] / det; return [a, b, c, d, -(a * m[4] + c * m[5]), -(b * m[4] + d * m[5])]; }

// Draws one part into the character layer through matrix M (sprite pixels to screen).
function blitPart(f, sp, name, M, id, shade) {
  var part = sp.parts[name]; if (!part) return;
  var inv = mInv(M), xs = [], ys = [], cs = [[0, 0], [sp.w, 0], [0, sp.h], [sp.w, sp.h]];
  for (var k = 0; k < 4; k++) { var p = mApply(M, cs[k][0], cs[k][1]); xs.push(p[0]); ys.push(p[1]); }
  var x0 = Math.max(0, Math.floor(Math.min.apply(null, xs))), x1 = Math.min(W - 1, Math.ceil(Math.max.apply(null, xs)));
  var y0 = Math.max(0, Math.floor(Math.min.apply(null, ys))), y1 = Math.min(H - 1, Math.ceil(Math.max.apply(null, ys)));
  for (var y = y0; y <= y1; y++) for (var x = x0; x <= x1; x++) {
    var sx = Math.floor(inv[0] * (x + 0.5) + inv[2] * (y + 0.5) + inv[4]), sy = Math.floor(inv[1] * (x + 0.5) + inv[3] * (y + 0.5) + inv[5]);
    if (sx < 0 || sy < 0 || sx >= sp.w || sy >= sp.h) continue;
    var ci = part.px[sy * sp.w + sx]; if (ci < 0) continue;
    var c = sp.colors[ci]; if (shade) c = shade(c, ci);
    var i = y * W + x; f.aid[i] = id; f.acol[i * 3] = c[0]; f.acol[i * 3 + 1] = c[1]; f.acol[i * 3 + 2] = c[2];
  }
}
// The base matrix for a character standing at (x, y) (its feet), squashed and leaning about the feet.
function baseM(sp, a) {
  var m = mT(Math.round(a.x) - sp.pivot[0], Math.round(a.y) - sp.pivot[1]);
  var loc = mMul(mR(a.lean || 0), mS((a.flip ? -1 : 1) * (a.sx || 1), a.sy || 1));
  return mMul(m, mAbout(loc, sp.pivot[0] + 0.5, sp.pivot[1] + 1));
}
function partM(sp, name, base, rot, dx, dy) {
  var p = sp.parts[name].pivot, m = base;
  if (dx || dy) m = mMul(m, mT(dx || 0, dy || 0));
  if (rot) m = mMul(m, mAbout(mR(rot), p[0] + 0.5, p[1] + 0.5));
  return m;
}

// ---- tiny font ------------------------------------------------------------------------------
var GLYPH = {
  '0': 'xxx|x.x|x.x|x.x|xxx', '1': '.x.|xx.|.x.|.x.|xxx', '2': 'xxx|..x|xxx|x..|xxx', '3': 'xxx|..x|.xx|..x|xxx',
  '4': 'x.x|x.x|xxx|..x|..x', '5': 'xxx|x..|xxx|..x|xxx', '6': 'xxx|x..|xxx|x.x|xxx', '7': 'xxx|..x|.x.|.x.|.x.',
  '8': 'xxx|x.x|xxx|x.x|xxx', '9': 'xxx|x.x|xxx|..x|xxx', '!': 'x|x|x|.|x', '+': '...|.x.|xxx|.x.|...'
};
function textMask(s) {  // returns { w, h:5, at(x,y) }
  var cols = [], w = 0;
  for (var i = 0; i < s.length; i++) { var g = GLYPH[s[i]].split('|'); cols.push({ g: g, x: w }); w += g[0].length + 1; }
  w -= 1;
  return { w: w, h: 5, at: function (x, y) { if (y < 0 || y > 4 || x < 0) return false; for (var i = 0; i < cols.length; i++) { var c = cols[i]; if (x >= c.x && x < c.x + c.g[0].length) return c.g[y][x - c.x] === 'x'; } return false; } };
}
// Draws text centred on cx, with its baseline row at y; scale in whole pixels; optional outline colour.
function drawText(f, s, cx, y, scale, col, outline, glow) {
  var m = textMask(s), x0 = Math.round(cx - m.w * scale / 2), y0 = Math.round(y - 5 * scale);
  function on(px, py) { return m.at(Math.floor(px / scale), Math.floor(py / scale)); }
  var tw = m.w * scale, th = 5 * scale;
  if (outline) for (var y1 = -1; y1 <= th; y1++) for (var x1 = -1; x1 <= tw; x1++) {
    if (x1 >= 0 && y1 >= 0 && x1 < tw && y1 < th && on(x1, y1)) continue;
    var near = false; for (var dy = -1; dy <= 1 && !near; dy++) for (var dx = -1; dx <= 1; dx++) { var X = x1 + dx, Y = y1 + dy; if (X >= 0 && Y >= 0 && X < tw && Y < th && on(X, Y)) { near = true; break; } }
    if (near) oset(f, x0 + x1, y0 + y1, outline, 0);
  }
  for (var yy = 0; yy < th; yy++) for (var xx = 0; xx < tw; xx++) if (on(xx, yy)) oset(f, x0 + xx, y0 + yy, typeof col === 'function' ? col(xx, yy, th) : col, glow || 0);
}

// ---- the fight: one loop every style plays ----------------------------------------------------
// Returns each fighter's pose at loop time t. k scales how far squash, stretch and anticipation go.
var KX = 138, MX = 100, SX = 206, BX = 242, BY = 104, RX = 119, CX = 78;
function posesAt(t, k) {
  var P = {}, s, u, v;
  // knight
  var kn = { x: KX, y: FLOOR, sx: 1, sy: 1, lean: 0, head: 0, arm: 0, weapon: 0, wind: 0, air: 0, spin: 0 };
  var br = Math.sin(t * Math.PI * 2 / 1.3); kn.head = br > 0.3 ? 1 : 0; kn.arm = br * 4;
  if (t >= 1.15 && t < 2.0) {  // an ordinary strike
    u = seg(1.15, 1.44, t); v = seg(1.44, 1.52, t); s = seg(1.62, 2.0, t);
    kn.x += -5 * k * easeOut(u) + (5 * k + 11) * easeOut(v) - 11 * sstep(0, 1, s);
    kn.arm = lerp(kn.arm, -75, easeOut(u)); kn.arm = lerp(kn.arm, 105, easeOut(v)); kn.arm = lerp(kn.arm, 0, sstep(0, 1, s));
    kn.lean = -7 * k * easeOut(u) * (1 - v) + 9 * k * v * (1 - s);
    kn.sx = 1 + 0.16 * k * v * (1 - s) - 0.07 * k * u * (1 - v); kn.sy = 1 - 0.10 * k * v * (1 - s) + 0.06 * k * u * (1 - v);
    kn.smear = v > 0 && t < 1.60 ? seg(1.44, 1.60, t) : -1;
  }
  if (t >= 4.0 && t < 4.4) { u = seg(4.0, 4.4, t); kn.x -= 6 * (1 - easeOut(u)); kn.lean = -10 * (1 - u); kn.hurt = 1 - u; }
  if (t >= 4.75 && t < 5.3) {  // winding up the heavy blow
    u = seg(4.75, 5.3, t); kn.wind = u; kn.sy = 1 - 0.18 * k * easeOut(u); kn.sx = 1 + 0.12 * k * easeOut(u); kn.arm = lerp(0, -125, easeOut(u)); kn.lean = -6 * u;
  }
  if (t >= 5.3 && t < 5.66) {  // the leap
    u = seg(5.3, 5.66, t); kn.x = lerp(KX, 224, u); kn.y = FLOOR - 4 * 44 * u * (1 - u) - 6 * u * (1 - u);
    kn.air = 1; kn.lean = lerp(-14, 24, u) * k; kn.sy = 1 + 0.16 * k * Math.sin(u * Math.PI); kn.sx = 1 - 0.08 * k * Math.sin(u * Math.PI);
    kn.arm = lerp(-125, 120, sstep(0.5, 0.8, u)); kn.smear = u > 0.5 && u < 0.92 ? seg(0.5, 0.92, u) : -1; kn.heavy = 1;
  }
  if (t >= 5.66 && t < 5.95) { u = seg(5.66, 5.95, t); kn.x = 224; kn.sy = 1 - 0.28 * k * (1 - easeOut(u)); kn.sx = 1 + 0.22 * k * (1 - easeOut(u)); kn.arm = 120; }
  if (t >= 5.95 && t < 6.75) {  // two hops back
    u = seg(5.95, 6.75, t); kn.x = lerp(224, KX, u); var hp = (u * 2) % 1; kn.y = FLOOR - 4 * 9 * hp * (1 - hp); kn.arm = lerp(120, 0, seg(0, 0.3, u));
    kn.sy = 1 + 0.1 * k * Math.sin(hp * Math.PI); kn.sx = 1 - 0.06 * k * Math.sin(hp * Math.PI);
  }
  if (t >= 6.9 && t < 7.35) { u = seg(6.9, 7.35, t); kn.y = FLOOR - 4 * 7 * u * (1 - u); kn.arm = -150 * Math.sin(u * Math.PI); kn.sy = 1 + 0.12 * k * Math.sin(u * Math.PI); }
  P.knight = kn;
  // mage
  var mg = { x: MX, y: FLOOR, sx: 1, sy: 1, lean: 0, head: 0, arm: 0, weapon: 0, charge: 0 };
  br = Math.sin(t * Math.PI * 2 / 1.5 + 1); mg.head = br > 0.3 ? 1 : 0; mg.arm = br * 3;
  if (t >= 2.1 && t < 3.3) {
    u = seg(2.1, 2.7, t); v = seg(2.7, 2.78, t); s = seg(2.9, 3.3, t);
    mg.charge = t < 2.7 ? u : 0; mg.y -= 4 * easeOut(u) * (1 - s); mg.arm = lerp(mg.arm, -55, easeOut(u)); mg.arm = lerp(mg.arm, 40, easeOut(v)); mg.arm = lerp(mg.arm, 0, s);
    mg.x += -3 * k * v * (1 - s); mg.lean = -5 * k * u * (1 - v) + 6 * k * v * (1 - s); mg.sy = 1 + 0.08 * k * u * (1 - v); mg.cast = v > 0 ? 1 - s : 0; mg.air = (1 - s) * u;
  }
  if (t >= 7.05 && t < 7.5) { u = seg(7.05, 7.5, t); mg.y = FLOOR - 4 * 6 * u * (1 - u); mg.arm = -120 * Math.sin(u * Math.PI); mg.sy = 1 + 0.12 * k * Math.sin(u * Math.PI); }
  P.mage = mg;
  // slime
  var sl = { x: SX, y: FLOOR, sx: 1, sy: 1, lean: 0, alive: t < 2.95 || t >= 7.4, flash: 0 };
  var q = Math.sin(t * Math.PI * 2 / 0.9); sl.sy = 1 + 0.07 * k * q; sl.sx = 1 - 0.06 * k * q;
  if (t >= 1.5 && t < 1.95) { u = seg(1.5, 1.95, t); sl.x += 6 * (1 - easeOut(u)); sl.sx = 1 - 0.25 * k * (1 - u); sl.sy = 1 + 0.22 * k * (1 - u); sl.flash = t < 1.6 ? 1 : 0; }
  if (t >= 7.4) {
    u = seg(7.4, 8.5, t); var hop = (u * 3) % 1; if (u >= 1) hop = 0;
    sl.x = lerp(336, SX, u); sl.y = FLOOR - 4 * 12 * hop * (1 - hop); sl.sy = 1 + 0.25 * k * Math.sin(hop * Math.PI) - (hop < 0.12 ? 0.2 * k : 0); sl.sx = 2 - sl.sy; if (u >= 1) { sl.sy = 1 + 0.07 * k * q; sl.sx = 1 - 0.06 * k * q; }
  }
  P.slime = sl;
  // bat
  var bt = { x: BX, y: BY + Math.round(Math.sin(t * 2.6) * 3), sx: 1, sy: 1, lean: 0, alive: t < 5.56 || t >= 7.6, wing: Math.sin(t * Math.PI * 2 * 5) * 38, flash: 0 };
  if (t >= 3.45 && t < 4.6) {
    if (t < 4.0) { u = easeIn(seg(3.45, 4.0, t)); bt.x = lerp(BX, KX + 14, u); bt.y = lerp(bt.y, FLOOR - 14, u) - 14 * Math.sin(seg(3.45, 4.0, t) * Math.PI) * (1 - u); bt.lean = -25 * u; }
    else { u = easeOut(seg(4.0, 4.6, t)); bt.x = lerp(KX + 14, BX, u); bt.y = lerp(FLOOR - 14, bt.y, u); bt.lean = 15 * (1 - u); }
    bt.flip = t < 4.0;
  } else bt.flip = true;
  if (t >= 7.6) { u = easeOut(seg(7.6, 8.6, t)); bt.x = lerp(350, BX, u); bt.y = lerp(50, bt.y, u); }
  if (t >= 5.3 && t < 5.56) bt.lean = 0;
  P.bat = bt;
  // rogue and cleric: only the styles that show a party of four draw them
  var rg = { x: RX, y: FLOOR, sx: 1, sy: 1, lean: 0, head: Math.sin(t * Math.PI * 2 / 1.1 + 2) > 0.3 ? 1 : 0, arm: Math.sin(t * 5.2) * 5, weapon: 0 };
  if (t >= 0.36 && t < 1.08) {
    u = seg(0.36, 0.5, t); v = seg(0.5, 0.62, t); s = seg(0.72, 1.08, t);
    rg.x = RX - 4 * easeOut(u) * (1 - v) + (SX - 16 - RX) * easeOut(v) * (1 - s); rg.y = FLOOR - 4 * 10 * s * (1 - s);
    rg.sy = 1 - 0.15 * k * u * (1 - v) + 0.06 * v * (1 - s); rg.sx = 1 + 0.1 * k * u * (1 - v) + 0.2 * k * v * (1 - seg(0.62, 0.72, t));
    rg.lean = 16 * v * (1 - s); rg.arm = lerp(lerp(rg.arm, -70, u), 110, easeOut(v)) * (1 - s); rg.dash = v > 0 && t < 0.7 ? 1 : 0; rg.smear = v > 0.4 && t < 0.72 ? seg(0.56, 0.72, t) : -1;
  }
  if (t >= 7.2 && t < 7.6) { u = seg(7.2, 7.6, t); rg.y = FLOOR - 4 * 8 * u * (1 - u); rg.arm = -140 * Math.sin(u * Math.PI); }
  P.rogue = rg;
  var cl = { x: CX, y: FLOOR, sx: 1, sy: 1, lean: 0, head: Math.sin(t * Math.PI * 2 / 1.7 + 3) > 0.3 ? 1 : 0, arm: Math.sin(t * 3.7 + 1) * 3, weapon: 0, pray: 0 };
  if (t >= 4.2 && t < 5.2) { u = seg(4.2, 4.6, t); s = seg(4.8, 5.2, t); cl.pray = easeOut(u) * (1 - s); cl.arm = lerp(cl.arm, -60, cl.pray); cl.y -= 3 * cl.pray; cl.sy = 1 + 0.06 * k * cl.pray; }
  if (t >= 7.3 && t < 7.7) { u = seg(7.3, 7.7, t); cl.y = FLOOR - 4 * 5 * u * (1 - u); cl.arm = -110 * Math.sin(u * Math.PI); }
  P.cleric = cl;
  // the mage's bolt
  if (t >= 2.7 && t < 2.95) { u = seg(2.7, 2.95, t); P.bolt = { x: lerp(MX + 16, SX - 4, u), y: lerp(FLOOR - 26, FLOOR - 9, u * u), u: u }; }
  return P;
}
var EVENTS = [
  { t: 0.62, kind: 'hit', who: 'slime', dmg: 8, by: 'rogue', p4: true },
  { t: 4.6, kind: 'heal', who: 'knight', dmg: 12, p4: true },
  { t: 7.2, kind: 'cheer', who: 'rogue', p4: true }, { t: 7.3, kind: 'cheer', who: 'cleric', p4: true },
  { t: 1.50, kind: 'hit', who: 'slime', dmg: 14 },
  { t: 2.70, kind: 'cast' },
  { t: 2.95, kind: 'hit', who: 'slime', dmg: 22, magic: true },
  { t: 2.95, kind: 'death', who: 'slime' },
  { t: 4.00, kind: 'hit', who: 'knight', dmg: 9, hero: true },
  { t: 5.56, kind: 'hit', who: 'bat', dmg: 38, crit: true },
  { t: 5.56, kind: 'death', who: 'bat' },
  { t: 5.66, kind: 'land' },
  { t: 6.9, kind: 'cheer', who: 'knight' }, { t: 7.05, kind: 'cheer', who: 'mage' }
];

// ---- world: particles, numbers, lights -------------------------------------------------------
function makeWorld(style) {
  var w = { style: style, t: 0, time: 0, parts: [], pops: [], lights: [], shake: 0, flash: 0, freeze: 0, rng: makeRng(7), frame: makeFrame(), stuck: [] };
  if (style.init) style.init(w);
  return w;
}
function spawn(w, p) { p.age = 0; if (w.parts.length < 900) w.parts.push(p); return p; }
function stepWorld(w, dt) {
  if (w.freeze > 0) { w.freeze -= dt; return; }
  var t0 = w.t, t1 = w.t + dt, wrapped = false;
  if (t1 >= LOOP) { t1 -= LOOP; wrapped = true; }
  w.time += dt;
  for (var i = 0; i < EVENTS.length; i++) { var e = EVENTS[i]; if (e.p4 && !w.style.party4) continue; if ((!wrapped && e.t > t0 && e.t <= t1) || (wrapped && (e.t > t0 || e.t <= t1))) w.style.on(w, e, posesAt(e.t, w.style.k)); }
  w.t = t1;
  w.shake = Math.max(0, w.shake - dt * 14); w.flash = Math.max(0, w.flash - dt * 6);
  var P = posesAt(w.t, w.style.k); w.poses = P;
  if (w.style.tick) w.style.tick(w, P, dt);
  for (i = w.parts.length - 1; i >= 0; i--) {
    var p = w.parts[i]; p.age += dt;
    if (p.age >= p.life) { w.parts.splice(i, 1); continue; }
    if (p.home && p.age > p.home.after) {  // flies to a target (coins, wisps)
      var hx = p.home.x() - p.x, hy = p.home.y() - p.y, d = Math.sqrt(hx * hx + hy * hy) || 1, sp = p.home.speed * (0.4 + (p.age - p.home.after) * 3);
      if (d < 5) { if (p.home.done) p.home.done(w, p); w.parts.splice(i, 1); continue; }
      p.vx = lerp(p.vx, hx / d * sp, 0.25); p.vy = lerp(p.vy, hy / d * sp, 0.25); p.x += p.vx * dt; p.y += p.vy * dt; continue;
    }
    if (p.stuck) continue;
    p.vy += (p.g || 0) * dt; if (p.drag) { var k = Math.pow(p.drag, dt * 60); p.vx *= k; p.vy *= k; }
    p.x += p.vx * dt; p.y += p.vy * dt;
    if (p.floor && p.y >= FLOOR - (p.r || 0) && p.vy > 0) {
      if (p.floor === 'stick') { p.y = FLOOR - 1; p.stuck = true; }
      else { p.y = FLOOR - (p.r || 0); p.vy *= -p.floor; p.vx *= 0.7; if (Math.abs(p.vy) < 14) { p.vy = 0; p.g = 0; p.vx = 0; } }
    }
  }
  for (i = w.pops.length - 1; i >= 0; i--) { w.pops[i].age += dt; if (w.pops[i].age >= w.pops[i].life) w.pops.splice(i, 1); }
  for (i = w.lights.length - 1; i >= 0; i--) { w.lights[i].age += dt; if (w.lights[i].age >= w.lights[i].life) w.lights.splice(i, 1); }
}
function pop(w, x, y, text, o) { o = o || {}; o.x = x; o.y = y; o.text = text; o.age = 0; o.life = o.life || 0.9; w.pops.push(o); }
function flashLight(w, x, y, r, col, life) { w.lights.push({ x: x, y: y, r: r, col: col, age: 0, life: life }); }

// ---- light, bloom, output -----------------------------------------------------------------------
// lights: [{ x, y, r, col, k }]. opt: { ambient, earth (how much light earth takes), bands, dither, heroFloor }
function composite(w, lights, opt) {
  var f = w.frame, n = W * H, out = f.out, col = f.col, i, j, L = lights.length;
  var sh = w.shake > 0.05 ? Math.round((hash2((w.time * 60) | 0, 3) - 0.5) * 2 * w.shake) : 0, sv = w.shake > 0.05 ? Math.round((hash2((w.time * 60) | 0, 9) - 0.5) * 2 * w.shake) : 0;
  for (var y = 0; y < H; y++) for (var x = 0; x < W; x++) {
    i = y * W + x; var i3 = i * 3;
    var lr = 0, lg = 0, lb = 0;
    for (j = 0; j < L; j++) {
      var l = lights[j], dx = x - l.x, dy = (y - l.y) * (l.squash || 1), d2 = dx * dx + dy * dy, r2 = l.r * l.r;
      if (d2 >= r2) continue;
      var a = 1 - Math.sqrt(d2) / l.r; a = a * a * (3 - 2 * a) * (l.k === undefined ? 1 : l.k);
      if (opt.bands) { var b = a * opt.bands; a = (Math.floor(b) + (opt.dither && (b - Math.floor(b)) > bayer(x, y) ? 1 : 0)) / opt.bands; }
      if (opt.max) { if (l.col[0] * a > lr) lr = l.col[0] * a; if (l.col[1] * a > lg) lg = l.col[1] * a; if (l.col[2] * a > lb) lb = l.col[2] * a; }
      else { lr += l.col[0] * a; lg += l.col[1] * a; lb += l.col[2] * a; }
    }
    var isA = f.aid[i] > 0, r, g, bb;
    if (isA) {
      var fl = opt.heroFloor || 0; r = f.acol[i3]; g = f.acol[i3 + 1]; bb = f.acol[i3 + 2];
      var ar = Math.max(fl, opt.ambient[0] + lr), ag = Math.max(fl, opt.ambient[1] + lg), ab = Math.max(fl, opt.ambient[2] + lb);
      r *= Math.min(ar, 1.25); g *= Math.min(ag, 1.25); bb *= Math.min(ab, 1.25);
    } else {
      var e = f.solid[i] ? opt.earth : 1;
      r = col[i3] * (opt.ambient[0] + lr * e); g = col[i3 + 1] * (opt.ambient[1] + lg * e); bb = col[i3 + 2] * (opt.ambient[2] + lb * e);
      if (opt.haze) { r += opt.haze[0] * lr; g += opt.haze[1] * lg; bb += opt.haze[2] * lb; }
    }
    if (f.oa[i]) { r = f.over[i3]; g = f.over[i3 + 1]; bb = f.over[i3 + 2]; }
    out[i3] = r; out[i3 + 1] = g; out[i3 + 2] = bb;
  }
  // bloom: blur what glows, add it back
  if (opt.bloom) {
    blur(f.emit, f.tmp, f.tmp2, opt.bloomR || 3); blur(f.tmp2, f.tmp, f.tmp2, opt.bloomR || 3);
    for (i = 0; i < n * 3; i++) out[i] += f.tmp2[i] * opt.bloom;
    if (opt.bloomWide) { blur(f.tmp2, f.tmp, f.tmp2, 9); for (i = 0; i < n * 3; i++) out[i] += f.tmp2[i] * opt.bloomWide; }
  }
  if (w.flash > 0.01) for (i = 0; i < n * 3; i++) out[i] += w.flash * 0.5;
  if (opt.post) opt.post(out, w);
  if (sh || sv) { f.tmp.set(out); for (y = 0; y < H; y++) for (x = 0; x < W; x++) { var X = clamp(x + sh, 0, W - 1), Y = clamp(y + sv, 0, H - 1); i = (y * W + x) * 3; j = (Y * W + X) * 3; out[i] = f.tmp[j]; out[i + 1] = f.tmp[j + 1]; out[i + 2] = f.tmp[j + 2]; } }
  return out;
}
function blur(src, tmp, dst, r) {  // separable box blur
  var x, y, c, s, i, win = 2 * r + 1;
  for (y = 0; y < H; y++) for (c = 0; c < 3; c++) {
    s = 0; for (x = -r; x <= r; x++) s += src[(y * W + clamp(x, 0, W - 1)) * 3 + c];
    for (x = 0; x < W; x++) { tmp[(y * W + x) * 3 + c] = s / win; s += src[(y * W + clamp(x + r + 1, 0, W - 1)) * 3 + c] - src[(y * W + clamp(x - r, 0, W - 1)) * 3 + c]; }
  }
  for (x = 0; x < W; x++) for (c = 0; c < 3; c++) {
    s = 0; for (y = -r; y <= r; y++) s += tmp[(clamp(y, 0, H - 1) * W + x) * 3 + c];
    for (y = 0; y < H; y++) { dst[(y * W + x) * 3 + c] = s / win; s += tmp[(clamp(y + r + 1, 0, H - 1) * W + x) * 3 + c] - tmp[(clamp(y - r, 0, H - 1) * W + x) * 3 + c]; }
  }
}
function toBytes(out, bytes) { for (var i = 0, j = 0; i < W * H * 3; i += 3, j += 4) { bytes[j] = clamp(out[i] * 255, 0, 255); bytes[j + 1] = clamp(out[i + 1] * 255, 0, 255); bytes[j + 2] = clamp(out[i + 2] * 255, 0, 255); bytes[j + 3] = 255; } }
function renderWorld(w) { clearFrame(w.frame); return w.style.draw(w, w.poses || posesAt(w.t, w.style.k)); }

// A sword-arc: a crescent swept about (cx, cy), from angle a0 to a1 (degrees, 0 = up, clockwise).
function arcPoints(cx, cy, r0, r1, a0, a1, fn) {
  var R = Math.ceil(r1) + 1;
  for (var y = -R; y <= R; y++) for (var x = -R; x <= R; x++) {
    var d = Math.sqrt(x * x + y * y); if (d < r0 || d > r1) continue;
    var a = Math.atan2(x, -y) * 180 / Math.PI; while (a < a0 - 0.01) a += 360; if (a > a1) continue;
    fn(cx + x, cy + y, (a - a0) / (a1 - a0), (d - r0) / (r1 - r0));
  }
}
var STYLES = {};

var GAME_PAL = {}, EN = {};
(function(){var p={"0":["be4a2f","brick"],"1":["d77643","copper"],"2":["ead4aa","sand"],"3":["e4a672","tan"],"4":["b86f50","clay"],"5":["733e39","umber"],"6":["3e2731","dark_brown"],"7":["a22633","crimson"],"8":["e43b44","red"],"9":["f77622","orange"],"a":["feae34","amber"],"b":["fee761","yellow"],"c":["63c74d","green"],"d":["3e8948","forest"],"e":["265c42","pine"],"f":["193c3e","deep_teal"],"g":["124e89","navy"],"h":["0099db","blue"],"i":["2ce8f5","cyan"],"j":["ffffff","white"],"k":["c0cbdc","silver"],"l":["8b9bb4","steel"],"m":["5a6988","slate"],"n":["3a4466","dusk"],"o":["262b44","night"],"p":["181425","ink"],"q":["ff0044","magenta"],"r":["68386c","plum"],"s":["b55088","orchid"],"t":["f6757a","pink"],"u":["e8b796","peach"],"v":["c28569","tawny"]};for(var k in p){GAME_PAL[k]=hex(p[k][0]);EN[p[k][1]]=hex(p[k][0]);}})();
var GAME_PX = {};

// ---- shared character drawing (every style keeps the game's parts rig) -------------------------
function drawHero(f, sp, a, id, shade, tip) {
  var base = baseM(sp, a);
  blitPart(f, sp, 'cape', base, id, shade);
  blitPart(f, sp, 'body', base, id, shade);
  blitPart(f, sp, 'head', partM(sp, 'head', base, a.headRot || 0, 0, a.head || 0), id, shade);
  var am = partM(sp, 'arm', base, a.arm || 0, 0, a.head || 0);
  var wm = partM(sp, 'weapon', am, a.weapon || 0);
  blitPart(f, sp, 'weapon', wm, id, shade);
  blitPart(f, sp, 'arm', am, id, shade);
  var sh = sp.parts.arm.pivot;
  a._shoulder = mApply(mMul(base, mT(0, a.head || 0)), sh[0] + 0.5, sh[1] + 0.5);
  if (tip) a._tip = mApply(wm, tip[0] + 0.5, tip[1] + 0.5);
  a._mid = mApply(base, sp.pivot[0] + 0.5, sp.pivot[1] - 11);
}
function drawSlime(f, sp, a, id, shade, blink) {
  var base = baseM(sp, a); blitPart(f, sp, 'body', base, id, shade); if (!blink) blitPart(f, sp, 'eyes', base, id, shade);
  a._mid = mApply(base, sp.pivot[0] + 0.5, sp.pivot[1] - 6);
}
function drawBat(f, sp, a, id, shade) {
  var base = baseM(sp, a);
  blitPart(f, sp, 'wing_back', partM(sp, 'wing_back', base, -a.wing), id, shade);
  blitPart(f, sp, 'body', base, id, shade);
  blitPart(f, sp, 'wing', partM(sp, 'wing', base, a.wing), id, shade);
  a._mid = mApply(base, sp.pivot[0] + 0.5, sp.pivot[1] - 12);
}
function groundShadow(f, x, y, w, c, k) {  // a flat shadow on the floor; shrinks as the thing leaves it
  var up = clamp((FLOOR - y) / 60, 0, 1), hw = Math.round(w * (1 - up * 0.6));
  for (var i = -hw; i <= hw; i++) { var X = Math.round(x) + i; if (X < 0 || X >= W) continue; var n = (FLOOR * W + X) * 3; f.col[n] = lerp(f.col[n], c[0], k); f.col[n + 1] = lerp(f.col[n + 1], c[1], k); f.col[n + 2] = lerp(f.col[n + 2], c[2], k); if (Math.abs(i) < hw - 1) { n += W * 3; f.col[n] = lerp(f.col[n], c[0], k * 0.6); f.col[n + 1] = lerp(f.col[n + 1], c[1], k * 0.6); f.col[n + 2] = lerp(f.col[n + 2], c[2], k * 0.6); } }
}
function ramp(r, u) { return r[Math.min(r.length - 1, Math.floor(u * r.length))]; }
function ceilA(x) {  // the cave's ceiling line, shared by the two earthy styles
  var b = x < 34 ? 58 : x < 86 ? 40 : x < 150 ? 31 : x < 196 ? 38 : x < 262 ? 27 : 46;
  return b + Math.round((hash2(x >> 1, 5) - 0.5) * 3) + (hash2(x >> 3, 9) < 0.3 ? 1 : 0);
}

// =================================================================================================
// A. EMBERLIGHT: today's sprites and palette; what changes is light, glow and how effects behave.
// =================================================================================================
(function () {
  var S = { name: 'Emberlight', k: 1 }, sp = {}, C = EN;
  S.init = function (w) {
    for (var n in GAME_PX) sp[n] = parsePx(GAME_PX[n], GAME_PAL);
    w.motes = []; for (var i = 0; i < 26; i++) w.motes.push({ x: w.rng() * W, y: 40 + w.rng() * 95, p: w.rng() * 6, s: 2 + w.rng() * 4 });
    // the scene never changes, so the cave is painted once
    var bg = w.bg = { col: new Float32Array(W * H * 3), solid: new Uint8Array(W * H) };
    for (var y = 0; y < H; y++) for (var x = 0; x < W; x++) {
      var cy = ceilA(x), c, sol = 0, h = hash2(x, y);
      if (y >= FLOOR) {
        sol = 1; c = C.umber;
        if (y === FLOOR) c = C.tan; else if (y === FLOOR + 1) c = h < 0.8 ? C.clay : C.umber; else if (y === FLOOR + 2 && h < 0.35) c = C.clay;
        else if (h < 0.035) c = C.clay; else if (h < 0.08 || hash2(x >> 2, y >> 1) < 0.1) c = C.dark_brown;
        if (y > FLOOR + 22) c = mix(c, C.ink, clamp((y - FLOOR - 22) / 16, 0, 0.8));
      } else if (y < cy) {
        sol = 1; c = C.umber;
        if (y >= cy - 1) c = C.dark_brown; else if (y >= cy - 3 && h < 0.5) c = C.dark_brown; else if (h < 0.03) c = C.clay; else if (hash2(x >> 2, y >> 1) < 0.1) c = C.dark_brown;
        if (y < 16) c = mix(c, C.ink, clamp((16 - y) / 16, 0, 0.8));
      } else {
        c = hash2(x >> 2, y >> 2) < 0.14 ? mix(C.dark_brown, C.ink, 0.35) : C.dark_brown;
        if (y < cy + 5) c = mix(c, C.ink, 0.5 * (1 - (y - cy) / 5));     // shade under the ceiling
        if (h < 0.012) c = mix(C.dark_brown, C.umber, 0.5);
      }
      var i3 = (y * W + x) * 3; bg.col[i3] = c[0]; bg.col[i3 + 1] = c[1]; bg.col[i3 + 2] = c[2]; bg.solid[y * W + x] = sol;
    }
    var drip = [[48, 9], [112, 13], [121, 7], [176, 8], [228, 15], [238, 8], [290, 10]];
    for (i = 0; i < drip.length; i++) for (var j = 0; j < drip[i][1]; j++) { var hw = Math.round((1 - j / drip[i][1]) * 2.2), yy = ceilA(drip[i][0]) + j; for (x = -hw; x <= hw; x++) { c = x < 0 ? C.umber : C.dark_brown; if (x === -hw && hw > 0) c = C.clay; i3 = (yy * W + drip[i][0] + x) * 3; bg.col[i3] = c[0]; bg.col[i3 + 1] = c[1]; bg.col[i3 + 2] = c[2]; bg.solid[yy * W + drip[i][0] + x] = 1; } }
    stamp(bg, sp.torch, 'bracket', 54, 92); stamp(bg, sp.torch, 'bracket', 258, 88); stamp(bg, sp.mushroom, 'red', 22, FLOOR - 16); stamp(bg, sp.mushroom, 'brown', 280, FLOOR - 16);
  };
  function stamp(bg, s, part, ox, oy) { var p = s.parts[part].px; for (var y = 0; y < s.h; y++) for (var x = 0; x < s.w; x++) { var ci = p[y * s.w + x]; if (ci < 0) continue; var c = s.colors[ci], i3 = ((oy + y) * W + ox + x) * 3; bg.col[i3] = c[0]; bg.col[i3 + 1] = c[1]; bg.col[i3 + 2] = c[2]; } }

  var SPARK = [C.white, C.yellow, C.amber, C.orange, C.crimson], ARC = [C.cyan, C.cyan, C.blue, C.navy];
  S.on = function (w, e, P) {
    var r = w.rng, i, a, v, T = P[e.who], x, y;
    if (e.kind === 'hit') {
      x = T.x; y = T.y - (e.who === 'bat' ? 12 : e.who === 'slime' ? 7 : 16);
      var cols = e.magic ? ARC : SPARK;
      for (i = 0; i < (e.crit ? 26 : 12); i++) { a = -Math.PI * (0.1 + r() * 0.8) + (e.hero ? Math.PI * 0.3 : 0); v = 60 + r() * (e.crit ? 170 : 110); spawn(w, { x: x, y: y, vx: Math.cos(a) * v * (e.hero ? -1 : 1) + (e.hero ? 0 : 30), vy: Math.sin(a) * v, g: 420, floor: 0.45, life: 0.35 + r() * 0.6, ramp: cols, glow: 1.3, size: 1 }); }
      flashLight(w, x, y, e.crit ? 90 : e.magic ? 80 : 46, e.magic ? [0.3, 0.9, 1.1] : [1.2, 0.9, 0.5], e.crit ? 0.3 : 0.18);
      pop(w, x, y - 10, e.dmg + (e.crit ? '!' : ''), { col: e.hero ? C.red : e.crit ? C.amber : C.white, scale: e.crit ? 3 : 2 });
      if (e.magic) for (i = 0; i < 20; i++) { a = i / 20 * Math.PI * 2; spawn(w, { x: x, y: y, vx: Math.cos(a) * 95, vy: Math.sin(a) * 40, drag: 0.9, life: 0.4, ramp: ARC, glow: 1, size: 1 }); }
      if (e.crit) { w.shake = 5; w.flash = 0.5; w.freeze = 0.07; }
    } else if (e.kind === 'death') {
      x = T.x; y = T.y - (e.who === 'bat' ? 12 : 6);
      var body = e.who === 'slime' ? [C.green, C.green, C.yellow, C.forest] : [C.slate, C.plum, C.plum, C.dusk];
      for (i = 0; i < 46; i++) { a = -Math.PI * r(); v = 30 + r() * 150; spawn(w, { x: x + (r() - 0.5) * 10, y: y + (r() - 0.5) * 6, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 30, g: 480, floor: 'stick', life: 2.4 + r() * 2.2, col: body[(r() * 4) | 0], size: r() < 0.25 ? 2 : 1, blink: 0.35 }); }
      for (i = 0; i < 5; i++) spawn(w, { kind: 'coin', x: x, y: y, vx: (r() - 0.5) * 120, vy: -120 - r() * 90, g: 520, floor: 0.5, r: 2, life: 3, home: { after: 0.75 + i * 0.07, x: function () { return w.poses.knight.x; }, y: function () { return w.poses.knight.y - 14; }, speed: 150, done: function (w2, p) { for (var q = 0; q < 4; q++) spawn(w2, { x: p.x, y: p.y, vx: (w2.rng() - 0.5) * 60, vy: -30 - w2.rng() * 40, g: 200, life: 0.25, ramp: [C.white, C.yellow, C.amber], glow: 1, size: 1 }); } } });
    } else if (e.kind === 'land') {
      for (i = 0; i < 16; i++) { var d = i < 8 ? -1 : 1; spawn(w, { x: P.knight.x + d * 4, y: FLOOR - 1, vx: d * (30 + r() * 80), vy: -r() * 34, drag: 0.9, g: 60, life: 0.3 + r() * 0.35, ramp: [C.sand, C.tan, C.clay], size: r() < 0.4 ? 2 : 1, shrink: true }); }
      w.shake = Math.max(w.shake, 2.5);
    } else if (e.kind === 'cast') {
      flashLight(w, MX + 16, FLOOR - 26, 50, [0.3, 0.9, 1.1], 0.15);
    }
  };
  S.tick = function (w, P, dt) {
    var r = w.rng;
    var tx = r() < 0.5 ? 61 : 265; if (r() < dt * 9) spawn(w, { x: tx + r() * 3, y: tx === 61 ? 95 : 91, vx: (r() - 0.5) * 12, vy: -18 - r() * 22, g: -10, life: 0.8 + r() * 0.9, ramp: [C.yellow, C.amber, C.orange, C.crimson], glow: 1, size: 1 });
    if (P.mage.charge > 0 && r() < dt * 50) { var a = r() * 6.28, d = 14 + r() * 8; spawn(w, { x: MX + 9 + Math.cos(a) * d, y: FLOOR - 32 + Math.sin(a) * d, vx: -Math.cos(a) * d * 3.2, vy: -Math.sin(a) * d * 3.2, life: 0.28, ramp: [C.navy, C.blue, C.cyan, C.white], glow: 0.9, size: 1 }); }
    if (P.bolt) for (var i = 0; i < 3; i++) spawn(w, { x: P.bolt.x - r() * 5, y: P.bolt.y + (r() - 0.5) * 4, vx: -30 - r() * 40, vy: (r() - 0.5) * 40, g: 60, life: 0.2 + r() * 0.3, ramp: [C.white, C.cyan, C.blue, C.navy], glow: 1.1, size: 1 });
    if (P.knight.wind > 0.2 && r() < dt * 40) spawn(w, { x: P.knight.x + (r() - 0.5) * 22, y: FLOOR - 1, vx: 0, vy: -40 - r() * 50, life: 0.35, ramp: [C.yellow, C.amber, C.orange], glow: 0.9, size: 1 });
  };
  S.draw = function (w, P) {
    var f = w.frame, t = w.t, i, p;
    f.col.set(w.bg.col); f.solid.set(w.bg.solid);
    // torch flame, unlit and glowing
    var fr = sp.torch.parts['flame_' + (((w.time * 9) | 0) % 4)].px;
    for (var y = 0; y < 16; y++) for (var x = 0; x < 16; x++) { var ci = fr[y * 16 + x]; if (ci >= 0) oset(f, 54 + x, 92 + y, sp.torch.colors[ci], 1.5); }
    for (y = 0; y < 16; y++) for (x = 0; x < 16; x++) { ci = sp.torch.parts['flame_' + (((w.time * 9 + 2) | 0) % 4)].px[y * 16 + x]; if (ci >= 0) oset(f, 258 + x, 88 + y, sp.torch.colors[ci], 1.5); }
    // characters
    var wp = 0.5 + 0.5 * Math.sin(w.time * 38);
    function shadeFor(a) { return function (c) { if (a.flash) return C.white; if (a.hurt) return mix(c, C.red, a.hurt * 0.7); if (a.wind) return mix(c, C.yellow, a.wind * (0.25 + 0.35 * wp)); return c; }; }
    groundShadow(f, P.mage.x, P.mage.y, 8, C.ink, 0.5); groundShadow(f, P.knight.x, P.knight.y, 9, C.ink, 0.5);
    if (P.slime.alive) { groundShadow(f, P.slime.x, P.slime.y, 9, C.ink, 0.5); P.slime.flip = true; drawSlime(f, sp.slime, P.slime, 3, shadeFor(P.slime), ((w.time * 10) | 0) % 37 === 0); }
    if (P.bat.alive) { groundShadow(f, P.bat.x, P.bat.y, 6, C.ink, 0.35); drawBat(f, sp.cave_bat, P.bat, 4, shadeFor(P.bat)); }
    drawHero(f, sp.mage, P.mage, 2, shadeFor(P.mage), [21, 3]);
    drawHero(f, sp.knight, P.knight, 1, shadeFor(P.knight), [23, 3]);
    // rim: an outline pixel that faces the torch takes a little of its colour
    var lights = [{ x: 62, y: 98, r: 84 + Math.sin(w.time * 13) * 2 + Math.sin(w.time * 31) * 1.5, col: [1.15, 0.66, 0.30], squash: 1.15 },
      { x: (P.knight.x + MX) / 2 + 6, y: FLOOR - 18, r: 76, col: [0.5, 0.47, 0.5], squash: 1.3 },
      { x: 266, y: 94, r: 74 + Math.sin(w.time * 11 + 2) * 2 + Math.sin(w.time * 27) * 1.5, col: [1.05, 0.6, 0.27], squash: 1.15 }];
    if (P.mage.charge > 0) lights.push({ x: P.mage._tip[0], y: P.mage._tip[1], r: 22 + 26 * P.mage.charge, col: [0.2, 0.75, 0.95], k: P.mage.charge });
    if (P.bolt) lights.push({ x: P.bolt.x, y: P.bolt.y, r: 62, col: [0.3, 0.95, 1.15] });
    if (P.knight.wind) lights.push({ x: P.knight.x, y: P.knight.y - 14, r: 20 + 30 * P.knight.wind, col: [1.0, 0.75, 0.25], k: P.knight.wind });
    for (i = 0; i < w.lights.length; i++) { var l = w.lights[i], u = 1 - l.age / l.life; lights.push({ x: l.x, y: l.y, r: l.r * (0.6 + 0.4 * u), col: l.col, k: u }); }
    rimLight(f, lights, C.ink);
    // sword arc
    drawSmear(f, P.knight, [C.white, C.white, C.silver, C.steel], 1.2);
    // the bolt
    if (P.bolt) { odisc(f, P.bolt.x, P.bolt.y, 2, C.cyan, 1.6); oset(f, P.bolt.x, P.bolt.y, C.white, 2); oset(f, P.bolt.x + 1, P.bolt.y, C.white, 2); }
    if (P.mage.charge > 0) { odisc(f, P.mage._tip[0], P.mage._tip[1], 1 + P.mage.charge * 1.6, C.cyan, 1 + P.mage.charge); oset(f, P.mage._tip[0], P.mage._tip[1], C.white, 1.5); }
    // dust in the light
    for (i = 0; i < w.motes.length; i++) { var m = w.motes[i], mx = (m.x + w.time * m.s + Math.sin(w.time * 0.7 + m.p) * 6) % W, my = m.y + Math.sin(w.time * 0.5 + m.p) * 5; if (!f.solid[((my | 0) * W + (mx | 0))]) { var q = ((my | 0) * W + (mx | 0)) * 3; f.col[q] += 0.22; f.col[q + 1] += 0.17; f.col[q + 2] += 0.12; } }
    drawParticlesA(f, w); drawPopsA(f, w, C.ink);
    return composite(w, lights, { ambient: [0.27, 0.23, 0.37], earth: 0.6, heroFloor: 0.78, bloom: 0.55, bloomR: 2, bloomWide: 0.5, haze: [0.035, 0.02, 0.01] });
  };
  STYLES.A = S;
})();

function rimLight(f, lights, inkCol) {
  for (var y = 1; y < H - 1; y++) for (var x = 1; x < W - 1; x++) {
    var i = y * W + x; if (!f.aid[i]) continue; var i3 = i * 3;
    if (Math.abs(f.acol[i3] - inkCol[0]) > 0.02 || Math.abs(f.acol[i3 + 2] - inkCol[2]) > 0.02) continue;
    var best = 0, bc = null;
    for (var j = 0; j < lights.length; j++) {
      var l = lights[j]; if (j === 1) continue;
      var dx = l.x - x, dy = l.y - y, d = Math.sqrt(dx * dx + dy * dy); if (d > l.r * 1.25) continue;
      var sx = dx > 3 ? 1 : dx < -3 ? -1 : 0, sy = dy > 3 ? 1 : dy < -3 ? -1 : 0;
      if ((sx && !f.aid[i + sx]) || (sy && !f.aid[i + sy * W])) { var s = (1 - d / (l.r * 1.25)) * (l.k === undefined ? 1 : l.k); if (s > best) { best = s; bc = l.col; } }
    }
    if (bc) { var k = Math.min(0.85, best * 1.3); f.acol[i3] = lerp(f.acol[i3], bc[0] * 0.75, k); f.acol[i3 + 1] = lerp(f.acol[i3 + 1], bc[1] * 0.75, k); f.acol[i3 + 2] = lerp(f.acol[i3 + 2], bc[2] * 0.75, k); }
  }
}
function drawSmear(f, kn, cols, glow, wide) {
  if (!(kn.smear >= 0)) return;
  var from = kn.heavy ? -125 : -75, to = kn.heavy ? 120 : 105, s = kn.smear;
  var a1 = lerp(from, to, clamp(s * 2.2, 0, 1)), a0 = lerp(from, to, clamp(s * 1.7 - 0.55, 0, 1));
  if (a1 - a0 < 2) return;
  var r1 = kn.heavy ? 24 : 21, r0 = r1 - (wide || 3) - (kn.heavy ? 2 : 0);
  arcPoints(Math.round(kn._shoulder[0]), Math.round(kn._shoulder[1]), r0, r1, a0, a1, function (x, y, u, v) {
    if (v < (1 - u) * 0.85) return;   // tapers to a point at the tail
    oset(f, x, y, ramp(cols, (1 - u) * 0.999), glow * (0.4 + u));
  });
}
function drawParticlesA(f, w) {
  for (var i = 0; i < w.parts.length; i++) {
    var p = w.parts[i], u = p.age / p.life;
    if (p.kind === 'coin') { var ph = ((p.age * 9) | 0) % 4; orect(f, p.x - (ph === 1 || ph === 3 ? 0 : 1), p.y - 1, ph === 1 || ph === 3 ? 1 : 3, 3, EN.yellow, 0.7); if (ph === 0) oset(f, p.x - 1, p.y - 1, EN.white, 0.7); oset(f, p.x + (ph === 1 || ph === 3 ? 0 : 1), p.y + 1, EN.amber, 0); continue; }
    if (p.blink && u > 1 - p.blink && ((p.age * 14) | 0) % 2) continue;
    var c = p.ramp ? ramp(p.ramp, u) : p.col, s = p.size || 1; if (p.shrink && u > 0.5) s = 1;
    if (s === 1) oset(f, p.x, p.y, c, p.glow || 0); else orect(f, p.x, p.y, s, s, c, p.glow || 0);
  }
}
function drawPopsA(f, w, ink) {
  for (var i = 0; i < w.pops.length; i++) {
    var p = w.pops[i], u = p.age / p.life, y = p.y - 14 * easeOut(u), sc = p.scale;
    if (u > 0.85 && ((p.age * 20) | 0) % 2) continue;
    drawText(f, p.text, p.x + sc, y + sc, sc, ink); drawText(f, p.text, p.x, y, sc, p.col, null, 0.35);
  }
}

// Four more witch doctors on the slim build: each is a head, and a body where the idea needs one.
var WITCH_HEADS = {
  tophat: { head: { at: [8, 1], pivot: [15, 15], rows: [
    '..#########..', '..#########..', '..#########..', '..#########..', '..mmmmommmm..', '.###########.', '#############', '..mmmmmmmmm..', '..m##mmm##m..', '..m#Emmm#Em..', '..mmmm#mmmm..', '..m#m#m#m#m..', '...mmmmmmm...', '....#####....'] },
    body: { at: [7, 16], rows: ['....########...', '...##########..', '...#m##oo##m#..', '...##m####m##..', '....###++###...', '....########...', '...mmmmmmmmmm..', '..###########..', '.############..', '.###.###.###...', '##...###..###..', '#....###..###..', '.....###..###..', '.....mmm..mmm..', '.....###..###..', '....####.####..'] } },
  mohawk: { head: { at: [7, 1], pivot: [15, 15], rows: [
    '....oO.........', '...ooo.........', '..ooo..........', '..oo.mmmm......', '.oo.mmmmmmm....', '.o.mmmmmmmmm...', 'mmm.mmmmmmmm...', '.mmmmmmm#E#m...', '..mmmmmmmmmm.O.', '..mmmmmmmm#oo..', '...mmmmm#ooo...', '....mmmmmm.....', '.....mmmm......'] } },
  totem: { head: { at: [10, -1], pivot: [15, 15], rows: [
    '.........', 'o.......o', 'om.....mo', '.mmmmmmm.', '.m#mmm#m.', '.mEmmmEm.', '.mmm#mmm.', '.m#####m.', '.mmmmmmm.', '.#######.', '.mmmmmmm.', '.mE#m#Em.', '.mmmmmmm.', '.mm###mm.', '.m#m#m#m.', '.mmmmmmm.', '..mmmmm..', '...mmm...'] } },
  wraith: { head: { at: [9, 3], pivot: [15, 15], rows: [
    '....####.....', '..########...', '.##########..', '.###mmmmm##..', '.##mm#m#mm#..', '.##mE#m#Em#..', '.##mmmmmmm#..', '.###mmmmm##..', '.####mmm###..', '..########...'] },
    body: { at: [8, 13], rows: ['..#########...', '.###########..', '.###########..', '.####mm#####..', '.###########..', '.###+###+###..', '.###+###+###..', '..##+###+##...', '..#########...', '..#########...', '..####.####...', '...###..###...', '...##...##....', '....#....#....', '....m....m....'] } }
};
WITCH_HEADS.totem.head.at = [10, 0]; WITCH_HEADS.totem.head.rows.shift();
function witchSprite(pal, which) {
  var V = WITCH_HEADS[which];
  return makeSprite(32, 32, [15, 31], pal('witch'), {
    body: V.body || { at: [8, 16], rows: ['...########...', '..##########..', '..#m#m##m#m#..', '..##########..', '...###++###...', '...########...', '..mmmmmmmmmm..', '.############.', '.#.##.##.##.#.', '.m.m..m..m..m.', '..###....###..', '..###....###..', '..###....###..', '..mmm....mmm..', '..###....###..', '.####...####..'] },
    head: V.head,
    weapon: { at: [19, 1], pivot: [22, 22], rows: ['.#####.', '#######', '#oo#oo#', '#oo#oo#', '###.###', '.#####.', '.#.#.#.', '...#...', '..o#...', '..O#...', '...#...'].concat(new Array(19).fill('...#...')) },
    arm: { at: [14, 18], pivot: [17, 19], rows: ['..###....', '######...', '.######+.', '..######+', '....mmmm.', '.....###.'] }
  });
}
// The tinker's colour carries a faint stream of ones and zeros: true where a digit's pixel is lit.
function dataOn(x, y, t) {
  var xx = x + Math.round(Math.sin(y * 0.35 + t * 2.2)), cx = Math.floor(xx / 4), lx = ((xx % 4) + 4) % 4;
  var yy = Math.floor(y + t * 9 + hash2(cx, 91) * 40), cy = Math.floor(yy / 6), ly = ((yy % 6) + 6) % 6;
  if (lx === 3 || ly === 5) return 0;
  return hash2(cx, cy) < 0.5 ? (lx === 1 || (lx === 0 && ly === 1) ? 1 : 0) : (lx !== 1 || ly === 0 || ly === 4 ? 1 : 0);
}
// =================================================================================================
// DEEPGLOW, fourth sheet: the first sheet's figures with life added around them. Was: a party of four, a ribbon of cloth and a colour each, and the look made
// a recipe (a ramp of eight tones, a flora glow, optional torches, optional weighty sparks).
// =================================================================================================
var AREAS = {
  deep: { label: 'Ember Deep', D: ['06060e', '0c0e1c', '131a30', '1b2947', '263c5e', '35577a', '4c7c94', '6fa8ac'], flora: '5ff0ff', flora2: 'a4ff5c', fog: [0.5, 0.85, 1] },
  moss: { label: 'Mossy Hollow', D: ['050a08', '0a1512', '10231b', '193828', '265238', '3a7048', '5f9a5c', '9cc77a'], flora: 'ffe27a', flora2: 'ffb14a', fog: [0.6, 1, 0.6] },
  clay: { label: 'The Claypits', D: ['0c0606', '190c0b', '2a1411', '432019', '643021', '7c4029', '9c5a33', 'bd8048'], flora: 'ff9a3c', flora2: 'ffd27a', fog: [0.75, 0.5, 0.3], torches: true },
  crypt: { label: 'Old Crypt', D: ['07060d', '0f0d1a', '191730', '27244a', '3a3566', '544d85', '7a74a8', 'aaa6cf'], flora: 'b9c8ff', flora2: '7fe9ff', fog: [0.75, 0.75, 1] }
};
function makeDeepglow(key, areaKey, opt) {
  var S = { name: key, k: 1.15, party4: true, dark: opt.dark || 0.34 }, sp = {}, A = AREAS[areaKey];
  var D = A.D.map(hex), FLORA = hex(A.flora), FLORA2 = hex(A.flora2);
  var HOT = hex('ffe2a8'), ICE = hex('e2ffff'), BONE = hex('e6efff'), ACID = BONE, PINK = BONE, GOLDC = hex('ffc94a');
  var ACC = { knight: hex('ff7a2c'), mage: hex('4aa8ff'), rogue: hex('e3183c'), cleric: hex('ffe08a'), ranger: hex('7dff5a'), bard: hex('ff6fd0'), tinker: hex('2ff5d0'), witch: hex('b07bff') };
  var HOTS = {}; for (var hk in ACC) HOTS[hk] = mix(ACC[hk], [1, 1, 1], 0.72);
  var FILL = hex('0b0a14'), MID = hex('1a1a2e'), DIMS = {}, EYE = {}, EYEH = {}; for (hk in ACC) { DIMS[hk] = mul(ACC[hk], 0.42); EYE[hk] = mul(ACC[hk], 0.996); EYEH[hk] = mul(HOTS[hk], 0.996); }
  function pal(who) { return { '#': FILL, '+': MID, o: ACC[who], O: HOTS[who], m: DIMS[who], e: EYE[who], E: EYEH[who], g: BONE, G: hex('ffffff'), q: BONE, Q: BONE }; }
  var HEROES = opt.card ? [opt.card] : opt.roster ? ['knight', 'mage', 'rogue', 'cleric', 'ranger', 'bard', 'tinker', 'witch'] : ['cleric', 'mage', 'rogue', 'knight'], IDS = { knight: 1, mage: 2, slime: 3, bat: 4, cleric: 5, rogue: 6, ranger: 12, bard: 13, tinker: 14, witch: 15 };
  function ghost(id) { return id >= 9 && id <= 11; }
  var BYID = {}; for (var bk in IDS) BYID[IDS[bk]] = bk;
  var COLOWN = new Map(); for (bk in ACC) { COLOWN.set(ACC[bk], IDS[bk]); COLOWN.set(HOTS[bk], IDS[bk]); }
  function isEye(who, r, g, b) { var e = EYE[who], E = EYEH[who]; return (r === Math.fround(e[0]) && g === Math.fround(e[1]) && b === Math.fround(e[2])) || (r === Math.fround(E[0]) && g === Math.fround(E[1]) && b === Math.fround(E[2])); }
  // Runs each owner's material over its lit pixels in buf. White and near-white pixels are left alone.
  function matterPass(buf, own, floor, t, eyes) {
    for (var i = 0; i < W * H; i++) {
      var who = BYID[own[i]], fn = who && MATTER[who]; if (!fn) continue;
      var j = i * 3, r = buf[j], g = buf[j + 1], b = buf[j + 2], mx = Math.max(r, g, b);
      if (mx <= floor || Math.min(r, g, b) > 0.86 * mx) continue;
      if (eyes && who !== 'tinker' && isEye(who, r, g, b)) continue;
      var c = fn(i % W, (i / W) | 0, t, [r, g, b]); buf[j] = c[0]; buf[j + 1] = c[1]; buf[j + 2] = c[2];
    }
  }
  var TIP = { knight: [20, 2], mage: [20, 2], rogue: [20, 11], cleric: [20, 4], ranger: [24, 15], bard: [22, 14], tinker: [20, 8], witch: [22, 3] };
  var solo = opt.roster || opt.card, ALL = ['knight', 'mage', 'rogue', 'cleric', 'ranger', 'bard', 'tinker', 'witch'];
  var RIB = { knight: [{ dx: -4, dy: -17, n: 12, step: 2.1 }], mage: [{ dx: 3, dy: -31, n: 7, step: 1.7 }], rogue: [{ dx: -3, dy: -17, n: 9, step: 1.9 }], cleric: [{ dx: -6, dy: -14, n: 6, step: 1.6 }], ranger: [{ dx: -4, dy: -17, n: 9, step: 1.9 }], bard: [{ dx: -6, dy: -15, n: 6, step: 1.6 }], tinker: [{ dx: -7, dy: -19, n: 5, step: 1.6 }], witch: [{ dx: -6, dy: -20, n: 7, step: 1.8 }] };

  S.init = function (w) {
    sp.knight = makeSprite(32, 32, [15, 31], pal('knight'), {
      body: { at: [6, 14], rows: ['.....#########..', '...#############', '...####+++++####', 'mmmmmmm########.', 'm#####m#######..', 'm##o##m##o####..', 'm#ooo#m#######..', 'm##o##m########.', 'm#####m##+#####.', '.m###m###.#####.', '..m#m####.####..', '...m.###...###..', '.....###...###..', '.....###...###..', '.....###...###..', '.....###...###..', '.....###...###..', '....####..####..'] },
      head: { at: [7, 2], pivot: [15, 14], rows: [
        '......ooo........', '....oooo#####....', '...oo.########...', '..o...#########..', '#.....####+####+.', '##....####EE#E#+.', '.###..#########+.', '..#############..', '....##########...', '......#######....', '.......#####.....'] },
      weapon: { at: [18, 0], pivot: [20, 23], rows: [
        '..O..', '.#O..', '.#oO.', '.#oO.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '.#oo.', '#####', '#####', '..#..', '..#..', '..#..', '.###.'] },
      arm: { at: [15, 15], pivot: [18, 16], rows: ['.####.', '#####+', '#####+', '.####.', '..###.', '..###.', '...##.', '...##.', '...##.'] }
    });
    sp.mage = makeSprite(32, 32, [15, 31], pal('mage'), {
      body: { at: [9, 15], rows: [
        '...#######...', '..#########..', '..###ooo###..', '..#########..', '..###+#+###..', '..###+#+###..', '.###########.', '.###########.', '.###+###+###.', '.###+###+###.', '.###+###+###.', '.###+###+###.', '.##+####+###.', '#############', 'mmmmmmmmmmmmm', '#o#o#o#o#o#o#', '#############'] },
      head: { at: [5, 0], pivot: [15, 15], rows: [
        '.............O.......', '............###......', '...........####......', '..........####.......', '.........#####.......', '.........#####.......', '........#######......', '........#######......', '.......#########.....',
        '.......#ooooooo#.....', '...###############...', '#####################', '.#....#########+.....', '.##...###e##e##+.....', '..###.#########......', '...##..#######.......', '........#####........', '.........###.........'] },
      weapon: { at: [17, 0], pivot: [20, 22], rows: ['.#...#.', '#..O..#', '#.OOO.#', '#..O..#', '.#...#.', '..###..', '...#...', '...o...', '...#...', '...#...', '...#...', '...#...', '...o...'].concat(new Array(17).fill('...#...')) },
      arm: { at: [14, 17], pivot: [17, 18], rows: ['..###..', '######.', '.#####+', '..####+', '...###.', '...oo#.'] }
    });
    sp.rogue = makeSprite(32, 32, [15, 31], pal('rogue'), {
      cape: { at: [4, 9], rows: ['O.................O', 'oO...............Oo', '.oo.............oo.', '..o#...........#o..', '...##.........##...', '..........', '..........', '..........', '..........', '..........', '.O.....', '.oo....', '..oo#..', '...###.'] },
      body: { at: [8, 11], rows: [
        '..............', '..............', '..............', '.###.######.###.', '.##############.', '..############..', '...##m####m##...', '...###m##m###...', '...####mm####...', '...#oooOoooo#...', '...##########...',
        '....####.####...', '...####...###...', '...###.....###..', '...###.....###..', '...###.....###..', '...###.....###..', '...mmm.....mmm..', '...###.....###..', '...###.....###..', '..####....####..'] },
      head: { at: [6, 2], pivot: [15, 14], rows: [
        '..o...........o...', '..#o.........o#...', '..##...###...##...', '...##.#####.##....', '...############...', '....###########...', '....####++++++##..', '....###+EE+EE+##..', '....###mmmmmmm#...', '.....#mmmmmmm.....', '......#mmmm#......', '.......###........'] },
      weapon: { at: [18, 10], pivot: [20, 22], rows: ['..O.', '..O.', '.oO.', '.oo#', '.oo#', 'ooo#', 'oo#.', 'oo#.', 'oo#.', '.###', '####', '.##.', '.##.', '.#..'] },
      arm: { at: [16, 15], pivot: [18, 16], rows: ['.###.', '####+', '.####', '..###', '...mm', '...##', '...##'] }
    });
    sp.cleric = makeSprite(32, 32, [15, 31], pal('cleric'), {
      body: { at: [9, 16], rows: [
        '..#########..', '.###########.', '.###o###o###.', '.###o###o###.', '..##o###o##..', '..##o###o##..', '..##o###o##..', '..##o###o##..', '..##O###O##..', '..mmmmmmmmm..', '.###+###+###.', '.###+###+###.', '.###+###+###.', '.##+####+###.', '#############', 'mmmmmmmmmmmmm'] },
      head: { at: [7, 0], pivot: [15, 16], rows: [
        '....ooooo......', '..oo.###.oo....', '..o.#####.o....', '...o#####o.....', '....#####......', '...#######.....', '...###o###.....', '...##ooo##.....', '...###o###.....', '..#########....', '..#########....',
        '#.#########+...', '##.########+...', '.###.#e#e##+...', '..#########....', '....######.....', '.....####......'] },
      weapon: { at: [16, 0], pivot: [20, 22], rows: ['....o....', '.o..o..o.', '..o###o..', '..#...#..', 'oo#.O.#oo', '..#...#..', '..o###o..', '.o..o..o.', '....#....', '....o....'].concat(new Array(21).fill('....#....')) },
      arm: { at: [14, 18], pivot: [17, 19], rows: ['..###..', '######.', '.#####+', '..####+', '...###.', '...oo#.'] }
    });
    sp.ranger = makeSprite(32, 32, [15, 31], pal('ranger'), {
      cape: { at: [5, 12], rows: ['oo.......', '.oo......', '.##......', '..##.....', '..###....', '...###...', '...####..'] },
      pet: { at: [0, 26], rows: ['......#.#', '#.....###', '##...#o##', '.########', '..######.', '..#...#..'] },
      body: { at: [10, 14], rows: ['..#######..', '.#########.', '.#########.', '..#######..', '..#######..', '..##ooo##..', '..#######..', '..###.###..', '..###.###..', '.###...###.', '.###...###.', '.###...###.', '.###...###.', '.###...###.', '.###...###.', '.###...###.', '.###...###.', '####..####.'] },
      head: { at: [6, 4], pivot: [15, 14], rows: ['..o..............', '..oo...####......', '...oo########....', '#...o#########...', '##..###########..', '.##.##########+..', '..#######e##e#+..', '...###########...', '....#########....', '.....#######.....'] },
      weapon: { at: [18, 5], pivot: [21, 15], rows: ['.##....', '...#...', '.o..#..', '.o...#.', '.o...#.', '.o....#', '.o....#', '.o....#', '.o....#', '.o....#', 'ooooooO', '.o....#', '.o....#', '.o....#', '.o....#', '.o....#', '.o...#.', '.o...#.', '.o..#..', '...#...', '.##....'] },
      arm: { at: [16, 14], pivot: [18, 15], rows: ['.###.', '####+', '.####', '...##'] }
    });
    sp.bard = makeSprite(32, 32, [15, 31], pal('bard'), {
      body: { at: [9, 15], rows: ['...#######...', '.###########.', '#############', '###.#######..', '##..###o###..', '#...#######..', '....mmmmmmm..', '....###.###..', '...###..###..', '...###..###..', '...###..###..', '...###..###..', '...###..###..', '...###..###..', '...mmm..mmm..', '...###..###..', '..####..####.'] },
      head: { at: [5, 2], pivot: [15, 15], rows: ['.oo................', 'ooo................', '.ooo...#####.......', '..ooo.#######......', '...oo#########.....', '....#mmmmmmmmm#....', '.#################.', '..###############..', '...#..########+....', '..##..##e##e##+....', '...##.########.....', '......#######......', '.......#####.......'] },
      weapon: { at: [14, 13], pivot: [17, 20], rows: ['........oo', '.......oo.', '......oo..', '.....oo...', '....oo....', '..ooo.....', '.o###o....', 'o##O##o...', 'o#OOO#o...', '.o###o....', '..ooo.....'] },
      arm: { at: [14, 17], pivot: [16, 18], rows: ['.###.', '####+', '.####', '..###'] }
    });
    sp.tinker = makeSprite(32, 32, [15, 31], pal('tinker'), {
      pet: { at: [0, 3], rows: ['....#....', '..#####..', '.###O###.', '.#######.', '..#.#.#..'] },
      body: { at: [5, 14], rows: ['..O...............', '..#...............', '.###...#########..', '#####.###########.', '#o###.###########.', '#o###############.', '#o###.####o#####..', '#####.##########..', '.###..##mmmmmmmm..', '......####.####...', '......###...###...', '......###...###...', '......###...###...', '......###...###...', '......###...###...', '......###...###...', '......###...###...', '.....####..####...'] },
      head: { at: [7, 7], pivot: [15, 16], rows: ['....########....', '...##########...', '#..###########..', '##mmmmoOmmoOm#..', '.####moommoom#+.', '..############+.', '...###########..', '....#########...', '.....#######....'] },
      weapon: { at: [17, 6], pivot: [20, 22], rows: ['oo...oo', 'o#...#o', 'o#.O.#o', 'o##o##o', '.o###o.'].concat(new Array(14).fill('..#o#..')) },
      arm: { at: [16, 16], pivot: [18, 17], rows: ['.###.', '####+', '####+', '.###.', '..##.', '..##.'] }
    });
    sp.witch = witchSprite(pal, opt.witch || 'tophat');
    sp.slime = makeSprite(24, 24, [12, 23], pal('knight'), {
      body: { at: [3, 10], rows: [
        '......######......', '....##########....', '...############...', '..######++######..', '.######+gg+######.', '.#####+gGGg+#####.', '.#####+gGGg+#####.', '#######+gg+#######', '########++########', '##################', '##################', '.################.', '..##############..'] },
      eyes: { at: [12, 14], rows: ['g...g', 'g...g'] }
    });
    sp.bat = makeSprite(24, 24, [12, 23], pal('knight'), {
      wing_back: { at: [0, 5], pivot: [9, 10], rows: ['#.........', '##...#....', '###.###...', '##########', '.#########', '..###.####', '...#...###', '........#.'] },
      body: { at: [8, 4], rows: ['#.....#.', '##...##.', '########', '#q####q#', '########', '.######.', '.#Q##Q#.', '..####..', '...##...'] },
      wing: { at: [14, 5], pivot: [15, 10], rows: ['.........#', '....#...##', '...###.###', '##########', '#########.', '####.###..', '###...#...', '.#........'] }
    });
    var bg = w.bg = { col: new Float32Array(W * H * 3), solid: new Uint8Array(W * H) };
    function ridge(x, base, amp, f1, ph) { return base - Math.round(amp * (0.55 * Math.abs(Math.sin(x * f1 + ph)) + 0.3 * Math.abs(Math.sin(x * f1 * 2.7 + ph * 3)) + 0.15 * Math.sin(x * f1 * 6.1))); }
    function hang(x, base, amp, f1, ph) { return base + Math.round(amp * (0.6 * Math.pow(Math.abs(Math.sin(x * f1 + ph)), 3) + 0.4 * Math.pow(Math.abs(Math.sin(x * f1 * 2.3 + ph * 2)), 4))); }
    var seedPh = opt.phase || 0;
    var cs = opt.card ? 0.3 : 1, rs = opt.card ? 0.6 : 1, noP = opt.card ? 1e9 : 0;
    w.ceilC = function (x) { return (opt.card ? hang(x, 5, 7, 0.09, 0.4 + seedPh) : hang(x, 20, 22, 0.05, 0.4 + seedPh)) + (hash2(x >> 1, 3) < 0.3 ? 1 : 0); };
    for (var y = 0; y < H; y++) for (var x = 0; x < W; x++) {
      var g = y / H + (bayer(x, y) - 0.5) * 0.09, col = g < 0.22 ? D[3] : g < 0.45 ? D[4] : g < 0.62 ? D[5] : D[6], sol = 0;
      var glowX = Math.exp(-Math.pow((x - W * 0.72) / (W * 0.22), 2)) * Math.exp(-Math.pow((y - FLOOR * 0.68) / (FLOOR * 0.43), 2)), dz = (bayer(x, y) - 0.5) * 0.2;
      if (glowX + dz > 0.55) col = D[7]; else if (glowX + dz > 0.3 && col !== D[6]) col = D[6];
      if (y > ridge(x, FLOOR - 4, 38 * rs, 0.021, 0.8 + seedPh) || y < hang(x, 6 * cs, 50 * cs, 0.03, 2.0 + seedPh) || Math.abs(x - 132 - noP) < 7 + Math.pow(Math.abs(y - 80) / 22, 2.2)) col = D[5];
      if (y > ridge(x, FLOOR - 2, 26 * rs, 0.037, 2.6 + seedPh) || y < hang(x, 8 * cs, 44 * cs, 0.043, 0.2 + seedPh) || Math.abs(x - 196 - noP) < 4 + Math.pow(Math.abs(y - 84) / 20, 2.4)) col = D[4];
      if (y > ridge(x, FLOOR, 15 * rs, 0.06, 0.5 + seedPh) || y < hang(x, 12 * cs, 30 * cs, 0.07, 1.1 + seedPh) || Math.abs(x - 12 - noP) < 9 + Math.pow(Math.abs(y - 88) / 18, 2.4)) col = D[3];
      if (y >= FLOOR || y < w.ceilC(x)) { sol = 1; col = y === FLOOR ? D[3] : y === FLOOR + 1 && hash2(x, 2) < 0.5 ? D[2] : D[1]; if (y > FLOOR + 10 || y < w.ceilC(x) - 6) col = D[0]; }
      var i3 = (y * W + x) * 3; bg.col[i3] = col[0]; bg.col[i3 + 1] = col[1]; bg.col[i3 + 2] = col[2]; bg.solid[y * W + x] = sol;
    }
    function put(x, y, col) { if (x < 0 || y < 0 || x >= W || y >= H) return; var i3 = (y * W + x) * 3; bg.col[i3] = col[0]; bg.col[i3 + 1] = col[1]; bg.col[i3 + 2] = col[2]; }
    var st = opt.card ? [[W - 7, 13, 3]] : [[30, 26, 5], [44, 12, 3], [176, 9, 3], [284, 34, 6], [300, 16, 4]];
    for (var i = 0; i < st.length; i++) for (y = 0; y < st[i][1]; y++) { var hw = Math.max(0, Math.round(st[i][2] * (1 - Math.pow(y / st[i][1], 1.6)))); for (x = -hw; x <= hw; x++) put(st[i][0] + x, FLOOR - 1 - y, x === -hw && hw > 0 ? D[3] : D[1]); }
    w.shrooms = A.torches ? [] : opt.card ? [[5, 4], [11, 6], [W - 17, 4]] : [[58, 5], [66, 8], [72, 4], [262, 6], [270, 4], [160, 3]];
    for (i = 0; i < w.shrooms.length; i++) for (y = 0; y < w.shrooms[i][1]; y++) put(w.shrooms[i][0], FLOOR - 1 - y, D[2]);
    w.torches = A.torches ? [[60, 92], [262, 86]] : [];
    for (i = 0; i < w.torches.length; i++) { for (y = 0; y < 7; y++) put(w.torches[i][0], w.torches[i][1] + y, D[0]); for (x = -2; x <= 2; x++) { put(w.torches[i][0] + x, w.torches[i][1], D[0]); put(w.torches[i][0] + x, w.torches[i][1] + 1, D[0]); } }
    if (areaKey === 'crypt') { w.candles = [[52, 0], [57, 2], [268, 1], [274, 0], [164, 1]]; for (i = 0; i < w.candles.length; i++) for (y = 0; y < 4 + w.candles[i][1]; y++) put(w.candles[i][0], FLOOR - 1 - y, D[6]); } else w.candles = [];
    w.vines = areaKey === 'crypt' ? [] : (opt.card ? [[20, 7], [W - 12, 9]] : [[52, 22], [100, 14], [146, 26], [206, 12], [252, 20]]);
    w.spores = []; for (i = 0; i < (opt.card ? 8 : 34); i++) w.spores.push({ x: w.rng() * W, y: opt.card ? 8 + w.rng() * 50 : 30 + w.rng() * 110, p: w.rng() * 6.28, s: 0.3 + w.rng(), c: w.rng() < 0.3 ? 1 : 0 });
    w.rib = []; HEROES.forEach(function (h) { RIB[h].forEach(function (R) { var n = []; for (var q2 = 0; q2 < R.n; q2++) n.push([0, FLOOR - 20]); w.rib.push({ h: h, R: R, n: n }); }); }); w.tips = {};
    w.ghosts = []; w.beam = 0; w.first = true; w.frame.own = new Uint8Array(W * H);
  };

  function rosterPoses(w) {
    var P = { slime: { alive: false }, bat: { alive: false } }, t = w.time, turn = Math.floor(t / 0.9) % 8;
    HEROES.forEach(function (h, i) {
      var a = { x: 31 + i * 37, y: FLOOR, sx: 1, sy: 1, lean: 0, head: Math.sin(t * 4.5 + i * 1.7) > 0.3 ? 1 : 0, arm: Math.sin(t * 3 + i) * 4, weapon: 0, charge: 0, wind: 0, pray: 0, smear: -1 };
      if (i === turn) { var u = (t / 0.9) % 1; if (u < 0.6) { var v = u / 0.6; a.y = FLOOR - 4 * 9 * v * (1 - v); a.arm = -130 * Math.sin(v * Math.PI); a.sy = 1 + 0.12 * Math.sin(v * Math.PI); a.pray = Math.sin(v * Math.PI); } }
      P[h] = a;
    });
    P.turn = turn; return P;
  }
  function cardPoses(w) {
    if (AB) return abPoses(w);
    var h = opt.card, tt = w.time % 3.4, P = { bat: { alive: false } }, X = 30, TX = W - 28, a, i;
    for (i = 0; i < ALL.length; i++) P[ALL[i]] = { x: -99, y: FLOOR, smear: -1, charge: 0, wind: 0, pray: 0 };
    var wind = seg(1.1, 1.6, tt), rel = seg(1.6, 1.7, tt), rec = seg(1.9, 2.4, tt);
    if (h === 'knight') { a = posesAt(clamp(tt - 0.1, 0.05, 3.2), S.k).knight; a.x = X + (a.x - KX); }
    else if (h === 'mage') { a = posesAt(clamp(tt + 1.1, 1.2, 3.4), S.k).mage; a.x = X + (a.x - MX); }
    else if (h === 'rogue') { a = posesAt(clamp(tt - 0.98, 0.05, 1.3), S.k).rogue; a.x = X + (a.x - RX) * ((TX - 16 - X) / (SX - 16 - RX)); }
    else {
      a = { x: X, y: FLOOR, sx: 1, sy: 1, lean: 0, head: Math.sin(w.time * 4.6) > 0.3 ? 1 : 0, arm: Math.sin(w.time * 3) * 4, weapon: 0 };
      if (h === 'cleric' || h === 'witch') { a.pray = easeOut(wind) * (1 - rec); a.arm = lerp(a.arm, -60, a.pray); a.arm = lerp(a.arm, 30, rel * (1 - rec)); if (h === 'cleric') a.y -= 3 * a.pray; else a.lean = -6 * wind * (1 - rel) + 8 * rel * (1 - rec); }
      if (h === 'ranger') { a.pray = wind * (1 - rel); a.lean = -7 * wind * (1 - rel) + 4 * rel * (1 - rec); a.x -= 2 * wind * (1 - rec); }
      if (h === 'bard') { var st = seg(1.1, 1.3, tt) * (1 - seg(2.0, 2.3, tt)); a.arm = Math.sin(tt * 38) * 16 * st; a.pray = st; a.y -= Math.abs(Math.sin(tt * 9.5)) * 3 * st; a.lean = Math.sin(tt * 9.5) * 4 * st; }
      if (h === 'tinker') { var th = seg(1.3, 1.42, tt), wu = seg(1.05, 1.3, tt); a.arm = lerp(a.arm, -110, easeOut(wu)); a.arm = lerp(a.arm, 85, easeOut(th)); a.arm = lerp(a.arm, 0, rec); a.lean = -8 * wu * (1 - th) + 10 * th * (1 - rec); a.sx = 1 + 0.1 * th * (1 - rec); }
    }
    if (a.charge === undefined) a.charge = 0; if (a.wind === undefined) a.wind = 0; if (a.pray === undefined) a.pray = 0; if (a.smear === undefined) a.smear = -1;
    P[h] = a;
    var q = Math.sin(w.time * 7), kn = tt >= 1.6 && tt < 2.0 ? 1 - easeOut(seg(1.6, 2.0, tt)) : 0;
    P.slime = { x: TX + 5 * kn, y: FLOOR, sx: 1 - 0.06 * q - 0.2 * kn, sy: 1 + 0.07 * q + 0.18 * kn, alive: true };
    P.tt = tt; P.TX = TX; return P;
  }
  var DMG = { knight: 14, mage: 22, rogue: 8, cleric: 11, ranger: 16, bard: 6, tinker: 19, witch: 13 };
  function cardTick(w, P, dt) {
    var r = w.rng, h = opt.card, a = P[h], tt = P.tt, prev = w.prevTT === undefined ? tt : w.prevTT, col = ACC[h], hot = HOTS[h], tx = P.TX, ty = FLOOR - 7, tip = w.lastTip || [a.x + 6, a.y - 28], i, ang;
    w.prevTT = tt;
    if (h === 'witch' && tt > 1.0 && tt < 1.45 && r() < dt * 26) spawn(w, { kind: 'wisp', x: tip[0], y: tip[1] + 2, vx: (r() - 0.5) * 90, vy: -30 - r() * 60, drag: 0.94, life: 2, col: col, p: r() * 6.28, home: { after: 0.1, x: function () { return tx; }, y: function () { return ty; }, speed: 120 } });
    if (h === 'bard' && tt > 1.25 && tt < 2.0) { w.arcT = (w.arcT || 0) + dt; if (w.arcT > 0.13) { w.arcT = 0; spawn(w, { kind: 'arc', x: a.x + 6, y: a.y - 13, vx: 75, vy: 0, life: 0.55, col: col }); spawn(w, { kind: 'mote', x: a.x + 4 + (r() - 0.5) * 14, y: a.y - 22, vx: (r() - 0.5) * 24, vy: -30 - r() * 24, life: 0.6, col: r() < 0.5 ? col : hot }); } }
    if ((h === 'cleric' || h === 'ranger') && a.pray > 0.3 && r() < dt * 24) spawn(w, { kind: 'mote', x: tip[0] + (r() - 0.5) * 12, y: tip[1] + (r() - 0.5) * 8, vx: (r() - 0.5) * 20, vy: -24 - r() * 30, life: 0.4, col: col });
    if (h === 'mage' && a.charge > 0 && r() < dt * 30) { ang = r() * 6.28; spawn(w, { kind: 'ray', x: tip[0] + Math.cos(ang) * 22, y: tip[1] + Math.sin(ang) * 22, a: ang + Math.PI, len: 8, vx: -Math.cos(ang) * 70, vy: -Math.sin(ang) * 70, life: 0.25, col: col, thin: true }); }
    w.gad = h === 'tinker' && tt >= 1.38 && tt < 1.6 ? seg(1.38, 1.6, tt) : -1;
    if (prev < 1.6 && tt >= 1.6) {
      for (i = 0; i < 7; i++) { ang = r() * 6.28; spawn(w, { kind: 'ray', x: tx, y: ty, a: ang, len: 9 + r() * 10, vx: 0, vy: 0, life: 0.16 + r() * 0.14, col: col }); }
      flashLight(w, tx, ty, 62, col, 0.3); pop(w, tx, ty - 12, '' + DMG[h], { col: col, scale: 2, life: 1.0 }); w.hitFlash = { who: 'slime', t: 0.08 };
      if (h === 'knight') sparks(w, tx, ty, 14, col, hot, 1);
      if (h === 'rogue') { sparks(w, tx, ty, 8, col, hot, 1); spawn(w, { kind: 'line', x: tx - 13, y: ty - 10, x2: tx + 13, y2: ty + 8, vx: 0, vy: 0, life: 0.28, col: col }); spawn(w, { kind: 'line', x: tx - 13, y: ty + 7, x2: tx + 13, y2: ty - 11, vx: 0, vy: 0, life: 0.34, col: col }); }
      if (h === 'mage') { spawn(w, { kind: 'line', x: tip[0], y: tip[1], x2: tx, y2: ty, vx: 0, vy: 0, life: 0.34, col: col, wide: true }); spawn(w, { kind: 'pillar', x: tx, y: ty, vx: 0, vy: 0, life: 0.3, col: col }); }
      if (h === 'cleric') { spawn(w, { kind: 'pillar', x: tx, y: ty, vx: 0, vy: 0, life: 0.4, col: col }); spawn(w, { kind: 'halo', x: tx, y: ty - 2, vx: 0, vy: 0, life: 0.5, col: col }); for (i = 0; i < 14; i++) spawn(w, { kind: 'mote', x: tx + (r() - 0.5) * 18, y: ty + 4 - r() * 8, vx: 0, vy: -30 - r() * 50, life: 0.5 + r() * 0.4, col: col }); }
      if (h === 'ranger') { spawn(w, { kind: 'line', x: tip[0] - 4, y: tip[1], x2: tx, y2: ty, vx: 0, vy: 0, life: 0.2, col: col }); sparks(w, tx, ty, 9, col, hot, 1); for (i = 0; i < 8; i++) spawn(w, { kind: 'mote', x: lerp(tip[0], tx, r()), y: lerp(tip[1], ty, r()) + (r() - 0.5) * 3, vx: 10, vy: (r() - 0.5) * 16, life: 0.3 + r() * 0.3, col: col }); }
      if (h === 'bard') spawn(w, { kind: 'halo', x: tx, y: ty - 2, vx: 0, vy: 0, life: 0.45, col: col });
      if (h === 'tinker') { spawn(w, { kind: 'line', x: a.x - 11, y: FLOOR - 27, x2: tx, y2: ty, vx: 0, vy: 0, life: 0.3, col: col, wide: true }); sparks(w, tx, ty, 14, col, hot, 0); for (i = 0; i < 14; i++) spawn(w, { kind: 'bit', d: r() < 0.5, x: tx + (r() - 0.5) * 30, y: ty - r() * 22, vx: (r() - 0.5) * 30, vy: -20 - r() * 30, drag: 0.94, life: 0.6 + r() * 0.6, col: r() < 0.3 ? hot : col }); w.shake = 3; spawn(w, { kind: 'halo', x: tx, y: ty - 2, vx: 0, vy: 0, life: 0.35, col: col }); for (i = 0; i < 5; i++) spawn(w, { kind: 'zig', x: tx, y: ty, a: -Math.PI * (0.1 + 0.8 * r()), len: 14 + r() * 12, vx: 0, vy: 0, life: 0.22 + r() * 0.12, col: col, seed: (r() * 1000) | 0 }); }
      if (h === 'witch') { spawn(w, { kind: 'halo', x: tx, y: ty - 2, vx: 0, vy: 0, life: 0.55, col: col }); spawn(w, { kind: 'wave', x: tx, y: FLOOR, vx: 0, vy: 0, life: 0.45, col: col, small: true }); for (i = 0; i < 12; i++) spawn(w, { kind: 'mote', x: tx + (r() - 0.5) * 16, y: ty + 4, vx: (r() - 0.5) * 30, vy: -20 - r() * 60, life: 0.5 + r() * 0.5, col: col }); }
    }
  }
  // ---- sample abilities: four per class. Each is a pose over its loop, timed events, and its own drawing. ----
  var HX = 32, PI = Math.PI;
  function T0() { return W - 28; }
  function hold(tt, a0, a1, b0, b1) { return easeOut(seg(a0, a1, tt)) * (1 - seg(b0, b1, tt)); }
  function kb(T, tt, t0, amt) { if (tt >= t0 && tt < t0 + 0.4) { var k = 1 - easeOut(seg(t0, t0 + 0.4, tt)); T.x += amt * k; T.sx -= 0.2 * k; T.sy += 0.18 * k; } }
  function mote(w, x, y, vx, vy, life, col) { spawn(w, { kind: 'mote', x: x, y: y, vx: vx, vy: vy, life: life, col: col }); }
  function hitT(w, T, dmg, big, col) {
    var h = opt.card, r = w.rng, x = T.x, y = T.y - 7, i, c = col || ACC[h];
    for (i = 0; i < (big ? 11 : 6); i++) { var ang = r() * 6.28; spawn(w, { kind: 'ray', x: x, y: y, a: ang, len: (big ? 13 : 7) + r() * (big ? 14 : 8), vx: 0, vy: 0, life: 0.16 + r() * 0.14, col: c }); }
    flashLight(w, x, y, big ? 90 : 50, c, big ? 0.4 : 0.25);
    if (dmg) pop(w, clamp(x + (r() - 0.5) * 8, 14, W - 16), y - 10, dmg + (big ? '!' : ''), { col: big ? HOTS[h] : c, scale: big ? 3 : 2, life: 0.9 });
    w.hitFlash = { who: 'slime', t: 0.08 };
    if (big) { w.shake = 4; w.freeze = 0.07; w.flash = 0.25; }
  }
  function dot(w, T, n) { pop(w, T.x + (w.rng() - 0.5) * 12, T.y - 17, '' + n, { col: ACC[opt.card], scale: 2, life: 0.8 }); w.hitFlash = { who: 'slime', t: 0.05 }; flashLight(w, T.x, T.y - 7, 34, ACC[opt.card], 0.2); }
  function ell(f, cx, cy, rx, ry, col, glow, gap, ph) {
    var n = Math.ceil((rx + ry) * 4) + 4;
    for (var i = 0; i < n; i++) { if (gap && (((i / n * gap + (ph || 0)) % 1) + 1) % 1 < 0.45) continue; var an = i / n * 6.2832, Y = Math.round(cy + Math.sin(an) * ry); if (Y >= FLOOR) continue; oset(f, Math.round(cx + Math.cos(an) * rx), Y, col, glow); }
  }
  function cres(f, cx, cy, r0, r1, a0, a1, colA, colB, glow, fade) {
    var span = a1 - a0; if (span < 2) return; a0 = (((a0 + 180) % 360) + 360) % 360 - 180; a1 = a0 + span;
    arcPoints(Math.round(cx), Math.round(cy), r0, r1, a0, a1, function (X, Y, u, v) { if (v < (1 - u) * 0.8 || Y >= FLOOR) return; if (fade && bayer(X, Y) < fade) return; oset(f, X, Y, v > 0.55 ? colB : colA, glow * (0.5 + u)); });
  }
  function noteG(f, x, y, col, hot, g) { x = Math.round(x); y = Math.round(y); oset(f, x, y, col, g); oset(f, x + 1, y, col, g); oset(f, x + 1, y - 1, col, g); oset(f, x + 1, y - 2, col, g); oset(f, x + 1, y - 3, hot, g); oset(f, x + 2, y - 3, hot, g); }
  function star(f, x, y, col, g) { x = Math.round(x); y = Math.round(y); oset(f, x - 1, y, col, g); oset(f, x + 1, y, col, g); oset(f, x, y - 1, col, g); oset(f, x, y + 1, col, g); oset(f, x, y, ICE, g * 1.5); }
  function stampF(f, rows, x, y, s, cols, fade) {
    for (var j = 0; j < rows.length; j++) for (var i = 0; i < rows[j].length; i++) { var c = cols[rows[j][i]]; if (!c) continue;
      for (var b = 0; b < s; b++) for (var q = 0; q < s; q++) { var X = Math.round(x) + i * s + q, Y = Math.round(y) + j * s + b; if (fade && bayer(X, Y) < fade) continue; oset(f, X, Y, c[0], c[1]); } }
  }
  function goo(w, x, y, vx, vy) { spawn(w, { kind: 'goo', x: x, y: y, vx: vx, vy: vy, g: 300, floor: 'stick', life: 1.6, col: ACC.rogue }); }
  function bits(w, x, y, n) { var r = w.rng; for (var i = 0; i < n; i++) spawn(w, { kind: 'bit', d: r() < 0.5, x: x + (r() - 0.5) * 26, y: y - r() * 18, vx: (r() - 0.5) * 30, vy: -20 - r() * 30, drag: 0.94, life: 0.6 + r() * 0.6, col: r() < 0.3 ? HOTS.tinker : ACC.tinker }); }
  function castPose(a, tt, lean) { var wind = seg(1.1, 1.6, tt), rel = seg(1.6, 1.7, tt), rec = seg(1.9, 2.4, tt); a.pray = easeOut(wind) * (1 - rec); a.arm = lerp(a.arm, -60, a.pray); a.arm = lerp(a.arm, 30, rel * (1 - rec)); if (lean) a.lean = -6 * wind * (1 - rel) + 8 * rel * (1 - rec); else a.y -= 3 * a.pray; }
  function swing(a, tt, t0, t1, t2, t3, up, down) { var idle = a.arm; a.arm = lerp(lerp(lerp(idle, up, easeOut(seg(t0, t1, tt))), down, easeOut(seg(t1, t1 + 0.1, tt))), idle, seg(t2, t3, tt)); }

  var CM = [[-8, 1.3, 0], [7, 1.55, 0], [0, 1.9, 1]];
  function comet(i, tt) { var u = seg(CM[i][1] - 0.38, CM[i][1], tt); if (u <= 0 || u >= 1) return null; return [T0() + CM[i][0] - 34 * (1 - u), FLOOR - 4 - 70 * (1 - u)]; }
  function orb(i, tt, a) { var an = tt * 4 + i * 1.257; return [a.x + 2 + Math.cos(an) * 15, FLOOR - 20 + Math.sin(an) * 8]; }
  var ARW = [0, 1, 2, 3, 4, 5].map(function (i) { return [-15 + i * 6 + Math.round((hash2(i, 7) - 0.5) * 3), 1.5 + i * 0.09]; });
  var VN = [-10, -5, 0, 6, 11];
  var CST = [0.8, 1.2, 1.6], CSP = [62, 92, 125], CHT = [1.61, 1.74, 2.0];
  var SH = [1.2, 1.38, 1.56, 1.74, 1.92];
  var DOLL = ['.ooo.', '.OoO.', '.ooo.', '..o..', 'ooooo', '..o..', '.o.o.', '.o.o.'], PINS = [[1.1, -0.55], [1.4, 0.1], [1.7, 0.75]];
  var SKULL = ['.#####.', '#######', '#oo#oo#', '#oo#oo#', '###.###', '.#####.', '.#.#.#.'], JAW = ['.#.#.#.', '.#####.'];

  var ABIL = {
    knight: [
      { dur: 3.2,  // Cinder Cleave
        pose: function (a, tt, T) { var k = posesAt(clamp(tt - 0.1, 0.05, 3.1), S.k).knight, dx = k.x - KX; k.x = HX + (dx > 0 ? dx * 3 : dx); kb(T, tt, 1.6, 6); return k; },
        tick: function (w, a, T, tt, dt, ev) { if (ev(1.6)) { hitT(w, T, 14); sparks(w, T.x, T.y - 7, 16, ACC.knight, HOTS.knight, 1); } },
        draw: function (f, w, a, T, tt) { if (tt > 1.66 && tt < 2.5) { var u = seg(1.66, 2.5, tt); cres(f, HX + 36, FLOOR - 16, 21, 24, -70, 105, ACC.knight, HOT, 0.9 * (1 - u), u); } } },
      { dur: 3.2,  // Skyfall
        pose: function (a, tt, T) { var k = posesAt(tt + 4.45, S.k).knight; k.x = HX + (k.x - KX) * ((T0() - 15 - HX) / 86); k.y = FLOOR + (k.y - FLOOR) * 0.62; kb(T, tt, 1.21, 7); return k; },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, i;
          if (a.wind > 0.1 && r() < dt * 30) mote(w, a.x + (r() - 0.5) * 22, FLOOR - r() * 5, 0, -40 - r() * 50, 0.4, ACC.knight);
          if (ev(1.21)) { hitT(w, T, 38, true); spawn(w, { kind: 'wave', x: a.x, y: FLOOR, vx: 0, vy: 0, life: 0.4, col: ACC.knight }); spawn(w, { kind: 'cut', x: T.x - 4, y: T.y - 9, vx: 0, vy: 0, life: 0.3, col: HOT }); sparks(w, a.x + 6, FLOOR - 2, 18, ACC.knight, HOTS.knight, 1);
            for (i = 0; i < 8; i++) spawn(w, { kind: 'shard', x: a.x + (r() - 0.5) * 20, y: FLOOR - 1, vx: (r() - 0.5) * 110, vy: -30 - r() * 60, g: 320, life: 0.4 + r() * 0.3 }); } },
        draw: function (f, w, a, T, tt) { var lx = T0() - 15;
          for (var i = -2; i <= 3; i++) { var u = seg(1.21 + Math.abs(i) * 0.07, 1.62 + Math.abs(i) * 0.07, tt); if (u <= 0 || u >= 1) continue;
            var hgt = (26 - Math.abs(i) * 4) * Math.sin(Math.min(1, u * 1.6) * PI * 0.5) * (1 - u * u), x = lx + i * 9;
            for (var y = 0; y < hgt; y++) { var wd = y < hgt * 0.45 ? 1 : 0, wob = Math.round(Math.sin(y * 0.7 + tt * 30 + i) * (y / 12)); for (var q = -wd; q <= wd; q++) oset(f, x + q + wob, FLOOR - 1 - y, q === 0 && y < hgt * 0.6 ? HOT : ACC.knight, 1.6 * (1 - u)); } } } },
      { dur: 3.2,  // Ember Guard
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.7, 2.0, 2.3), u; a.wind = g * 0.6; a.lean = -4 * g; a.arm = lerp(a.arm, 55, g); a.sx = 1 + 0.06 * g; a.sy = 1 - 0.06 * g;
          if (tt >= 1.35 && tt < 1.5) a.x -= 2 * (1 - seg(1.35, 1.5, tt));
          if (tt >= 1.0 && tt < 1.35) { u = seg(1.0, 1.35, tt); T.x = lerp(T0(), HX + 27, u); T.y = FLOOR - 4 * 13 * u * (1 - u) - 6 * u; T.lean = 20 * u; }
          else if (tt >= 1.35 && tt < 1.9) { u = seg(1.35, 1.9, tt); T.x = lerp(HX + 27, T0(), easeOut(u)); T.y = FLOOR - 6 * (1 - u) - 4 * 12 * u * (1 - u); T.lean = -40 * (1 - u); } },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng;
          if (tt > 0.7 && tt < 2.0 && r() < dt * 10) mote(w, a.x + 14 + r() * 8, FLOOR - 4 - r() * 24, 2, -18 - r() * 14, 0.5, ACC.knight);
          if (ev(1.35)) { hitT(w, T, 12); sparks(w, HX + 22, FLOOR - 10, 16, ACC.knight, HOTS.knight, 1); spawn(w, { kind: 'halo', x: HX + 20, y: FLOOR - 11, vx: 0, vy: 0, life: 0.4, col: ACC.knight }); w.shake = 3; } },
        draw: function (f, w, a, T, tt) { var g = hold(tt, 0.5, 0.7, 2.0, 2.3); if (g < 0.2) return; var fl = tt >= 1.35 && tt < 1.6 ? 1 - seg(1.35, 1.6, tt) : 0, cx = Math.round(a.x) + 2, cy = FLOOR - 12, R = 19 + fl * 2;
          arcPoints(cx, cy, R - 2 - fl, R, -15, 15 + 115 * g, function (X, Y, u, v) { if (Y >= FLOOR) return; var gl = Math.sin(u * 9 - tt * 7) > 0.6; if (v < 0.5 && !fl && !gl && bayer(X, Y) > 0.5) return; oset(f, X, Y, fl > 0.3 || gl ? HOT : ACC.knight, 0.8 + fl * 1.5 + (gl ? 0.6 : 0)); }); } },
      { dur: 3.2,  // Whirl of Coals
        pose: function (a, tt, T) { var X1 = T0() - 17, sp = tt >= 0.8 && tt < 1.7, u, v;
          if (tt >= 0.5 && tt < 0.8) { u = seg(0.5, 0.62, tt); v = seg(0.66, 0.8, tt); a.sy = 1 - 0.14 * u * (1 - v); a.arm = lerp(a.arm, -80, u); a.x = lerp(HX - 3 * u, X1, easeOut(v)); a.lean = 14 * v; a.trail = v > 0; }
          else if (sp) { a.x = X1; a.flip = ((tt * 13) | 0) % 2 === 1; a.arm = 88; a.sx = 1.08; a.trail = true; a.y = FLOOR - Math.abs(Math.sin(tt * 14)) * 2; }
          else if (tt >= 1.7 && tt < 2.3) { u = seg(1.7, 2.3, tt); var hp = (u * 2) % 1; a.x = lerp(X1, HX, u); a.y = FLOOR - 4 * 8 * hp * (1 - hp); a.arm = lerp(88, 0, seg(0, 0.4, u)); }
          if (sp) T.x += Math.sin(tt * 50) * 1.2; kb(T, tt, 1.65, 7); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng;
          if (tt >= 0.8 && tt < 1.7 && r() < dt * 40) { var an = r() * 6.28; spawn(w, { kind: 'spark', x: a.x + Math.cos(an) * 16, y: FLOOR - 14 + Math.sin(an) * 10, vx: Math.cos(an) * 90, vy: Math.sin(an) * 60 - 30, g: 300, floor: 0.45, life: 0.3 + r() * 0.5, col: ACC.knight, hot: HOTS.knight }); }
          if (ev(0.9) || ev(1.15) || ev(1.4)) hitT(w, T, 6);
          if (ev(1.65)) { hitT(w, T, 15, true); sparks(w, T.x, T.y - 7, 14, ACC.knight, HOTS.knight, 1); } },
        draw: function (f, w, a, T, tt) { if (tt < 0.8 || tt >= 1.78) return; var hd = (tt * 1500) % 360, k = tt > 1.7 ? 1 - seg(1.7, 1.78, tt) : 1, cx = a.x, cy = FLOOR - 14;
          cres(f, cx, cy, 17, 20, hd - 230, hd, ACC.knight, HOT, 1.1 * k); cres(f, cx, cy, 10, 12, hd - 330, hd - 180, mul(ACC.knight, 0.7), ACC.knight, 0.6 * k); } }
    ],
    mage: [
      { dur: 3.2,  // Star Lance
        pose: function (a, tt, T) { var m = posesAt(clamp(tt + 1.1, 1.2, 3.4), S.k).mage; m.x = HX + (m.x - MX); kb(T, tt, 1.6, 6); return m; },
        tick: function (w, a, T, tt, dt, ev, tip) { var r = w.rng, ang, i, s;
          if (a.charge > 0 && r() < dt * 34) { ang = r() * 6.28; spawn(w, { kind: 'ray', x: tip[0] + Math.cos(ang) * 22, y: tip[1] + Math.sin(ang) * 22, a: ang + PI, len: 8, vx: -Math.cos(ang) * 70, vy: -Math.sin(ang) * 70, life: 0.25, col: ACC.mage, thin: true }); }
          if (ev(1.6)) { spawn(w, { kind: 'line', x: tip[0], y: tip[1], x2: T.x, y2: T.y - 7, vx: 0, vy: 0, life: 0.4, col: ACC.mage, wide: true }); spawn(w, { kind: 'pillar', x: T.x, y: T.y - 7, vx: 0, vy: 0, life: 0.35, col: ACC.mage }); hitT(w, T, 22);
            for (i = 0; i < 12; i++) { s = r(); mote(w, lerp(tip[0], T.x, s), lerp(tip[1], T.y - 7, s), (r() - 0.5) * 20, -10 - r() * 26, 0.4 + r() * 0.4, r() < 0.4 ? HOTS.mage : ACC.mage); } } } },
      { dur: 3.4,  // Comet Fall
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.8, 2.1, 2.5); a.arm = lerp(a.arm, -75, g); a.charge = g * 0.6; a.y -= 3 * g; a.lean = -5 * g; kb(T, tt, 1.3, 3); kb(T, tt, 1.55, -3); kb(T, tt, 1.9, 6); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, i, c;
          for (i = 0; i < 3; i++) { c = comet(i, tt); if (c && r() < dt * 60) mote(w, c[0] + (r() - 0.5) * 3, c[1] + (r() - 0.5) * 3, -10 + (r() - 0.5) * 20, -20 + (r() - 0.5) * 20, 0.3 + r() * 0.3, r() < 0.5 ? ACC.mage : HOTS.mage);
            if (ev(CM[i][1])) { var ix = T0() + CM[i][0]; hitT(w, { x: ix, y: FLOOR + 2 }, CM[i][2] ? 21 : 9, !!CM[i][2]); spawn(w, { kind: 'wave', x: ix, y: FLOOR, vx: 0, vy: 0, life: 0.4, col: ACC.mage, small: !CM[i][2] }); sparks(w, ix, FLOOR - 2, CM[i][2] ? 14 : 6, ACC.mage, HOTS.mage, 0); } } },
        draw: function (f, w, a, T, tt) { for (var i = 0; i < 3; i++) { var c = comet(i, tt); if (!c) continue; var L = CM[i][2] ? 22 : 15;
            gline(f, c[0] - 0.437 * L, c[1] - 0.9 * L, c[0], c[1], ACC.mage, 1.3); gline(f, c[0] - 0.437 * L * 0.6 + 1, c[1] - 0.9 * L * 0.6, c[0] + 1, c[1], HOTS.mage, 1.1); odisc(f, c[0], c[1], CM[i][2] ? 2.5 : 1.5, ICE, 2.2); } } },
      { dur: 3.4,  // Orbit Darts
        pose: function (a, tt, T) { var g = hold(tt, 0.4, 0.7, 2.1, 2.4); a.arm = lerp(a.arm, -45, g); a.charge = g * 0.5; if (tt > 1.3 && tt < 2.1) a.arm += 16 * Math.max(0, Math.sin((tt - 1.3) / 0.16 * PI * 2)); },
        tick: function (w, a, T, tt, dt, ev) { var tx = T0();
          for (var i = 0; i < 5; i++) if (ev(1.3 + i * 0.16)) { var p = orb(i, tt, a); (function (last, n) { spawn(w, { kind: 'dart', x: p[0], y: p[1], vx: 40, vy: -70 + n * 20, life: 2, col: ACC.mage, home: { after: 0.03, x: function () { return tx; }, y: function () { return FLOOR - 7; }, speed: 170, done: function (w2) { hitT(w2, { x: tx, y: FLOOR }, last ? 12 : 4, last); } } }); })(i === 4, i); } },
        draw: function (f, w, a, T, tt) { for (var i = 0; i < 5; i++) { if (tt < 0.55 + i * 0.1 || tt >= 1.3 + i * 0.16) continue; var p = orb(i, tt, a); star(f, p[0], p[1], ACC.mage, 1 + 0.5 * Math.sin(tt * 9 + i)); } } },
      { dur: 3.4,  // Eventide Rift
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.8, 1.9, 2.3), q = tt < 1.7 ? seg(0.9, 1.7, tt) : 0; a.arm = lerp(a.arm, -55, g); a.charge = g * 0.7; a.lean = -5 * g; T.sx *= 1 - 0.4 * q; T.sy *= 1 + 0.25 * q; T.y -= 5 * q; kb(T, tt, 1.7, 6); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, cx = T0(), cy = FLOOR - 10, ang;
          if (tt > 0.8 && tt < 1.7 && r() < dt * 40) { ang = r() * 6.28; spawn(w, { kind: 'ray', x: cx + Math.cos(ang) * 24, y: cy + Math.sin(ang) * 16, a: ang + PI, len: 7, vx: -Math.cos(ang) * 80, vy: -Math.sin(ang) * 54, life: 0.26, col: r() < 0.5 ? ACC.mage : HOTS.mage, thin: true }); }
          if (ev(1.7)) { hitT(w, T, 27, true); spawn(w, { kind: 'halo', x: cx, y: cy, vx: 0, vy: 0, life: 0.5, col: ACC.mage, big: true }); sparks(w, cx, cy, 14, ACC.mage, HOTS.mage, 0); } },
        draw: function (f, w, a, T, tt) { var cx = T0(), cy = FLOOR - 10, R = 16 * easeOut(seg(0.7, 1.1, tt)) * (1 - easeIn(seg(1.55, 1.7, tt)));
          if (tt > 0.7 && tt < 1.7 && R > 1) { ell(f, cx, cy, R, R * 0.8, ACC.mage, 1.2, 8, tt * 1.5); ell(f, cx, cy, R * 0.6, R * 0.48, HOTS.mage, 0.9, 5, -tt * 2.2); }
          if (tt >= 1.7 && tt < 2.0) { var u = seg(1.7, 2.0, tt), L = 44 * easeOut(u), k = 2.4 * (1 - u); gline(f, cx - L, cy, cx + L, cy, ICE, k); gline(f, cx, cy - L * 0.8, cx, Math.min(FLOOR - 1, cy + L * 0.5), ICE, k);
            if (u < 0.5) { gline(f, cx - L * 0.7, cy + 1, cx + L * 0.7, cy + 1, ACC.mage, k * 0.6); gline(f, cx - L * 0.7, cy - 1, cx + L * 0.7, cy - 1, ACC.mage, k * 0.6); } } } }
    ],
    rogue: [
      { dur: 3.2,  // Crossed Fangs
        pose: function (a, tt, T) { var g = posesAt(clamp(tt - 0.98, 0.05, 1.3), S.k).rogue; g.x = HX + (g.x - RX) * ((T0() - 16 - HX) / (SX - 16 - RX)); kb(T, tt, 1.6, 5); return g; },
        tick: function (w, a, T, tt, dt, ev) { var x = T0(), y = FLOOR - 7;
          if (ev(1.6)) { hitT(w, T, 8); sparks(w, x, y, 8, ACC.rogue, HOTS.rogue, 1); spawn(w, { kind: 'line', x: x - 13, y: y - 10, x2: x + 13, y2: y + 8, vx: 0, vy: 0, life: 0.3, col: ACC.rogue, wide: true }); }
          if (ev(1.7)) { hitT(w, T, 8); spawn(w, { kind: 'line', x: x - 13, y: y + 7, x2: x + 13, y2: y - 11, vx: 0, vy: 0, life: 0.36, col: ACC.rogue, wide: true }); } } },
      { dur: 3.2,  // Fan of Knives
        pose: function (a, tt, T) { if (tt >= 0.55 && tt < 0.7) a.sy = 1 - 0.15 * seg(0.55, 0.7, tt);
          if (tt >= 0.7 && tt < 1.4) { var u = seg(0.7, 1.4, tt); a.y = FLOOR - 4 * 15 * u * (1 - u); a.x -= 5 * Math.sin(u * PI); a.lean = -10 * Math.sin(u * PI); a.arm = lerp(-100, 95, easeOut(seg(0.95, 1.08, tt))) * (1 - seg(1.25, 1.4, tt)); a.trail = true; }
          kb(T, tt, 1.24, 2); kb(T, tt, 1.4, 4); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng; for (var i = 0; i < 3; i++) if (ev(1.24 + i * 0.08)) { hitT(w, T, 4 + (i === 2 ? 3 : 0)); for (var q = 0; q < 3; q++) goo(w, T.x - 4 + r() * 8, FLOOR - 9, (r() - 0.3) * 50, -30 - r() * 50); } },
        draw: function (f, w, a, T, tt) { for (var i = 0; i < 3; i++) { var u = seg(1.02 + i * 0.08, 1.24 + i * 0.08, tt); if (u <= 0 || u >= 1) continue;
            var x0 = HX + 3, y0 = FLOOR - 30, x1 = T0() - 3, y1 = FLOOR - 11 + i * 4, x = lerp(x0, x1, u), y = lerp(y0, y1, u), dx = x1 - x0, dy = y1 - y0, d = Math.sqrt(dx * dx + dy * dy);
            gline(f, x - dx / d * 11, y - dy / d * 11, x, y, ACC.rogue, 1.4); gline(f, x - dx / d * 3, y - dy / d * 3, x, y, ICE, 2.2); } } },
      { dur: 3.2,  // Shadowstep
        pose: function (a, tt, T) { var X1 = T0() + 15;
          if (tt >= 0.8 && tt < 1.0) a.sy = 1 - 0.18 * seg(0.8, 1.0, tt);
          if (tt >= 1.0 && tt < 1.9) { var u = seg(1.2, 1.3, tt), s = seg(1.5, 1.9, tt); a.x = X1; a.flip = true; a.arm = lerp(-80, 105, easeOut(u)) * (1 - s); a.lean = (8 - 22 * u) * (1 - s); a.sx = 1 + 0.15 * u * (1 - seg(1.3, 1.45, tt)); a.dash = tt < 1.08 ? 1 : 0; }
          if (tt >= 1.9 && tt < 2.0) a.dash = 1;
          kb(T, tt, 1.3, -7); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, i;
          function puff(x) { for (i = 0; i < 10; i++) { spawn(w, { kind: 'shard', x: x + (r() - 0.5) * 12, y: FLOOR - 4 - r() * 22, vx: (r() - 0.5) * 50, vy: -10 - r() * 40, g: 60, life: 0.35 + r() * 0.3 }); spawn(w, { kind: 'smoke', x: x + (r() - 0.5) * 10, y: FLOOR - 4 - r() * 24, vx: 0, vy: -14 - r() * 12, life: 0.6 + r() * 0.4, col: ACC.rogue, p: r() * 6.28 }); } }
          if (ev(1.0)) { puff(HX); puff(T0() + 15); } if (ev(1.9)) { puff(T0() + 15); puff(HX); }
          if (ev(1.3)) { var x = T0(), y = FLOOR - 7; hitT(w, T, 19, true); sparks(w, x, y, 12, ACC.rogue, HOTS.rogue, -1); spawn(w, { kind: 'line', x: x + 14, y: y - 11, x2: x - 16, y2: y + 6, vx: 0, vy: 0, life: 0.4, col: ACC.rogue, wide: true }); for (i = 0; i < 8; i++) goo(w, x, y, -20 - r() * 90, -20 - r() * 70); } } },
      { dur: 3.4,  // Red Thread
        pose: function (a, tt, T) { var idle = a.arm, arm, pull = tt >= 0.75 && tt < 1.8 ? seg(0.75, 1.8, tt) : 0, yank = tt >= 1.8 ? easeOut(seg(1.8, 1.9, tt)) * (1 - seg(1.95, 2.4, tt)) : 0;
          if (tt < 0.45) arm = idle; else if (tt < 0.6) arm = lerp(idle, -70, easeOut(seg(0.45, 0.6, tt))); else if (tt < 0.75) arm = lerp(-70, 60, easeOut(seg(0.6, 0.75, tt)));
          else if (tt < 1.8) arm = lerp(60, 35, pull); else if (tt < 2.0) arm = lerp(35, -110, easeOut(seg(1.8, 1.9, tt))); else arm = lerp(-110, idle, seg(2.0, 2.4, tt));
          a.arm = arm; a.lean = -6 * pull - 14 * yank; a.x -= 2 * pull + 5 * yank; T.x -= 2 * pull; kb(T, tt, 1.8, -8); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, i, x = T.x, y = FLOOR - 8;
          if (ev(0.75)) hitT(w, T, 2);
          if (ev(1.05) || ev(1.3) || ev(1.55)) { dot(w, T, 3); for (i = 0; i < 3; i++) goo(w, x - 3 + r() * 6, y + 2, (r() - 0.5) * 16, -10 * r()); }
          if (ev(1.8)) { hitT(w, T, 16, true); sparks(w, x, y, 14, ACC.rogue, HOTS.rogue, -1); for (i = 0; i < 10; i++) goo(w, x, y, -20 - r() * 100, -20 - r() * 80); } },
        draw: function (f, w, a, T, tt, tip) { if (tt < 0.68 || tt >= 1.85) return; var x1 = T.x - 2, y1 = FLOOR - 8;
          if (tt < 1.8) { var front = seg(0.68, 0.75, tt), pull = seg(0.75, 1.8, tt), n = 14, px = tip[0], py = tip[1];
            for (var i = 1; i <= n; i++) { var s = i / n; if (s > front) break; var nx = lerp(tip[0], x1, s), ny = lerp(tip[1], y1, s) + Math.sin(s * PI) * (5 * (1 - pull) + Math.sin(tt * 46) * (0.5 + pull)); gline(f, px, py, nx, ny, ACC.rogue, 1.1); px = nx; py = ny; } }
          if (tt >= 0.75) { var c = Math.sin(tt * 16) > 0.3 ? HOTS.rogue : ACC.rogue; gline(f, x1 - 2, y1 - 4, x1 + 5, y1 + 3, c, 1.5); gline(f, x1 - 2, y1 + 3, x1 + 5, y1 - 4, c, 1.5); } } }
    ],
    cleric: [
      { dur: 3.4,  // Judgment
        pose: function (a, tt, T) { castPose(a, tt); kb(T, tt, 1.6, 4); },
        tick: function (w, a, T, tt, dt, ev, tip) { var r = w.rng, i, x = T0(), y = FLOOR - 7;
          if (a.pray > 0.3 && r() < dt * 24) mote(w, tip[0] + (r() - 0.5) * 12, tip[1] + (r() - 0.5) * 8, (r() - 0.5) * 20, -24 - r() * 30, 0.4, ACC.cleric);
          if (ev(1.6)) { hitT(w, T, 11); spawn(w, { kind: 'halo', x: x, y: y - 2, vx: 0, vy: 0, life: 0.5, col: ACC.cleric }); for (i = 0; i < 16; i++) mote(w, x + (r() - 0.5) * 20, y + 4 - r() * 8, 0, -30 - r() * 50, 0.5 + r() * 0.4, ACC.cleric); } },
        draw: function (f, w, a, T, tt) { var x = T0(), u = seg(1.15, 1.6, tt), y, q, wd;
          if (u > 0 && tt < 2.1) ell(f, x, FLOOR - 2, 14 * easeOut(u), 2.5, ACC.cleric, 1, 8, tt * 1.2);
          if (tt >= 1.6 && tt < 2.05) { u = seg(1.6, 2.05, tt); wd = Math.round(4 * (1 - u)); for (y = 0; y < FLOOR; y++) for (q = -wd; q <= wd; q++) oset(f, x + q, y, Math.abs(q) < wd * 0.5 || wd === 0 ? ICE : Math.abs(q) === wd ? ACC.cleric : HOTS.cleric, 1.8 * (1 - u)); } } },
      { dur: 3.6,  // Mend
        pose: function (a, tt, T) { var u, g = hold(tt, 1.2, 1.5, 2.2, 2.6);
          if (tt >= 0.25 && tt < 0.5) { u = seg(0.25, 0.5, tt); T.x = lerp(T0(), HX + 16, u); T.y = FLOOR - 4 * 12 * u * (1 - u); } else if (tt >= 0.5 && tt < 0.95) { u = seg(0.5, 0.95, tt); T.x = lerp(HX + 16, T0(), u); T.y = FLOOR - 4 * 9 * u * (1 - u); }
          if (tt >= 0.5 && tt < 1.0) { a.hurt = 1 - seg(0.5, 1.0, tt); a.x -= 5 * (1 - easeOut(seg(0.5, 0.8, tt))); a.lean = -9 * a.hurt; }
          a.pray = g; a.arm = lerp(a.arm, -70, g); a.y -= 2 * g; },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, i;
          if (ev(0.5)) { pop(w, HX, FLOOR - 30, '9', { col: BONE, scale: 2, life: 0.8 }); sparks(w, HX + 6, FLOOR - 12, 6, BONE, ICE, -1); w.shake = 2; }
          if (tt > 1.3 && tt < 2.1 && r() < dt * 30) mote(w, a.x + (r() - 0.5) * 22, FLOOR - r() * 10, 0, -30 - r() * 40, 0.6, r() < 0.3 ? HOTS.cleric : ACC.cleric);
          if (ev(2.0)) { pop(w, HX + 12, FLOOR - 34, '+12', { col: ACC.cleric, scale: 2, life: 1.0 }); spawn(w, { kind: 'wave', x: a.x, y: FLOOR, vx: 0, vy: 0, life: 0.4, col: ACC.cleric, small: true }); flashLight(w, a.x, FLOOR - 14, 60, ACC.cleric, 0.4);
            for (i = 0; i < 6; i++) spawn(w, { kind: 'glint', x: Math.round(a.x - 12 + r() * 24), y: Math.round(FLOOR - 4 - r() * 30), vx: 0, vy: 0, life: 0.3 + r() * 0.3, col: ACC.cleric }); } },
        draw: function (f, w, a, T, tt) { for (var k = 0; k < 2; k++) { var u = seg(1.35 + k * 0.22, 2.0 + k * 0.22, tt); if (u <= 0 || u >= 1) continue; var y = lerp(FLOOR - 40, FLOOR - 2, u); ell(f, a.x, y, 12 - k * 3, 3 - k, k ? HOTS.cleric : ACC.cleric, 1.3 - k * 0.4, k ? 6 : 0, tt * 2); } } },
      { dur: 3.6,  // Consecrate
        pose: function (a, tt, T) { var dn = seg(0.85, 0.95, tt), rec = seg(2.3, 2.7, tt); swing(a, tt, 0.6, 0.85, 2.3, 2.7, -50, 35); a.sy = 1 - 0.08 * dn * (1 - seg(0.95, 1.2, tt)); a.pray = dn * (1 - rec); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, x = T0();
          if (ev(0.95)) { spawn(w, { kind: 'wave', x: x, y: FLOOR, vx: 0, vy: 0, life: 0.4, col: ACC.cleric, small: true }); w.shake = 2; flashLight(w, x, FLOOR - 4, 50, ACC.cleric, 0.3); }
          if (ev(1.2) || ev(1.5) || ev(1.8) || ev(2.1)) { dot(w, T, 5); for (var i = 0; i < 2; i++) spawn(w, { kind: 'glint', x: Math.round(x - 8 + r() * 16), y: Math.round(FLOOR - 3 - r() * 12), vx: 0, vy: 0, life: 0.35, col: ACC.cleric }); } },
        draw: function (f, w, a, T, tt) { if (tt < 0.95 || tt >= 2.4) return; var x0 = T0(), hw = Math.round(18 * easeOut(seg(0.95, 1.25, tt))), k = 1 - seg(2.2, 2.4, tt), x, i;
          for (x = -hw; x <= hw; x++) { if (bayer(x0 + x, 0) < 1 - k) continue; oset(f, x0 + x, FLOOR - 1, Math.abs(x) > hw - 3 ? HOTS.cleric : ACC.cleric, 1.2 * k); if (bayer(x0 + x, FLOOR) > 0.5) oset(f, x0 + x, FLOOR - 2, ACC.cleric, 0.6 * k); }
          for (i = 0; i < 7; i++) { var ox = -15 + i * 5; if (Math.abs(ox) > hw) continue; var ph = (tt * 16 + i * 5.3) % 16, fd = (1 - ph / 16) * k; if (fd < 0.2) continue; oset(f, x0 + ox, FLOOR - 3 - ph, HOTS.cleric, 1.3 * fd); oset(f, x0 + ox, FLOOR - 2 - ph, ACC.cleric, 0.8 * fd); } } },
      { dur: 3.6,  // Sunburst
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.9, 2.0, 2.5); a.y -= 7 * g; a.arm = lerp(a.arm, -85, g); a.pray = g * (0.6 + 0.4 * seg(1.2, 1.4, tt)); kb(T, tt, 1.4, 7); },
        tick: function (w, a, T, tt, dt, ev, tip) { var r = w.rng, ang, i;
          if (tt > 0.7 && tt < 1.35 && r() < dt * 30) { ang = r() * 6.28; spawn(w, { kind: 'ray', x: tip[0] + Math.cos(ang) * 20, y: tip[1] + Math.sin(ang) * 20, a: ang + PI, len: 7, vx: -Math.cos(ang) * 66, vy: -Math.sin(ang) * 66, life: 0.24, col: ACC.cleric, thin: true }); }
          if (ev(1.4)) { hitT(w, T, 24, true); w.flash = 0.5; spawn(w, { kind: 'halo', x: tip[0], y: tip[1], vx: 0, vy: 0, life: 0.5, col: ACC.cleric, big: true }); for (i = 0; i < 22; i++) mote(w, r() * W, 8 + r() * (FLOOR - 12), (r() - 0.5) * 10, 6 + r() * 10, 0.6 + r() * 0.7, r() < 0.3 ? HOTS.cleric : ACC.cleric); } },
        draw: function (f, w, a, T, tt, tip) { if (tt < 0.8 || tt >= 2.1) return; var n = 12, rot = tt * 0.7, i, an, c, s, len, from;
          for (i = 0; i < n; i++) { an = rot + i / n * 6.2832; c = Math.cos(an); s = Math.sin(an);
            if (tt < 1.4) { len = 3 + 5 * seg(0.8, 1.4, tt) + Math.sin(tt * 20 + i) * 1.5; gline(f, tip[0] + c * 5, tip[1] + s * 5, tip[0] + c * (5 + len), tip[1] + s * (5 + len), ACC.cleric, 1); }
            else { var u = seg(1.4, 2.1, tt); len = (i % 2 ? 46 : 84) * easeOut(Math.min(1, u * 4)); from = lerp(6, len, u * u); gline(f, tip[0] + c * from, tip[1] + s * from, tip[0] + c * len, tip[1] + s * len, u < 0.25 ? ICE : i % 2 ? ACC.cleric : HOTS.cleric, 2 * (1 - u)); } } } }
    ],
    ranger: [
      { dur: 3.4,  // Longshot
        pose: function (a, tt, T) { var wind = seg(1.1, 1.6, tt), rel = seg(1.6, 1.7, tt), rec = seg(1.9, 2.4, tt); a.pray = wind * (1 - rel); a.lean = -7 * wind * (1 - rel) + 4 * rel * (1 - rec); a.x -= 2 * wind * (1 - rec); kb(T, tt, 1.6, 6); },
        tick: function (w, a, T, tt, dt, ev, tip) { var r = w.rng, i;
          if (a.pray > 0.3 && r() < dt * 24) mote(w, tip[0] + (r() - 0.5) * 12, tip[1] + (r() - 0.5) * 8, (r() - 0.5) * 20, -24 - r() * 30, 0.4, ACC.ranger);
          if (ev(1.6)) { spawn(w, { kind: 'line', x: tip[0] - 4, y: tip[1], x2: T.x, y2: T.y - 7, vx: 0, vy: 0, life: 0.26, col: ACC.ranger, wide: true }); spawn(w, { kind: 'halo', x: tip[0], y: tip[1], vx: 0, vy: 0, life: 0.3, col: ACC.ranger }); sparks(w, T.x, T.y - 7, 10, ACC.ranger, HOTS.ranger, 1); hitT(w, T, 16);
            for (i = 0; i < 10; i++) mote(w, lerp(tip[0], T.x, r()), lerp(tip[1], T.y - 7, r()) + (r() - 0.5) * 3, 10, (r() - 0.5) * 16, 0.3 + r() * 0.3, ACC.ranger);
            for (i = 0; i < 4; i++) spawn(w, { kind: 'leaf', x: T.x - 6 + r() * 12, y: T.y - 14 + r() * 6, vx: 6 + r() * 10, vy: 6 + r() * 6, life: 1.4, col: ACC.ranger, p: r() * 6.28 }); } } },
      { dur: 3.6,  // Skyward Volley
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.8, 1.0, 1.15); a.lean = -16 * g; a.pray = g; a.x -= 2 * g; kb(T, tt, ARW[1][1], 2); kb(T, tt, ARW[3][1], -2); kb(T, tt, ARW[5][1], 5); },
        tick: function (w, a, T, tt, dt, ev, tip) { var r = w.rng, i;
          if (ev(1.0)) { for (i = 0; i < 3; i++) spawn(w, { kind: 'line', x: tip[0], y: tip[1], x2: tip[0] + 12 + i * 6, y2: -2, vx: 0, vy: 0, life: 0.18 + i * 0.04, col: ACC.ranger }); flashLight(w, tip[0], tip[1], 40, ACC.ranger, 0.25); }
          for (i = 0; i < 6; i++) if (ev(ARW[i][1])) { var ix = T0() + ARW[i][0]; sparks(w, ix, FLOOR - 2, 3, ACC.ranger, HOTS.ranger, 0); if (i % 2) hitT(w, T, i === 5 ? 9 : 6, i === 5); else flashLight(w, ix, FLOOR - 3, 30, ACC.ranger, 0.2); } },
        draw: function (f, w, a, T, tt) { for (var i = 0; i < 6; i++) { var t1 = ARW[i][1], ix = T0() + ARW[i][0], u = seg(t1 - 0.18, t1, tt);
            if (u > 0 && u < 1) { var x = ix - 10 * (1 - u), y = FLOOR - 2 - 66 * (1 - u); gline(f, x - 1.6, y - 11, x, y, ACC.ranger, 1.3); gline(f, x - 0.4, y - 3, x, y, ICE, 2); }
            else if (tt >= t1 && tt < 2.9) { if (tt > 2.6 && ((tt * 16) | 0) % 2) continue; gline(f, ix - 2, FLOOR - 8, ix, FLOOR - 2, mul(ACC.ranger, 0.75), 0.5); oset(f, ix - 3, FLOOR - 9, HOTS.ranger, 0.9); } } } },
      { dur: 3.4,  // Pounce
        pose: function (a, tt, T) { var g = hold(tt, 0.6, 0.8, 1.0, 1.3), D0 = T0() - 5 - (a.x - 11), u; a.arm = lerp(a.arm, -60, g); a.lean = 5 * g;
          if (tt >= 0.75 && tt < 0.9) a.petY = 1;
          else if (tt >= 0.9 && tt < 1.2) { u = seg(0.9, 1.2, tt); a.petX = D0 * u; a.petY = -4 * 13 * u * (1 - u); }
          else if (tt >= 1.2 && tt < 1.6) { a.petX = D0 + Math.sin(tt * 60) * 1.5; a.petY = -3 - Math.abs(Math.sin(tt * 20)) * 2; T.x += Math.sin(tt * 45) * 1.3; }
          else if (tt >= 1.6 && tt < 2.0) { u = seg(1.6, 2.0, tt); a.petX = D0 * (1 - u); a.petY = -4 * 11 * u * (1 - u); }
          kb(T, tt, 1.45, 5); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, px = a.x - 11 + (a.petX || 0), py = FLOOR - 3 + (a.petY || 0);
          function claws(d) { for (var j = 0; j < 3; j++) spawn(w, { kind: 'line', x: T0() + d * (-4 + j * 4) + d * 3, y: FLOOR - 15, x2: T0() + d * (-4 + j * 4) - d * 3, y2: FLOOR - 3, vx: 0, vy: 0, life: 0.3, col: ACC.ranger }); }
          if (((tt >= 0.9 && tt < 1.2) || (tt >= 1.6 && tt < 2.0)) && r() < dt * 50) mote(w, px - 2, py + (r() - 0.5) * 3, (r() - 0.5) * 10, -6 - r() * 8, 0.35, r() < 0.3 ? HOTS.ranger : ACC.ranger);
          if (ev(0.82)) flashLight(w, px, py, 30, ACC.ranger, 0.3);
          if (ev(1.2)) { hitT(w, T, 10); claws(1); }
          if (ev(1.45)) { hitT(w, T, 12, true); claws(-1); sparks(w, T0(), FLOOR - 7, 10, ACC.ranger, HOTS.ranger, 1); } } },
      { dur: 3.6,  // Thornsnare
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.8, 2.2, 2.5), b = hold(tt, 1.0, 1.2, 2.2, 2.4); a.sy = 1 - 0.1 * g; a.arm = lerp(a.arm, 40, g); a.pray = g * 0.7; T.sx = lerp(T.sx, 0.84, b); T.sy = lerp(T.sy, 1.08, b); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, i, x = T0();
          if (ev(0.85)) spawn(w, { kind: 'wave', x: x, y: FLOOR, vx: 0, vy: 0, life: 0.4, col: ACC.ranger, small: true });
          if (tt > 1.0 && tt < 2.2 && r() < dt * 5) spawn(w, { kind: 'leaf', x: x - 12 + r() * 24, y: FLOOR - 16 + r() * 6, vx: -3 - r() * 4, vy: 6 + r() * 4, life: 1.6, col: ACC.ranger, p: r() * 6.28 });
          if (ev(1.3) || ev(1.6)) dot(w, T, 4);
          if (ev(1.9)) { hitT(w, T, 13, true); for (i = 0; i < 9; i++) spawn(w, { kind: 'leaf', x: x - 8 + r() * 16, y: FLOOR - 6 - r() * 14, vx: (r() - 0.5) * 50, vy: -10 - r() * 20, g: 60, life: 1.2 + r() * 0.6, col: ACC.ranger, p: r() * 6.28 }); } },
        draw: function (f, w, a, T, tt) { var x0 = T0(), fl = tt >= 1.9 && tt < 2.0;
          for (var i = 0; i < 5; i++) { var hgt = (12 + ((i * 7) % 5) * 2) * easeOut(seg(0.85 + i * 0.06, 1.2 + i * 0.06, tt)) * (1 - seg(2.2, 2.5, tt)), ox = VN[i], sg = ox > 0 ? -1 : ox < 0 ? 1 : 0; if (hgt < 1) continue;
            for (var y = 0; y < hgt; y++) { var x = x0 + ox + sg * Math.round(y * y * 0.022) + Math.round(Math.sin(y * 0.6 + i * 2 + tt * 2.5) * 1.2 * (y / hgt)), top = y >= hgt - 1;
              oset(f, x, FLOOR - 1 - y, fl ? ICE : top ? HOTS.ranger : ACC.ranger, fl ? 2 : top ? 1.5 : 0.7); if (y % 4 === 2) oset(f, x + (y % 8 < 4 ? 1 : -1), FLOOR - 1 - y, mul(ACC.ranger, 0.7), 0.4); } } } }
    ],
    bard: [
      { dur: 3.4,  // Ballad
        pose: function (a, tt, T) { var st = seg(1.1, 1.3, tt) * (1 - seg(2.0, 2.3, tt)); a.arm = Math.sin(tt * 38) * 16 * st; a.pray = st; a.y -= Math.abs(Math.sin(tt * 9.5)) * 3 * st; a.lean = Math.sin(tt * 9.5) * 4 * st; kb(T, tt, 1.75, 3); kb(T, tt, 2.15, 4); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng;
          if (tt > 1.25 && tt < 2.0) { w.arcT = (w.arcT || 0) + dt; if (w.arcT > 0.13) { w.arcT = 0; spawn(w, { kind: 'arc', x: a.x + 6, y: a.y - 13, vx: 85, vy: 0, life: 0.6, col: ACC.bard }); mote(w, a.x + 4 + (r() - 0.5) * 14, a.y - 22, (r() - 0.5) * 24, -30 - r() * 24, 0.6, r() < 0.5 ? ACC.bard : HOTS.bard); } }
          if (ev(1.75) || ev(2.15)) { hitT(w, T, 6); spawn(w, { kind: 'halo', x: T.x, y: T.y - 9, vx: 0, vy: 0, life: 0.45, col: ACC.bard }); } } },
      { dur: 3.6,  // Crescendo
        pose: function (a, tt, T) { var pr = 0; for (var k = 0; k < 3; k++) if (tt >= CST[k]) { var j = 1 - seg(CST[k], CST[k] + 0.25, tt); a.arm += (k + 1) * 14 * j * Math.sin(tt * 40); a.y -= (2 + k * 2) * Math.sin(PI * seg(CST[k], CST[k] + 0.3, tt)); pr = Math.max(pr, j); }
          a.pray = pr; if (tt >= 1.6) a.lean = -9 * (1 - seg(1.6, 2.0, tt)); kb(T, tt, CHT[0], 2); kb(T, tt, CHT[1], 3); kb(T, tt, CHT[2], 8); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng; for (var k = 0; k < 3; k++) {
            if (ev(CST[k])) { for (var i = 0; i <= k; i++) spawn(w, { kind: 'note', x: a.x + 2 + r() * 10, y: a.y - 24, vx: 6 + r() * 12, vy: -18 - r() * 10, life: 1.0, col: ACC.bard, p: r() * 6 }); flashLight(w, a.x + 6, FLOOR - 13, 30 + k * 14, ACC.bard, 0.25); }
            if (ev(CHT[k])) hitT(w, T, [3, 6, 14][k], k === 2); } },
        draw: function (f, w, a, T, tt) { var cx = HX + 6, cy = FLOOR - 13;
          for (var k = 0; k < 3; k++) { var age = tt - CST[k]; if (age <= 0) continue; var R = 4 + age * CSP[k]; if (R > 78) continue; var half = 34 + k * 10, fade = seg(52, 78, R);
            (function (k2) { arcPoints(cx, cy, R - (k2 + 1), R, 90 - half, 90 + half, function (X, Y, u, v) { if (Y >= FLOOR || Y < 0) return; if (fade && bayer(X, Y) < fade) return; oset(f, X, Y, v > 0.6 ? HOTS.bard : ACC.bard, 1 + k2 * 0.4); }); })(k); } } },
      { dur: 3.8,  // Earworm
        pose: function (a, tt, T) { var st = hold(tt, 0.5, 0.7, 2.3, 2.6), dz = hold(tt, 1.1, 1.3, 2.4, 2.7); a.arm = Math.sin(tt * 24) * 10 * st; a.lean = Math.sin(tt * 4) * 4 * st; a.pray = st * 0.6; T.lean = Math.sin(tt * 6) * 10 * dz; T.x += Math.sin(tt * 3) * 2 * dz; },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng; if (ev(1.3) || ev(1.7) || ev(2.1)) { dot(w, T, 4); spawn(w, { kind: 'note', x: T.x - 4 + r() * 8, y: T.y - 16, vx: (r() - 0.5) * 14, vy: -16 - r() * 8, life: 0.9, col: ACC.bard, p: r() * 6 }); } },
        draw: function (f, w, a, T, tt) { var x0 = a.x + 9, y0 = FLOOR - 14, x1 = T0(), y1 = FLOOR - 17, front = seg(0.6, 1.1, tt), out = seg(2.3, 2.6, tt), dz = hold(tt, 1.1, 1.3, 2.4, 2.7), k, s, x;
          function wy(s2, x2) { return lerp(y0, y1, s2) + Math.sin(x2 * 0.3 - tt * 9) * 2.2 * Math.sin(PI * s2); }
          if (front > 0 && out < 1) { for (var j = 0; j < 3; j++) for (x = Math.round(x0); x <= x1; x++) { s = (x - x0) / (x1 - x0); if (s > front || s < out) continue; oset(f, x, Math.round(wy(s, x) + (j - 1) * 3), mul(ACC.bard, 0.75), 0.5); }
            for (k = 0; k < 3; k++) { s = (tt * 0.55 + k / 3) % 1; if (s > front || s < out) continue; x = lerp(x0, x1, s); noteG(f, x, wy(s, x) + 1, ACC.bard, HOTS.bard, 1.4); } }
          if (dz > 0.3) for (k = 0; k < 3; k++) { var an = tt * 5 + k * 2.094; noteG(f, T.x + Math.cos(an) * 10, FLOOR - 16 + Math.sin(an) * 3, Math.sin(an) > 0 ? HOTS.bard : ACC.bard, HOTS.bard, 1.2); } } },
      { dur: 3.4,  // Bassline
        pose: function (a, tt, T) { var dn = seg(0.95, 1.05, tt), rec = seg(1.9, 2.3, tt), u; swing(a, tt, 0.6, 0.95, 1.9, 2.3, -110, 70); a.y -= 5 * Math.sin(PI * seg(0.7, 1.0, tt)); a.sy = 1 - 0.15 * dn * (1 - seg(1.05, 1.3, tt)); a.lean = Math.sin(tt * 14) * 3 * dn * (1 - rec); a.pray = dn * (1 - rec);
          if (tt >= 1.48 && tt < 2.0) { u = seg(1.48, 2.0, tt); T.y = FLOOR - 4 * 13 * u * (1 - u); T.lean = Math.sin(u * PI) * 30; } },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng;
          if (ev(1.0)) { w.shake = 2.5; spawn(w, { kind: 'wave', x: a.x + 6, y: FLOOR, vx: 0, vy: 0, life: 0.35, col: ACC.bard, small: true }); }
          if (ev(1.48)) { hitT(w, T, 18, true); for (var i = 0; i < 3; i++) spawn(w, { kind: 'note', x: T.x - 6 + r() * 12, y: FLOOR - 14, vx: (r() - 0.5) * 30, vy: -22 - r() * 12, life: 1.0, col: ACC.bard, p: r() * 6 }); } },
        draw: function (f, w, a, T, tt) { if (tt < 1.0 || tt > 2.5) return; var x0 = HX + 10, xf = x0 + (tt - 1.0) * 115, dec = 1 - seg(1.9, 2.5, tt);
          for (var x = x0, i = 0; x < W - 6; x += 4, i++) { var e = (x - xf) / 8, hgt = Math.round(15 * Math.exp(-e * e) + (x < xf ? (2 + 3 * Math.abs(Math.sin(tt * 13 + i * 1.7))) * dec : 0));
            for (var y = 0; y < hgt; y++) for (var q = 0; q < 3; q++) oset(f, x + q, FLOOR - 1 - y, y === hgt - 1 ? HOTS.bard : ACC.bard, y === hgt - 1 ? 1.4 : 0.7); } } }
    ],
    tinker: [
      { dur: 3.4,  // Gadget Lob
        pose: function (a, tt, T) { var th = seg(1.3, 1.42, tt), wu = seg(1.05, 1.3, tt), rec = seg(1.9, 2.4, tt); a.arm = lerp(a.arm, -110, easeOut(wu)); a.arm = lerp(a.arm, 85, easeOut(th)); a.arm = lerp(a.arm, 0, rec); a.lean = -8 * wu * (1 - th) + 10 * th * (1 - rec); a.sx = 1 + 0.1 * th * (1 - rec); kb(T, tt, 1.6, 6); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, tx = T0(), ty = FLOOR - 7; w.gad = tt >= 1.38 && tt < 1.6 ? seg(1.38, 1.6, tt) : -1;
          if (ev(1.6)) { hitT(w, T, 19); spawn(w, { kind: 'line', x: a.x - 11, y: FLOOR - 27, x2: tx, y2: ty, vx: 0, vy: 0, life: 0.3, col: ACC.tinker, wide: true }); sparks(w, tx, ty, 14, ACC.tinker, HOTS.tinker, 0); bits(w, tx, ty, 14); w.shake = 3; spawn(w, { kind: 'halo', x: tx, y: ty - 2, vx: 0, vy: 0, life: 0.35, col: ACC.tinker });
            for (var i = 0; i < 5; i++) spawn(w, { kind: 'zig', x: tx, y: ty, a: -PI * (0.1 + 0.8 * r()), len: 14 + r() * 12, vx: 0, vy: 0, life: 0.22 + r() * 0.12, col: ACC.tinker, seed: (r() * 1000) | 0 }); } } },
      { dur: 3.8,  // Sentry
        pose: function (a, tt, T) { swing(a, tt, 0.5, 0.68, 0.9, 1.2, -90, 60); a.pray = hold(tt, 1.1, 1.2, 2.0, 2.2) * 0.5; for (var i = 0; i < 5; i++) kb(T, tt, SH[i], i === 4 ? 6 : 2); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, tx = HX + 22;
          if (ev(0.95)) { bits(w, tx, FLOOR - 2, 4); flashLight(w, tx, FLOOR - 4, 30, ACC.tinker, 0.3); }
          for (var i = 0; i < 5; i++) if (ev(SH[i])) { spawn(w, { kind: 'line', x: tx + 6, y: FLOOR - 4, x2: T.x - 2, y2: FLOOR - 7 + (i % 3 - 1) * 2, vx: 0, vy: 0, life: 0.1, col: ACC.tinker }); flashLight(w, tx + 6, FLOOR - 4, 26, ACC.tinker, 0.12); hitT(w, T, i === 4 ? 9 : 5, i === 4); bits(w, T.x, FLOOR - 8, 2); }
          if (ev(2.6)) bits(w, tx, FLOOR - 2, 6); },
        draw: function (f, w, a, T, tt) { if (tt < 0.74 || tt >= 2.6) return; if (tt > 2.4 && ((tt * 18) | 0) % 2) return;
          var u = seg(0.74, 0.95, tt), x = Math.round(lerp(HX + 10, HX + 22, u)), y = Math.round(FLOOR - 1 - 18 * (1 - u * u) - 3 * Math.sin(PI * seg(0.95, 1.1, tt))), rc = 0, dim = mul(ACC.tinker, 0.5);
          for (var i = 0; i < 5; i++) if (tt >= SH[i] && tt < SH[i] + 0.07) rc = 1;
          orect(f, x - 2, y - 4, 5, 3, dim, 0.3); oset(f, x - 3, y, dim, 0.3); oset(f, x - 2, y - 1, dim, 0.3); oset(f, x + 3, y, dim, 0.3); oset(f, x + 2, y - 1, dim, 0.3); oset(f, x, y - 5, HOTS.tinker, 1.6); orect(f, x + 3 - rc, y - 3, 3, 1, ACC.tinker, 1);
          if (rc) odisc(f, x + 7, y - 3, 1.5, ICE, 2.5); } },
      { dur: 3.8,  // Scan Beam
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.8, 2.1, 2.4), mv = easeOut(seg(0.6, 1.0, tt)) * (1 - sstep(2.05, 2.45, tt)); a.arm = lerp(a.arm, -75, g); a.pray = g * 0.6; a.petX = (T0() - (a.x - 11)) * mv; a.petY = -12 * mv; if (tt >= 1.05 && tt < 1.95) T.x += Math.sin(tt * 40); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, bx = T0() + Math.sin((tt - 1.05) * 8.8) * 8;
          if (tt >= 1.05 && tt < 1.95 && r() < dt * 26) spawn(w, { kind: 'spark', x: bx, y: FLOOR - 2, vx: (r() - 0.5) * 80, vy: -30 - r() * 50, g: 300, floor: 0.4, life: 0.3 + r() * 0.3, col: ACC.tinker, hot: HOTS.tinker });
          if (ev(1.25) || ev(1.55) || ev(1.85)) { hitT(w, T, 6); bits(w, T.x, FLOOR - 8, 4); } },
        draw: function (f, w, a, T, tt) { if (tt < 1.05 || tt >= 1.95) return; var x0 = T0(), bx = x0 + Math.sin((tt - 1.05) * 8.8) * 8, top = FLOOR - 35 + Math.round(Math.sin(w.time * 3.2) * 2), sy = FLOOR - 2 - (((tt - 1.05) * 30) % 14);
          gline(f, x0 - 1, top, bx - 1, FLOOR - 1, ACC.tinker, 1.1); gline(f, x0 + 1, top, bx + 1, FLOOR - 1, ACC.tinker, 1.1); gline(f, x0, top, bx, FLOOR - 1, HOTS.tinker, 2); orect(f, Math.round(bx) - 4, FLOOR - 1, 9, 1, HOTS.tinker, 1.5);
          gline(f, x0 - 10, sy, x0 + 10, sy, ACC.tinker, 0.8); oset(f, x0 - 11, sy - 1, HOTS.tinker, 1); oset(f, x0 + 11, sy - 1, HOTS.tinker, 1); oset(f, x0 - 11, sy + 1, HOTS.tinker, 1); oset(f, x0 + 11, sy + 1, HOTS.tinker, 1); } },
      { dur: 3.4,  // Arc Welder
        pose: function (a, tt, T) { var g = hold(tt, 0.7, 0.95, 1.85, 2.2); a.arm = lerp(a.arm, 75, g); a.lean = 7 * g; a.x += 3 * g; a.pray = g; if (tt >= 1.0 && tt < 1.8) { T.x += (hash2((tt * 40) | 0, 5) - 0.5) * 3; T.sy *= 1 + 0.08 * Math.sin(tt * 50); } kb(T, tt, 1.8, 7); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, i;
          if (tt >= 1.0 && tt < 1.8 && r() < dt * 16) spawn(w, { kind: 'zig', x: T.x, y: FLOOR - 7, a: -PI * r(), len: 8 + r() * 10, vx: 0, vy: 0, life: 0.14, col: ACC.tinker, seed: (r() * 1000) | 0 });
          if (ev(1.0) || ev(1.25) || ev(1.5)) hitT(w, T, 5);
          if (ev(1.8)) { hitT(w, T, 21, true); spawn(w, { kind: 'halo', x: T.x, y: FLOOR - 9, vx: 0, vy: 0, life: 0.4, col: ACC.tinker }); bits(w, T.x, FLOOR - 7, 14); for (i = 0; i < 6; i++) spawn(w, { kind: 'zig', x: T.x, y: FLOOR - 7, a: -PI * (0.05 + 0.9 * r()), len: 14 + r() * 14, vx: 0, vy: 0, life: 0.22 + r() * 0.12, col: ACC.tinker, seed: (r() * 1000) | 0 }); } },
        draw: function (f, w, a, T, tt, tip) { if (tt < 1.0 || tt >= 1.8) return; var fr = (tt * 30) | 0;
          for (var b = 1; b >= 0; b--) { if (hash2(fr, 40 + b) < 0.15) continue; var x = tip[0], y = tip[1], n = 7;
            for (var i = 1; i <= n; i++) { var s = i / n, nx = lerp(tip[0], T.x - 2, s), ny = lerp(tip[1], FLOOR - 8, s) + (i < n ? (hash2(fr * 7 + i, 60 + b) - 0.5) * (b ? 16 : 8) : 0); gline(f, x, y, nx, ny, b ? ACC.tinker : ICE, b ? 1.1 : 2.2); x = nx; y = ny; } }
          odisc(f, tip[0], tip[1], 1.5, ICE, 2); } }
    ],
    witch: [
      { dur: 3.4,  // Hex Swarm
        pose: function (a, tt, T) { castPose(a, tt, true); kb(T, tt, 1.6, 4); },
        tick: function (w, a, T, tt, dt, ev, tip) { var r = w.rng, tx = T0(), ty = FLOOR - 7, i;
          if (tt > 0.95 && tt < 1.45 && r() < dt * 30) spawn(w, { kind: 'wisp', x: tip[0], y: tip[1] + 2, vx: (r() - 0.5) * 90, vy: -30 - r() * 60, drag: 0.94, life: 2, col: r() < 0.3 ? HOTS.witch : ACC.witch, p: r() * 6.28, home: { after: 0.1, x: function () { return tx; }, y: function () { return ty; }, speed: 150 } });
          if (ev(1.6)) { hitT(w, T, 13); spawn(w, { kind: 'halo', x: tx, y: ty - 2, vx: 0, vy: 0, life: 0.55, col: ACC.witch }); spawn(w, { kind: 'wave', x: tx, y: FLOOR, vx: 0, vy: 0, life: 0.45, col: ACC.witch, small: true }); for (i = 0; i < 12; i++) mote(w, tx + (r() - 0.5) * 16, ty + 4, (r() - 0.5) * 30, -20 - r() * 60, 0.5 + r() * 0.5, ACC.witch); } },
        draw: function (f, w, a, T, tt) { if (tt < 1.6 || tt >= 2.4) return; var u = seg(1.6, 2.4, tt), R = 9 + 5 * easeOut(u); if (u > 0.7 && ((tt * 16) | 0) % 2) return; ell(f, T.x, FLOOR - 8, R, R * 0.75, u < 0.2 ? HOTS.witch : ACC.witch, 1.2 * (1 - u), 7, tt * 2); } },
      { dur: 3.8,  // Pinprick
        pose: function (a, tt, T) { var g = hold(tt, 0.4, 0.7, 2.3, 2.6); a.arm = lerp(a.arm, -35, g); a.pray = g * 0.5; for (var i = 0; i < 3; i++) kb(T, tt, PINS[i][0], i === 2 ? 6 : 3); },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng; for (var i = 0; i < 3; i++) if (ev(PINS[i][0])) { var c = Math.cos(PINS[i][1]), s = Math.sin(PINS[i][1]), x = T0(), y = FLOOR - 7; hitT(w, T, [5, 5, 12][i], i === 2); spawn(w, { kind: 'line', x: x + c * 13, y: y + s * 13, x2: x - c * 5, y2: y - s * 5, vx: 0, vy: 0, life: 0.3, col: ACC.witch, wide: i === 2 });
            for (var q = 0; q < 4; q++) spawn(w, { kind: 'smoke', x: x + (r() - 0.5) * 10, y: y - r() * 6, vx: 0, vy: -10 - r() * 10, life: 0.8, col: ACC.witch, p: r() * 6.28 }); } },
        draw: function (f, w, a, T, tt) { var g = hold(tt, 0.4, 0.7, 2.3, 2.6); if (g <= 0.05) return; var jk = 0, i; for (i = 0; i < 3; i++) if (tt >= PINS[i][0] && tt < PINS[i][0] + 0.1) jk = 1;
          var cx = HX + 18 - jk, cy = FLOOR - 27 + Math.round(Math.sin(tt * 3) * 1.5), x1 = T.x - 6, y1 = FLOOR - 10, n = Math.round(x1 - cx - 8);
          for (i = 0; i < n; i += 1) { if ((i + ((tt * 14) | 0)) % 4) continue; var s = i / n; oset(f, cx + 7 + i, Math.round(lerp(cy, y1, s) - Math.sin(s * PI) * 4), mul(ACC.witch, 0.6), 0.3 * g); }
          stampF(f, DOLL, cx - 5, cy - 8, 2, { o: [mul(ACC.witch, 0.8), 0.6], O: [HOTS.witch, 1.4] }, 1 - g);
          for (i = 0; i < 3; i++) { var u = seg(PINS[i][0] - 0.08, PINS[i][0], tt); if (u <= 0 || tt > 2.3) continue; var c = Math.cos(PINS[i][1]), sn = Math.sin(PINS[i][1]), d0 = lerp(18, 3, u); gline(f, cx + c * d0, cy + sn * d0, cx + c * (d0 + 6), cy + sn * (d0 + 6), BONE, 1); oset(f, Math.round(cx + c * (d0 + 7)), Math.round(cy + sn * (d0 + 7)), ICE, 2.2); } } },
      { dur: 3.8,  // Soul Siphon
        pose: function (a, tt, T) { var g = hold(tt, 0.6, 0.9, 2.1, 2.5), q = seg(0.9, 2.0, tt) * (1 - seg(2.2, 2.8, tt)); a.arm = lerp(a.arm, 35, g); a.lean = -5 * g; a.pray = g; T.sx *= 1 - 0.2 * q; T.sy *= 1 - 0.2 * q; },
        tick: function (w, a, T, tt, dt, ev, tip) { var r = w.rng, tp = [tip[0], tip[1]];
          if (tt > 0.9 && tt < 2.0 && r() < dt * 26) spawn(w, { kind: 'wisp', x: T.x + (r() - 0.5) * 12, y: FLOOR - 4 - r() * 10, vx: (r() - 0.5) * 40, vy: -40 - r() * 40, drag: 0.94, life: 2, col: r() < 0.3 ? HOTS.witch : ACC.witch, p: r() * 6.28, home: { after: 0.08, x: function () { return tp[0]; }, y: function () { return tp[1]; }, speed: 110 } });
          if (ev(1.2) || ev(1.5) || ev(1.8)) { dot(w, T, 4); pop(w, a.x - 2, FLOOR - 38, '+4', { col: ACC.witch, scale: 2, life: 0.8 }); }
          if (ev(2.05)) { spawn(w, { kind: 'halo', x: tip[0], y: tip[1], vx: 0, vy: 0, life: 0.5, col: ACC.witch }); flashLight(w, tip[0], tip[1], 60, ACC.witch, 0.4); } },
        draw: function (f, w, a, T, tt, tip) { if (tt < 0.9 || tt >= 2.05) return; var x1 = T.x, y1 = FLOOR - 8, n = Math.round(Math.abs(x1 - tip[0])) + 10, k = Math.min(seg(0.9, 1.05, tt), 1);
          for (var i = 0; i <= n; i++) { var s = i / n; if (s > k) break; if ((((s * 22 - tt * 10) % 1) + 1) % 1 < 0.35) continue; oset(f, Math.round(lerp(x1, tip[0], s)), Math.round(lerp(y1, tip[1], s) + Math.sin(s * 9 - tt * 9) * 3 * Math.sin(PI * s)), s > 0.8 ? HOTS.witch : ACC.witch, 0.9); } } },
      { dur: 3.8,  // Big Juju
        pose: function (a, tt, T) { var g = hold(tt, 0.5, 0.8, 1.9, 2.3); a.arm = lerp(a.arm, -105, g); a.pray = g; a.lean = -4 * g; if (tt >= 1.6 && tt < 2.0) { var k = 1 - easeOut(seg(1.6, 2.0, tt)); T.sy -= 0.35 * k; T.sx += 0.3 * k; } },
        tick: function (w, a, T, tt, dt, ev) { var r = w.rng, x = T0(), i, top = FLOOR - 56 + 26 * easeIn(seg(1.5, 1.6, tt));
          if (tt > 0.8 && tt < 2.0 && r() < dt * 16) spawn(w, { kind: 'smoke', x: x - 7 + r() * 14, y: top + r() * 4, vx: -2, vy: -9 - r() * 6, life: 1.0, col: ACC.witch, p: r() * 6.28 });
          if (ev(0.8)) flashLight(w, x, FLOOR - 48, 50, ACC.witch, 0.4);
          if (ev(1.6)) { hitT(w, T, 31, true); spawn(w, { kind: 'wave', x: x, y: FLOOR, vx: 0, vy: 0, life: 0.45, col: ACC.witch }); for (i = 0; i < 14; i++) mote(w, x + (r() - 0.5) * 20, FLOOR - 4, (r() - 0.5) * 60, -20 - r() * 60, 0.5 + r() * 0.5, ACC.witch); } },
        draw: function (f, w, a, T, tt) { var ap = seg(0.8, 1.05, tt), gone = seg(1.8, 2.15, tt); if (ap <= 0 || gone >= 1) return;
          var fade = Math.max(1 - ap, gone), drop = easeIn(seg(1.5, 1.6, tt)), top = Math.round(lerp(FLOOR - 56 + Math.sin(tt * 4) * 1.5, FLOOR - 30, drop)), open = easeOut(seg(1.2, 1.45, tt)) * (1 - seg(1.58, 1.62, tt)), x = T0() - 7, cols = { '#': [mul(ACC.witch, 0.78), 0.5], o: [HOTS.witch, 1.6] };
          stampF(f, SKULL, x, top, 2, cols, fade); stampF(f, JAW, x, top + 14 + Math.round(open * 6), 2, cols, fade); } }
    ]
  };
  var AB = opt.ab ? ABIL[opt.card][opt.ab - 1] : null;
  function abPoses(w) {
    var h = opt.card, tt = w.time % AB.dur, P = { bat: { alive: false } }, i, q = Math.sin(w.time * 7);
    for (i = 0; i < ALL.length; i++) P[ALL[i]] = { x: -99, y: FLOOR, smear: -1, charge: 0, wind: 0, pray: 0 };
    var a = { x: HX, y: FLOOR, sx: 1, sy: 1, lean: 0, head: Math.sin(w.time * 4.6) > 0.3 ? 1 : 0, arm: Math.sin(w.time * 3) * 4, weapon: 0 };
    var T = { x: T0(), y: FLOOR, sx: 1 - 0.06 * q, sy: 1 + 0.07 * q, lean: 0, alive: true };
    a = AB.pose(a, tt, T, w) || a;
    if (a.charge === undefined) a.charge = 0; if (a.wind === undefined) a.wind = 0; if (a.pray === undefined) a.pray = 0; if (a.smear === undefined) a.smear = -1;
    P[h] = a; P.slime = T; P.tt = tt; P.TX = T0(); return P;
  }
  function abTick(w, P, dt) {
    var h = opt.card, tt = P.tt, prev = w.prevTT === undefined ? tt : w.prevTT; w.prevTT = tt; if (tt < prev) prev = -1;
    w.gad = -1;
    AB.tick(w, P[h], P.slime, tt, dt, function (time) { return prev < time && tt >= time; }, w.lastTip || [P[h].x + 6, P[h].y - 28]);
  }
  function abDraw(f, w, P) {
    var h = opt.card, a = P[h], i, p; OWN = IDS[h];
    for (i = 0; i < w.parts.length; i++) { p = w.parts[i]; if (p.kind === 'dart') { gline(f, p.x - p.vx * 0.05, p.y - p.vy * 0.05, p.x, p.y, p.col, 1.2); star(f, p.x, p.y, p.col, 1.4); } }
    if (AB.draw) AB.draw(f, w, a, P.slime, P.tt, a._tip || [a.x + 6, a.y - 28]);
    OWN = 0;
  }

  function sparks(w, x, y, n, col, hot, dir) {
    var r = w.rng; for (var i = 0; i < n; i++) { var a = -Math.PI * (0.08 + r() * 0.84), v = 60 + r() * 150; spawn(w, { kind: 'spark', x: x, y: y, vx: Math.cos(a) * v + (dir || 0) * 40, vy: Math.sin(a) * v, g: 420, floor: 0.45, life: 0.4 + r() * 0.8, col: col, hot: hot }); }
  }
  S.on = function (w, e, P) {
    if (solo) return;
    var r = w.rng, i, a, T = P[e.who], x, y, col, by = e.magic ? 'mage' : e.by || 'knight';
    if (e.kind === 'hit') {
      x = T.x; y = T.y - (e.who === 'bat' ? 12 : e.who === 'slime' ? 7 : 16); col = e.hero ? PINK : ACC[by];
      for (i = 0; i < (e.crit ? 12 : 7); i++) { a = r() * 6.28; spawn(w, { kind: 'ray', x: x, y: y, a: a, len: (e.crit ? 16 : 9) + r() * (e.crit ? 20 : 10), vx: 0, vy: 0, life: 0.16 + r() * 0.14, col: col }); }
      if (opt.gritty) sparks(w, x, y, e.crit ? 30 : 12, col, HOTS[by] || ICE, e.hero ? -1 : 1);
      else for (i = 0; i < (e.crit ? 22 : 9); i++) { a = r() * 6.28; var v = 40 + r() * 130; spawn(w, { kind: 'mote', x: x, y: y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, drag: 0.9, life: 0.3 + r() * 0.5, col: col }); }
      flashLight(w, x, y, e.crit ? 110 : 60, col, e.crit ? 0.4 : 0.22);
      pop(w, x + (e.by === 'rogue' ? -6 : 0), y - 12, e.dmg + (e.crit ? '!' : ''), { col: e.crit ? HOT : col, scale: e.crit ? 3 : 2, life: 1.0 });
      if (e.magic) { spawn(w, { kind: 'pillar', x: x, y: y, vx: 0, vy: 0, life: 0.28, col: ACC.mage }); w.beam = 0.3; }
      if (e.crit) { w.shake = 5; w.freeze = 0.1; w.flash = 0.35; spawn(w, { kind: 'cut', x: x, y: y, vx: 0, vy: 0, life: 0.3, col: HOT }); spawn(w, { kind: 'halo', x: x, y: y, vx: 0, vy: 0, life: 0.45, col: ACC[by], big: true }); }
      w.hitFlash = { who: e.who, t: 0.08 };
    } else if (e.kind === 'heal') {
      x = T.x; y = T.y; col = ACC.cleric;
      for (i = 0; i < 22; i++) spawn(w, { kind: 'mote', x: x + (r() - 0.5) * 22, y: y - r() * 8, vx: 0, vy: -30 - r() * 50, life: 0.5 + r() * 0.5, col: col });
      spawn(w, { kind: 'wave', x: x, y: FLOOR, vx: 0, vy: 0, life: 0.4, col: col, small: true });
      spawn(w, { kind: 'halo', x: x, y: y - 14, vx: 0, vy: 0, life: 0.5, col: col });
      flashLight(w, x, y - 14, 60, col, 0.4); pop(w, x + 12, y - 34, '+' + e.dmg, { col: col, scale: 2, life: 1.0 });
    } else if (e.kind === 'death') {
      x = T.x; y = T.y - (e.who === 'bat' ? 12 : 6); col = e.who === 'slime' ? ACID : PINK;
      for (i = 0; i < 34; i++) spawn(w, { kind: 'wisp', x: x + (r() - 0.5) * 16, y: y + (r() - 0.5) * 12, vx: (r() - 0.5) * 50, vy: -10 - r() * 50, g: -20, drag: 0.94, life: 3, col: col, p: r() * 6.28, home: { after: 0.55 + r() * 0.7, x: function () { return w.poses.knight.x; }, y: function () { return w.poses.knight.y - 16; }, speed: 120 } });
      for (i = 0; i < 4; i++) spawn(w, { kind: 'gold', x: x, y: y, vx: (r() - 0.5) * 110, vy: -110 - r() * 70, g: 480, floor: 0.5, r: 2, life: 3, home: { after: 0.9 + i * 0.08, x: function () { return w.poses.knight.x; }, y: function () { return w.poses.knight.y - 14; }, speed: 160 } });
      for (i = 0; i < 14; i++) { a = r() * 6.28; spawn(w, { kind: 'shard', x: x, y: y, vx: Math.cos(a) * (40 + r() * 80), vy: Math.sin(a) * (40 + r() * 80) - 30, g: 300, life: 0.5 + r() * 0.4 }); }
      if (opt.gritty) for (i = 0; i < 40; i++) { a = -Math.PI * r(); v = 30 + r() * 150; spawn(w, { kind: 'goo', x: x + (r() - 0.5) * 10, y: y, vx: Math.cos(a) * v, vy: Math.sin(a) * v - 30, g: 480, floor: 'stick', life: 2.6 + r() * 2.4, col: col }); }
    } else if (e.kind === 'land') {
      spawn(w, { kind: 'wave', x: P.knight.x, y: FLOOR, vx: 0, vy: 0, life: 0.35, col: ACC.knight }); w.shake = Math.max(w.shake, 3);
      for (i = 0; i < 10; i++) spawn(w, { kind: 'shard', x: P.knight.x + (r() - 0.5) * 20, y: FLOOR - 1, vx: (r() - 0.5) * 120, vy: -30 - r() * 70, g: 320, life: 0.4 + r() * 0.3 });
      if (opt.gritty) sparks(w, P.knight.x, FLOOR - 2, 14, ACC.knight, HOT, 0);
    } else if (e.kind === 'cast') { flashLight(w, MX + 18, FLOOR - 28, 60, ACC.mage, 0.2); w.beam = 0.45; }
  };
  S.tick = function (w, P, dt) {
    var r = w.rng, i, h;
    if (opt.card) { P = w.poses = cardPoses(w); if (AB) abTick(w, P, dt); else cardTick(w, P, dt); }
    if (opt.roster) {
      P = w.poses = rosterPoses(w);
      if (P.turn !== w.lastTurn) { w.lastTurn = P.turn; h = HEROES[P.turn]; var bx = P[h].x + 5, by = FLOOR - 34;
        for (i = 0; i < 9; i++) { var ra = r() * 6.28; spawn(w, { kind: 'ray', x: bx, y: by, a: ra, len: 8 + r() * 10, vx: 0, vy: 0, life: 0.2 + r() * 0.15, col: ACC[h] }); }
        for (i = 0; i < 16; i++) { ra = r() * 6.28; var rv = 30 + r() * 90; spawn(w, { kind: 'spark', x: bx, y: by, vx: Math.cos(ra) * rv, vy: Math.sin(ra) * rv - 30, g: 300, floor: 0.45, life: 0.5 + r() * 0.7, col: ACC[h], hot: HOTS[h] }); }
        flashLight(w, bx, by, 70, ACC[h], 0.45); }
    }
    idleTick(w, P, dt);
    w.beam = Math.max(0, w.beam - dt); if (w.hitFlash) { w.hitFlash.t -= dt; if (w.hitFlash.t <= 0) w.hitFlash = null; }
    if (!solo && P.mage.charge > 0 && r() < dt * 30) { var a = r() * 6.28; spawn(w, { kind: 'ray', x: MX + 10 + Math.cos(a) * 26, y: FLOOR - 34 + Math.sin(a) * 26, a: a + Math.PI, len: 8, vx: -Math.cos(a) * 70, vy: -Math.sin(a) * 70, life: 0.25, col: ACC.mage, thin: true }); }
    if (!solo && P.knight.wind > 0.1 && r() < dt * 30) spawn(w, { kind: 'mote', x: P.knight.x + (r() - 0.5) * 26, y: FLOOR - r() * 6, vx: 0, vy: -50 - r() * 60, life: 0.45, col: ACC.knight });
    if (!solo && P.cleric.pray > 0.3 && r() < dt * 24) spawn(w, { kind: 'mote', x: CX + 6 + (r() - 0.5) * 10, y: FLOOR - 30 - r() * 6, vx: (r() - 0.5) * 20, vy: -30 - r() * 30, life: 0.4, col: ACC.cleric });
    for (i = 0; i < w.torches.length; i++) if (r() < dt * 7) spawn(w, { kind: 'spark', x: w.torches[i][0] + (r() - 0.5) * 3, y: w.torches[i][1] - 3, vx: (r() - 0.5) * 14, vy: -20 - r() * 26, g: -8, life: 0.7 + r() * 0.8, col: FLORA, hot: FLORA2 });
    if (P.bard && P.bard.x > 0) { w.noteT = (w.noteT || 0) + dt; if (w.noteT > 0.55) { w.noteT = 0; spawn(w, { kind: 'note', x: P.bard.x + 2 + r() * 10, y: P.bard.y - 24, vx: 6 + r() * 8, vy: -16 - r() * 8, life: 1.1, col: ACC.bard, p: r() * 6 }); } }
    // cloth: each hero trails a chain that follows its anchor with lag
    for (var hi = 0; hi < w.rib.length; hi++) {
      h = w.rib[hi].h; var R = w.rib[hi].R, n = w.rib[hi].n, a0 = P[h], ax = a0.x + R.dx, ay = a0.y + R.dy + (a0.head || 0);
      if (w.first) for (i = 0; i < n.length; i++) { n[i][0] = ax - i * R.step; n[i][1] = ay + i * 0.5; }
      n[0][0] = ax; n[0][1] = ay;
      for (i = 1; i < n.length; i++) {
        var tx = n[i - 1][0] - R.step, ty = n[i - 1][1] + 0.5 + Math.sin(w.time * 5 - i * 0.8 + R.n) * (0.5 + i * 0.12), f = 1 - Math.pow(0.0000001, dt * (1 - i * 0.03));
        n[i][0] = lerp(n[i][0], tx, f); n[i][1] = lerp(n[i][1], ty, f);
        var dx = n[i][0] - n[i - 1][0], dy = n[i][1] - n[i - 1][1], d = Math.sqrt(dx * dx + dy * dy) || 1, mxl = R.step * 1.5; if (d > mxl) { n[i][0] = n[i - 1][0] + dx / d * mxl; n[i][1] = n[i - 1][1] + dy / d * mxl; }
      }
    }
    w.first = false;
    w.ghostT = (w.ghostT || 0) + dt;
    if (!opt.roster && w.ghostT > 0.04) { var who = (P.knight.air || P.knight.smear >= 0) ? 'knight' : P.rogue.dash ? 'rogue' : null; if (AB && P[opt.card].trail) who = opt.card; if (who) { w.ghostT = 0; w.ghosts.push({ who: who, p: JSON.parse(JSON.stringify(P[who], function (k2, v) { return k2[0] === '_' ? undefined : v; })), age: 0 }); } }
    for (i = w.ghosts.length - 1; i >= 0; i--) { w.ghosts[i].age += dt; if (w.ghosts[i].age > 0.22) w.ghosts.splice(i, 1); }
  };
  // What each hero does while standing still: drawn over the sprite, placed through its own matrices.
  function drawHeroH(f, spr, a, id, shade, tip) {
    drawHero(f, spr, a, id, shade, tip);
    var base = baseM(spr, a), am = partM(spr, 'arm', base, a.arm || 0, 0, a.head || 0);
    a._base = base; a._hm = mMul(base, mT(0, a.head || 0)); a._wm = partM(spr, 'weapon', am, a.weapon || 0);
  }
  function at(m, x, y) { var p = mApply(m, x + 0.5, y + 0.5); return [Math.floor(p[0]), Math.floor(p[1])]; }
  function idleFx(f, w, h, a, t) {
    var col = ACC[h], hot = HOTS[h], p, i, q, tp = a._tip, busy = (a.pray || 0) + (a.charge || 0);
    if (h === 'knight') {  // a glint runs up the blade's edge
      var g = (t % 2.6) / 0.45; if (g < 1) { p = at(a._wm, 21, Math.round(lerp(20, 2, g))); oset(f, p[0], p[1], [1, 1, 1], 2.2); }
    } else if (h === 'mage') {  // stars in the hat and robe, two motes round the orb
      var ST = [[a._hm, 16, 4, 0], [a._hm, 14, 7, 2.1], [a._base, 11, 24, 1.2], [a._base, 18, 27, 3.3], [a._base, 12, 28, 5.1], [a._base, 15, 25, 0.6], [a._base, 19, 23, 2.7]];
      for (i = 0; i < ST.length; i++) { q = Math.sin(t * 1.7 + ST[i][3] * 2.3); if (q > 0.1) { p = at(ST[i][0], ST[i][1], ST[i][2]); oset(f, p[0], p[1], q > 0.8 ? hot : mul(col, 0.5 + 0.5 * q), q > 0.8 ? 0.9 : 0.25); } }
      for (i = 0; i < 2; i++) { q = t * 2.6 + i * Math.PI; oset(f, Math.floor(tp[0]) + Math.round(Math.cos(q) * 6), Math.floor(tp[1]) + Math.round(Math.sin(q) * 2.4), i ? col : hot, 1.0); }
    } else if (h === 'rogue') {  // a glint on the blade
      var g2 = ((t + 1.1) % 3.1) / 0.3; if (g2 < 1) { p = at(a._wm, Math.round(lerp(19, 20, g2)), Math.round(lerp(18, 11, g2))); oset(f, p[0], p[1], [1, 1, 1], 2.0); }
    } else if (h === 'cleric') {  // four sparks wheel round the sun
      for (i = 0; i < 4; i++) { q = t * 0.9 + i * Math.PI / 2; oset(f, Math.floor(tp[0] + Math.cos(q) * 7), Math.floor(tp[1] + Math.sin(q) * 7), i % 2 ? col : hot, 0.9 + busy); }
    } else if (h === 'ranger') {  // fireflies keep it company
      for (i = 0; i < 3; i++) { q = t * (0.9 + i * 0.23) + i * 2.4; if (Math.sin(t * 2.2 + i * 1.9) > -0.35) padd(f.emit, a.x - 2 + Math.cos(q) * (12 + i * 3), a.y - 16 + Math.sin(q * 1.6) * (8 + i * 2), col, 1.5); }
    } else if (h === 'tinker') {  // the pack's lamp blinks, the drone's blades spin
      p = at(a._base, 7, 14); if ((t % 1.3) > 0.3) oset(f, p[0], p[1], DIMS[h], 0.2);
      var dx = Math.round(a.x) - 15 + Math.round(a.petX || 0), dy = FLOOR - 31 + Math.round(a.petY || 0) + Math.round(Math.sin(t * 3.2) * 2) + 2, fl = ((t * 22) | 0) % 2;
      for (i = fl ? 1 : 0; i <= (fl ? 2 : 3); i++) { oset(f, dx + 4 - i, dy, col, 0.9); oset(f, dx + 4 + i, dy, col, 0.9); }
    } else if (h === 'witch') {  // three spirits circle the skull
      for (i = 0; i < 3; i++) for (q = 0; q < 4; q++) { var an = t * 2.1 + i * 2.094 - q * 0.26, wx = tp[0] + Math.cos(an) * 8, wy = tp[1] + 2 + Math.sin(an) * 3.6 + Math.sin(t * 1.3 + i) * 1.5; oset(f, Math.floor(wx), Math.floor(wy), q === 0 ? hot : mul(col, 1 - q * 0.25), q === 0 ? 1.8 : 0.9 - q * 0.2); }
    }
  }
  function idleTick(w, P, dt) {
    var r = w.rng, tp, a;
    for (var hi = 0; hi < HEROES.length; hi++) {
      var h = HEROES[hi]; tp = w.tips[h]; a = P[h]; if (!tp || !a || a.x < 0) continue;
      if (h === 'knight' && r() < dt * 5) spawn(w, { kind: 'spark', x: tp[0] + r() * 2, y: tp[1] + r() * 18, vx: 4 + r() * 10, vy: -14 - r() * 18, g: -30, life: 0.5 + r() * 0.5, col: ACC[h], hot: HOTS[h] });
      if (h === 'cleric' && r() < dt * 3) spawn(w, { kind: 'mote', x: tp[0] + (r() - 0.5) * 8, y: tp[1] + 2, vx: (r() - 0.5) * 6, vy: -10 - r() * 10, life: 0.9, col: ACC[h] });
      if (h === 'tinker' && r() < dt * 0.9) for (var k = 0; k < 4; k++) spawn(w, { kind: 'spark', x: a.x - 9, y: a.y - 14, vx: -10 - r() * 40, vy: -30 - r() * 50, g: 300, floor: 0.4, life: 0.4 + r() * 0.4, col: ACC[h], hot: HOTS[h] });
      if (false) spawn(w, { kind: 'bit', d: r() < 0.5, x: a.x - 14 + r() * 26, y: a.y - 6 - r() * 26, vx: 0, vy: -8 - r() * 8, life: 1.2 + r() * 0.8, col: ACC[h] });
      if (h === 'rogue' && r() < dt * 1.3) spawn(w, { kind: 'goo', x: tp[0] + 1, y: tp[1] + 8, vx: 0, vy: 0, g: 300, floor: 'stick', life: 1.5, col: ACC[h] });
      if (h === 'ranger' && r() < dt * 0.9) spawn(w, { kind: 'leaf', x: a.x - 10 + r() * 16, y: a.y - 30 + r() * 6, vx: -3 - r() * 4, vy: 8 + r() * 4, life: 2.2, col: ACC[h], p: r() * 6.28 });
      if (h === 'cleric' && r() < dt * 1.1) spawn(w, { kind: 'glint', x: Math.round(a.x - 6 + r() * 14), y: Math.round(a.y - 30 + r() * 24), vx: 0, vy: 0, life: 0.4, col: ACC[h] });
      if (h === 'witch' && r() < dt * 3) spawn(w, { kind: 'smoke', x: a.x - 3 + r() * 6, y: a.y - 31, vx: -2, vy: -9 - r() * 5, life: 1.5, col: ACC[h], p: r() * 6.28 });
      if (h === 'mage' && r() < dt * 0.45) spawn(w, { kind: 'ray', thin: true, x: a.x - 16 + r() * 18, y: a.y - 46 + r() * 8, a: 0.5, len: 7, vx: 62, vy: 34, life: 0.32, col: ACC[h] });
      if (h === 'rogue' && r() < dt * 4) spawn(w, { kind: 'shard', x: a.x - 4 + (r() - 0.5) * 10, y: a.y - 4 - r() * 10, vx: -6 - r() * 8, vy: -8 - r() * 10, life: 0.5 + r() * 0.3 });
    }
  }
  function gline(f, x0, y0, x1, y1, col, glow) { oline(f, Math.round(x0), Math.round(y0), Math.round(x1), Math.round(y1), col, glow); }
  function smearArc(f, a, from, to, r1, colA, colB) {
    if (!(a.smear >= 0)) return; var a1e = lerp(from, to, clamp(a.smear * 2.2, 0, 1)), a0e = lerp(from, to, clamp(a.smear * 1.25 - 0.25, 0, 1));
    if (a1e - a0e > 2) arcPoints(Math.round(a._shoulder[0]), Math.round(a._shoulder[1]), r1 - 3, r1, a0e, a1e, function (X, Y, uu, v) { if (v < (1 - uu) * 0.8) return; oset(f, X, Y, v > 0.55 ? colB : colA, 0.9 + uu * 1.2); });
  }
  S.draw = function (w, P) {
    var f = w.frame, i, p, u, x, y, t = w.time, h;
    if (opt.roster) P = w.poses || rosterPoses(w);
    if (opt.card) P = w.poses || cardPoses(w);
    f.col.set(w.bg.col); f.solid.set(w.bg.solid); f.own.fill(0); OWN = 0;
    for (y = 0; y < FLOOR; y++) for (x = 0; x < W; x++) {
      var q = (y * W + x) * 3; if (f.solid[y * W + x]) continue;
      var sx = x + y * 0.55, sh = Math.max(0, Math.sin(sx * 0.043 + 1.9 + Math.sin(t * 0.2) * 0.3)) * Math.max(0, Math.sin(sx * 0.017 + 0.5)); sh = sh > 0.62 ? 0.07 : sh > 0.4 ? 0.035 : 0;
      var fg = clamp((y - (FLOOR - 26)) / 26, 0, 1); fg = fg * fg * (0.10 + 0.07 * Math.sin(x * 0.045 + t * 0.5) * Math.sin(x * 0.021 - t * 0.3));
      f.col[q] += (sh + fg) * A.fog[0]; f.col[q + 1] += (sh + fg) * A.fog[1]; f.col[q + 2] += (sh + fg) * A.fog[2];
    }
    for (i = 0; i < w.shrooms.length; i++) { var m = w.shrooms[i], pl = 0.8 + 0.3 * Math.sin(t * 1.6 + i * 2); orect(f, m[0] - 2, FLOOR - 2 - m[1], 5, 1, FLORA, 0.9 * pl); orect(f, m[0] - 1, FLOOR - 3 - m[1], 3, 1, mix(FLORA, ICE, 0.6), 1.1 * pl); }
    for (i = 0; i < w.torches.length; i++) { var tc = w.torches[i], fh = 4 + ((t * 9 + i * 3) | 0) % 3; for (y = 0; y < fh; y++) { var fw = y < 2 ? 1 : 0; for (x = -fw; x <= fw; x++) oset(f, tc[0] + x + (y === fh - 1 ? Math.round(Math.sin(t * 13 + i)) : 0), tc[1] - 1 - y, y < 2 ? FLORA2 : FLORA, 1.8); } }
    for (i = 0; i < w.candles.length; i++) { var cd = w.candles[i]; oset(f, cd[0], FLOOR - 5 - cd[1], FLORA, 1.6); if (((t * 7 + i * 2) | 0) % 3) oset(f, cd[0], FLOOR - 6 - cd[1], FLORA2, 1.3); }
    for (i = 0; i < w.vines.length; i++) { var vn = w.vines[i], vy0 = w.ceilC(vn[0]); for (y = 0; y < vn[1]; y++) { var vx = vn[0] + Math.round(Math.sin(y * 0.3 + t * 0.9 + i) * (y / vn[1]) * 2.4); pset(f.col, vx, vy0 + y, D[1]); if (y === vn[1] - 1) { oset(f, vx, vy0 + y, FLORA2, 1.2); oset(f, vx, vy0 + y + 1, mix(FLORA2, ICE, 0.5), 1.2); } } }
    for (i = 0; i < w.spores.length; i++) { var s = w.spores[i], px = (s.x + t * 4 * s.s + Math.sin(t * 0.5 + s.p) * 9) % W, py = s.y - ((t * 3 * s.s) % 30) + Math.sin(t * 0.7 + s.p) * 5; if (Math.sin(t * 1.3 * s.s + s.p) > -0.2) padd(f.emit, px, py, s.c ? FLORA2 : FLORA, 0.55); }
    function shadeFor(a, who) { var bl = ((t + (IDS[who] || 0) * 1.37) % (3.1 + ((IDS[who] || 0) % 3) * 0.6)) < 0.11; return function (col) { if (bl && (col === EYE[who] || col === EYEH[who])) return FILL; if (w.hitFlash && w.hitFlash.who === who) return ICE; if (a.hurt) return mix(col, PINK, a.hurt * 0.8); if (a.wind && col === FILL) return mix(col, ACC.knight, a.wind * 0.3); return col; }; }
    for (i = 0; i < w.ghosts.length; i++) { var gh = w.ghosts[i], gk = 1 - gh.age / 0.22, gc = mul(ACC[gh.who], 0.55); (function (c2) { drawHero(f, sp[gh.who], gh.p, 9 + Math.min(2, Math.floor(gk * 3)), function () { return c2; }); })(gc); }
    for (var hi = 0; hi < w.rib.length; hi++) { h = w.rib[hi].h; OWN = IDS[h]; var n = w.rib[hi].n, dark = mul(ACC[h], 0.45); for (i = 1; i < n.length; i++) { var k2 = i / (n.length - 1), sc = k2 < 0.3 ? mix(HOTS[h], ACC[h], k2 / 0.3) : mix(ACC[h], dark, (k2 - 0.3) / 0.7), gg = 1.0 - k2 * 0.6; oline(f, Math.round(n[i - 1][0]), Math.round(n[i - 1][1]), Math.round(n[i][0]), Math.round(n[i][1]), sc, gg); if (k2 < 0.75 && h !== 'mage') oline(f, Math.round(n[i - 1][0]), Math.round(n[i - 1][1]) + 1, Math.round(n[i][0]), Math.round(n[i][1]) + 1, mul(sc, 0.8), gg * 0.6); } }
    OWN = 0;
    if (P.slime.alive) { P.slime.flip = true; drawSlime(f, sp.slime, P.slime, 3, shadeFor(P.slime, 'slime')); }
    if (P.bat.alive) drawBat(f, sp.bat, P.bat, 4, shadeFor(P.bat, 'bat'));
    for (i = 0; i < HEROES.length; i++) { h = HEROES[i]; drawHeroH(f, sp[h], P[h], IDS[h], shadeFor(P[h], h), TIP[h]); w.tips[h] = P[h]._tip; OWN = IDS[h]; idleFx(f, w, h, P[h], t); OWN = 0; if (sp[h].parts.pet) blitPart(f, sp[h], 'pet', mT(Math.round(P[h].x) - 15 + Math.round(P[h].petX || 0), FLOOR - 31 + Math.round(P[h].petY || 0) + (h === 'tinker' ? Math.round(Math.sin(t * 3.2) * 2) : 0)), IDS[h], shadeFor(P[h], h)); }
    if (opt.card) w.lastTip = P[opt.card]._tip;
    var lights = [];
    for (i = 0; i < w.torches.length; i++) lights.push({ x: w.torches[i][0], y: w.torches[i][1], r: 62 + Math.sin(t * 13 + i * 2) * 2, col: mul(FLORA, 0.75) });
    if (!A.torches) { lights.push({ x: opt.card ? 8 : 64, y: FLOOR - 8, r: opt.card ? 28 : 50, col: mul(FLORA, 0.5) }); lights.push({ x: opt.card ? W - 16 : 266, y: FLOOR - 6, r: opt.card ? 22 : 36, col: mul(FLORA, 0.4) }); }
    for (i = 0; i < HEROES.length; i++) { h = HEROES[i]; var boost = h === 'mage' ? P[h].charge : h === 'knight' ? (P[h].wind || 0) : (P[h].pray || 0); lights.push({ x: P[h]._tip[0], y: P[h]._tip[1] + 6, r: 30 + 34 * boost, col: mul(ACC[h], 0.55 + 0.6 * boost) }); }
    if (P.slime.alive) lights.push({ x: P.slime._mid[0], y: P.slime._mid[1], r: 26, col: mul(ACID, 0.4) });
    if (P.bolt) lights.push({ x: P.bolt.x, y: P.bolt.y, r: 70, col: ACC.mage });
    for (i = 0; i < w.lights.length; i++) { var l = w.lights[i]; u = 1 - l.age / l.life; lights.push({ x: l.x, y: l.y, r: l.r * (0.5 + 0.5 * u), col: l.col, k: u }); }
    // rim light; with opt.shaded a second, dimmer band one pixel further in gives the shapes some volume
    matterPass(f.acol, f.aid, 0.5, t, true);
    var rimBuf = w.rimBuf || (w.rimBuf = new Float32Array(W * H * 3)); rimBuf.fill(0);
    for (y = 1; y < H - 1; y++) for (x = 1; x < W - 1; x++) {
      i = y * W + x; if (!f.aid[i]) continue; if (ghost(f.aid[i])) { if (bayer(x, y) > (f.aid[i] - 8) / 4) f.aid[i] = 0; continue; }
      var i3 = i * 3, mx = Math.max(f.acol[i3], f.acol[i3 + 1], f.acol[i3 + 2]);
      if (mx > 0.5) { padd(f.emit, x, y, [f.acol[i3], f.acol[i3 + 1], f.acol[i3 + 2]], f.acol[i3] > 0.85 && f.acol[i3 + 2] > 0.95 ? 0.3 : 1.2); continue; }
      var rr = 0, rg = 0, rb = 0, me = f.aid[i]; if (f.aid[i - W] !== me || f.aid[i + W] !== me || f.aid[i - 1] !== me || f.aid[i + 1] !== me) { var cc = ACC[BYID[me]] || BONE, ck = ACC[BYID[me]] ? 0.3 : 0.13; rr = cc[0] * ck; rg = cc[1] * ck; rb = cc[2] * ck; }
      if (f.aid[i - W] !== me) { rr = Math.max(rr, D[4][0] * 0.8); rg = Math.max(rg, D[4][1] * 0.8); rb = Math.max(rb, D[4][2] * 0.8); }
      for (var j = 0; j < lights.length; j++) {
        var L = lights[j], dx = L.x - x, dy = L.y - y, d = Math.sqrt(dx * dx + dy * dy), R = L.r * 1.5; if (d > R) continue;
        var ex = dx > 2 ? 1 : dx < -2 ? -1 : 0, ey = dy > 2 ? 1 : dy < -2 ? -1 : 0, k = Math.min(1, (1 - d / R) * 1.6) * (L.k === undefined ? 1 : L.k);
        var edge = (ex && f.aid[i + ex] !== me) || (ey && f.aid[i + ey * W] !== me);
        if (!edge && opt.shaded) { var e2 = (ex && f.aid[i + ex * 2] !== me) || (ey && y + ey * 2 >= 0 && y + ey * 2 < H && f.aid[i + ey * 2 * W] !== me); if (e2) { edge = true; k *= 0.3; } }
        if (edge) { rr = Math.max(rr, L.col[0] * k); rg = Math.max(rg, L.col[1] * k); rb = Math.max(rb, L.col[2] * k); }
      }
      rimBuf[i3] = rr; rimBuf[i3 + 1] = rg; rimBuf[i3 + 2] = rb;
    }
    for (i = 0; i < W * H; i++) if (f.aid[i] && !ghost(f.aid[i])) { i3 = i * 3; f.acol[i3] = Math.max(f.acol[i3], rimBuf[i3]); f.acol[i3 + 1] = Math.max(f.acol[i3 + 1], rimBuf[i3 + 1]); f.acol[i3 + 2] = Math.max(f.acol[i3 + 2], rimBuf[i3 + 2]); }
    OWN = IDS.knight; smearArc(f, P.knight, P.knight.heavy ? -125 : -75, P.knight.heavy ? 120 : 105, P.knight.heavy ? 27 : 24, ACC.knight, HOT);
    OWN = IDS.rogue; smearArc(f, P.rogue, -70, 110, 15, ACC.rogue, HOTS.rogue);
    OWN = IDS.mage;
    if (P.bolt || w.beam > 0) { var bx = P.bolt ? P.bolt.x : SX - 4, by = P.bolt ? P.bolt.y : FLOOR - 9, x0 = P.mage._tip[0], y0 = P.mage._tip[1], bk = P.bolt ? 1 : clamp(w.beam / 0.3, 0, 1);
      if (P.bolt || w.t > 2.9) { if (bk > 0.5) gline(f, x0, y0 + 1, bx, by + 1, ACC.mage, 1.2 * bk); gline(f, x0, y0, bx, by, bk > 0.3 ? ICE : ACC.mage, 2.2 * bk); if (bk > 0.5) gline(f, x0, y0 - 1, bx, by - 1, ACC.mage, 1.2 * bk); if (P.bolt) odisc(f, bx, by, 2.5, ICE, 2.5); } }
    if (P.mage.charge > 0) odisc(f, P.mage._tip[0], P.mage._tip[1] + 1, 1 + P.mage.charge * 2.5, ICE, 1.2 + P.mage.charge);
    OWN = IDS.cleric; if (P.cleric._tip && P.cleric.pray > 0) odisc(f, P.cleric._tip[0], P.cleric._tip[1] + 1, P.cleric.pray * 2.4, HOTS.cleric, 1 + P.cleric.pray);
    for (i = 0; i < w.parts.length; i++) {
      p = w.parts[i]; u = p.age / p.life; OWN = COLOWN.get(p.col) || 0;
      if (p.kind === 'ray') { var l0 = p.len * (p.thin ? 0 : easeOut(u) * 0.8), l1 = p.len * (p.thin ? 1 - u : 0.3 + easeOut(u)); gline(f, p.x + Math.cos(p.a) * l0, p.y + Math.sin(p.a) * l0, p.x + Math.cos(p.a) * l1, p.y + Math.sin(p.a) * l1, u < 0.4 ? ICE : p.col, 1.5 * (1 - u)); }
      else if (p.kind === 'mote') { if (u > 0.7 && ((p.age * 20) | 0) % 2) continue; oset(f, p.x, p.y, u < 0.3 ? ICE : p.col, 1.4 * (1 - u * 0.5)); }
      else if (p.kind === 'spark') { if (u > 0.85 && ((p.age * 20) | 0) % 2) continue; oset(f, p.x, p.y, u < 0.25 ? p.hot : u < 0.7 ? p.col : mul(p.col, 0.5), 1.5 * (1 - u * 0.7)); }
      else if (p.kind === 'line') { gline(f, p.x, p.y, p.x2, p.y2, u < 0.4 ? ICE : p.col, 2.2 * (1 - u)); if (p.wide && u < 0.55) { gline(f, p.x, p.y + 1, p.x2, p.y2 + 1, p.col, 1.2 * (1 - u)); gline(f, p.x, p.y - 1, p.x2, p.y2 - 1, p.col, 1.2 * (1 - u)); } }
      else if (p.kind === 'arc') { var ar = 4 + p.age * 26; arcPoints(Math.round(p.x), Math.round(p.y), ar - 1, ar, 48, 132, function (X, Y) { oset(f, X, Y, u < 0.3 ? HOTS[opt.card] || ICE : p.col, 1.5 * (1 - u)); }); }
      else if (p.kind === 'zig') { var zx = p.x, zy = p.y, zn = 5; for (var zi = 1; zi <= zn; zi++) { var zj = (hash2(p.seed + zi, (t * 30) | 0) - 0.5) * 9, nx = p.x + Math.cos(p.a) * p.len * zi / zn - Math.sin(p.a) * zj, ny = p.y + Math.sin(p.a) * p.len * zi / zn + Math.cos(p.a) * zj; gline(f, zx, zy, nx, ny, u < 0.5 ? ICE : p.col, 2 * (1 - u)); zx = nx; zy = ny; } }
      else if (p.kind === 'bit') { if (u > 0.75 && ((p.age * 18) | 0) % 2) continue; var bx2 = Math.round(p.x), by2 = Math.round(p.y), bg2 = 0.55 * (1 - u * 0.6); if (p.d) { for (y = 0; y < 5; y++) oset(f, bx2, by2 + y, p.col, bg2); oset(f, bx2 - 1, by2 + 1, p.col, bg2); } else { for (y = 0; y < 5; y++) for (x = 0; x < 3; x++) if (x !== 1 || y === 0 || y === 4) oset(f, bx2 + x - 1, by2 + y, p.col, bg2); } }
      else if (p.kind === 'note') { if (u > 0.8 && ((p.age * 16) | 0) % 2) continue; var nx2 = Math.round(p.x + Math.sin(p.age * 5 + p.p) * 2), ny2 = Math.round(p.y), ng = 1.3 * (1 - u * 0.5); oset(f, nx2, ny2, p.col, ng); oset(f, nx2 + 1, ny2, p.col, ng); oset(f, nx2 + 1, ny2 - 1, p.col, ng); oset(f, nx2 + 1, ny2 - 2, p.col, ng); oset(f, nx2 + 1, ny2 - 3, HOTS.bard, ng); oset(f, nx2 + 2, ny2 - 3, HOTS.bard, ng); }
      else if (p.kind === 'goo') { if (u > 0.9 && ((p.age * 14) | 0) % 2) continue; var cool = clamp((u - 0.25) / 0.5, 0, 1); oset(f, p.x, p.y, mix(p.col, D[1], cool), 1.1 * (1 - cool)); }
      else if (p.kind === 'wisp') { var wx = p.x + Math.sin(t * 6 + p.p) * 1.5; oset(f, wx, p.y, p.col, 1.5); if (p.age > p.home.after) oset(f, wx - p.vx * 0.02, p.y - p.vy * 0.02, mul(p.col, 0.7), 0.8); }
      else if (p.kind === 'gold') { oset(f, p.x, p.y - 1, GOLDC, 1.2); oset(f, p.x - 1, p.y, GOLDC, 1.2); oset(f, p.x + 1, p.y, GOLDC, 1.2); oset(f, p.x, p.y + 1, GOLDC, 1.2); oset(f, p.x, p.y, HOT, 1.4); }
      else if (p.kind === 'shard') { if (u > 0.75 && ((p.age * 20) | 0) % 2) continue; orect(f, p.x, p.y, u < 0.5 ? 2 : 1, u < 0.5 ? 2 : 1, D[0], 0); }
      else if (p.kind === 'pillar') { var ph = 60 * easeOut(Math.min(1, u * 3)), pw = u < 0.3 ? 2 : u < 0.6 ? 1 : 0; for (y = 0; y < ph; y++) for (x = -pw; x <= pw; x++) oset(f, p.x + x, FLOOR - 1 - y, x === 0 ? ICE : p.col, 2 * (1 - u) * (1 - y / 70)); }
      else if (p.kind === 'wave') { var wl = (p.small ? 22 : 46) * easeOut(u); for (x = -wl; x <= wl; x++) if (Math.abs(x) > wl - 12 * (1 - u) - 2) { oset(f, p.x + x, FLOOR - 1, HOT, 1.6 * (1 - u)); if (Math.abs(x) > wl - 4) oset(f, p.x + x, FLOOR - 2, p.col, 1.2 * (1 - u)); } }
      else if (p.kind === 'halo') { var hr = p.big ? 8 + 40 * easeOut(u) : 6 + 12 * easeOut(u); arcPoints(Math.round(p.x), Math.round(p.y), hr - 1, hr, -180, 180, function (X, Y, a2) { if (((a2 * 24) | 0) % 2 || u < 0.6) oset(f, X, Y, p.col, 1.3 * (1 - u)); }); }
      else if (p.kind === 'leaf') { if (u > 0.8 && ((p.age * 16) | 0) % 2) continue; var lx = Math.round(p.x + Math.sin(p.age * 4 + p.p) * 3), lf = Math.cos(p.age * 4 + p.p) > 0 ? 1 : -1; oset(f, lx, p.y, p.col, 0.8); oset(f, lx + lf, p.y - 1, p.col, 0.5); }
      else if (p.kind === 'smoke') { var sk = 1 - u; oset(f, Math.round(p.x + Math.sin(p.age * 3 + p.p) * (1 + p.age * 2)), p.y, mul(p.col, 0.3 + 0.6 * sk), 0.5 * sk); }
      else if (p.kind === 'glint') { var gs = Math.sin(u * Math.PI), gd = gs > 0.9 ? 2 : 1; oset(f, p.x, p.y, [1, 1, 1], 1.6 * gs); if (gs > 0.45) for (var gi = 1; gi <= gd; gi++) { oset(f, p.x - gi, p.y, p.col, 0.8 * gs); oset(f, p.x + gi, p.y, p.col, 0.8 * gs); oset(f, p.x, p.y - gi, p.col, 0.8 * gs); oset(f, p.x, p.y + gi, p.col, 0.8 * gs); } }
      else if (p.kind === 'cut') { var cl = 40 * (u < 0.25 ? u / 0.25 : 1), ck = 1 - u; gline(f, p.x - cl, p.y - cl * 0.55, p.x + cl, p.y + cl * 0.55, ICE, 2.2 * ck); if (u < 0.6) { gline(f, p.x - cl, p.y - cl * 0.55 + 1, p.x + cl, p.y + cl * 0.55 + 1, ACC.knight, 1.6 * ck); gline(f, p.x - cl * 0.7, p.y - cl * 0.4 - 1, p.x + cl * 0.7, p.y + cl * 0.4 - 1, HOT, 1.6 * ck); } }
    }
    if (AB) abDraw(f, w, P);
    OWN = IDS.tinker;
    if (w.gad >= 0 && w.lastTip) { var gx = lerp(P.tinker.x + 10, P.TX, w.gad), gy = lerp(FLOOR - 24, FLOOR - 8, w.gad) - 4 * 14 * w.gad * (1 - w.gad); orect(f, gx - 1, gy - 1, 3, 3, ACC.tinker, 1.6); oset(f, gx, gy, HOTS.tinker, 2); }
    for (i = 0; i < w.pops.length; i++) { p = w.pops[i]; u = p.age / p.life; OWN = p.col === ACC.tinker ? IDS.tinker : 0; if (u > 0.85 && ((p.age * 20) | 0) % 2) continue; drawText(f, p.text, p.x + 1, p.y - 12 * easeOut(u) + 1, p.scale, D[0]); drawText(f, p.text, p.x, p.y - 12 * easeOut(u), p.scale, u < 0.12 ? ICE : p.col, null, 0.3); }
    OWN = 0;
    for (x = 0; x < W; x++) {
      var fr = opt.card ? 7 : 26, fk = opt.card ? 0.45 : 1; var top = Math.round(fk * (7 * Math.pow(Math.abs(Math.sin(x * 0.09 + 0.4)), 5) + 5 * Math.pow(Math.abs(Math.sin(x * 0.031)), 2))) + (x < fr ? Math.round((fr - x) * 0.9) : 0) + (x > W - fr ? Math.round((x - W + fr) * 0.9) : 0);
      for (y = 0; y < top; y++) oset(f, x, y, D[0], 0);
      var bot = Math.round(4 + 3 * Math.sin(x * 0.05) + 5 * Math.pow(Math.abs(Math.sin(x * 0.61 + Math.sin(t * 0.8 + x * 0.05) * 0.25)), 9)) + (x < fr - 6 ? (fr - 6 - x) : 0) + (x > W - fr + 6 ? (x - W + fr - 6) : 0); if (opt.card) bot = Math.round(bot * 0.6);
      for (y = H - bot; y < H; y++) oset(f, x, y, D[0], 0);
    }
    matterPass(f.over, f.own, 0.2, t, false);
    return composite(w, lights, { ambient: [S.dark, S.dark, S.dark * 1.08], earth: 0.5, heroFloor: 1, bloom: 0.9, bloomR: 2, bloomWide: 1.0, haze: [0.05, 0.05, 0.05], post: function (out) {
      for (var yy = 0; yy < H; yy++) for (var xx = 0; xx < W; xx++) { var dx = (xx - W / 2) / (W / 2), dy = (yy - H / 2) / (H / 2), v = 1 - 0.38 * Math.pow(dx * dx * 0.7 + dy * dy * 0.5, 1.2), q = (yy * W + xx) * 3; out[q] *= v; out[q + 1] *= v; out[q + 2] *= v; }
    } });
  };
  return S;
}
STYLES.F1 = makeDeepglow('The fight', 'deep', {});
STYLES.F2 = makeDeepglow('Lineup', 'deep', { roster: true, phase: 0.9, dark: 0.3 });
['knight', 'mage', 'rogue', 'cleric', 'ranger', 'bard', 'tinker', 'witch'].forEach(function (h, i) { STYLES['card_' + h] = makeDeepglow(h, 'deep', { card: h, phase: i * 0.7, dark: 0.3 }); });

['tophat', 'mohawk', 'totem', 'wraith'].forEach(function (v, i) { STYLES['card_witch_' + v] = makeDeepglow('witch', 'deep', { card: 'witch', witch: v, phase: 4.9 + i * 0.4, dark: 0.3 }); });

// Each class's colour is a material that moves in its own way. A material takes a lit pixel (screen x, y,
// time, its colour) and gives the colour to show. Tones keep the brightness of the pixel they replace, so
// a dim ribbon tail stays dim.
var OWN = 0;  // whose effect is being drawn into the overlay (an actor id), 0 for nobody's
function oset(f, x, y, c, glow) { x |= 0; y |= 0; if (x < 0 || y < 0 || x >= W || y >= H) return; var i = y * W + x; f.oa[i] = 1; f.over[i * 3] = c[0]; f.over[i * 3 + 1] = c[1]; f.over[i * 3 + 2] = c[2]; if (f.own) f.own[i] = OWN; if (glow) padd(f.emit, x, y, c, glow); }
function vnoise(x, y) { var xi = Math.floor(x), yi = Math.floor(y), fx = x - xi, fy = y - yi; fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); return lerp(lerp(hash2(xi, yi), hash2(xi + 1, yi), fx), lerp(hash2(xi, yi + 1), hash2(xi + 1, yi + 1), fx), fy); }
function tone(c, to, k) { var m = Math.max(c[0], c[1], c[2]); return [lerp(c[0], to[0] * m, k), lerp(c[1], to[1] * m, k), lerp(c[2], to[2] * m, k)]; }
function wrap(v, n) { return ((v % n) + n) % n; }
var MATTER = {
  // molten: heat climbs it in tongues, red where it cools, yellow to white where it is hottest
  knight: function (x, y, t, c) {
    var n = vnoise(x * 0.45, (y + t * 16) * 0.28) + 0.16 * Math.sin(t * 11 + x * 1.3);
    return n > 0.8 ? tone(c, [1, 0.97, 0.72], 0.85) : n > 0.56 ? tone(c, [1, 0.8, 0.22], 0.75) : n < 0.32 ? tone(c, [0.95, 0.2, 0.08], 0.8) : c;
  },
  // starlight: a slow drift between violet and cyan, with stars that twinkle in it
  mage: function (x, y, t, c) {
    var s = hash2(x, y); if (s < 0.17 && Math.sin(t * (2 + s * 28) + s * 90) > 0.7) return tone(c, [1, 1, 1], 0.9);
    var n = vnoise((x + t * 2) * 0.17, (y - t * 1.2) * 0.17);
    return n > 0.58 ? tone(c, [0.42, 0.95, 1], 0.75) : n < 0.42 ? tone(c, [0.56, 0.4, 1], 0.8) : c;
  },
  // blood: it beats twice like a heart, and drops run down it
  rogue: function (x, y, t, c) {
    var b = (t % 1.3) / 1.3, beat = Math.max(Math.exp(-Math.pow((b - 0.08) / 0.045, 2)), 0.7 * Math.exp(-Math.pow((b - 0.27) / 0.055, 2)));
    var d = wrap(y - t * 13 + hash2(x, 17) * 31, 11);
    c = d < 1.2 ? tone(c, [1, 0.5, 0.56], 0.85) : d < 4.5 ? c : tone(c, [0.6, 0.03, 0.15], 0.6);
    return beat > 0.05 ? mix(c, [1, 0.62, 0.66], beat * 0.55) : c;
  },
  // gilt: polished gold over amber, and a shine that sweeps across it
  cleric: function (x, y, t, c) {
    var s = wrap(x + y * 0.6 - t * 34, 64);
    if (s < 2) return tone(c, [1, 1, 1], 0.95); if (s < 5) return tone(c, [1, 0.98, 0.84], 0.6);
    return vnoise(x * 0.3, y * 0.3 + t * 0.4) < 0.4 ? tone(c, [1, 0.62, 0.2], 0.7) : c;
  },
  // leaf: light through leaves, dappled and stirring in a breeze
  ranger: function (x, y, t, c) {
    var n = vnoise((x - t * 3) * 0.34, (y + Math.sin(t * 0.8 + x * 0.2)) * 0.34);
    return n > 0.6 ? tone(c, [0.9, 1, 0.3], 0.8) : n < 0.4 ? tone(c, [0.1, 0.72, 0.36], 0.75) : c;
  },
  // sound: a wave travels through it in steps, and it all jumps on the beat
  bard: function (x, y, t, c) {
    var beat = t * 2.2, pulse = Math.pow(1 - (beat % 1), 3), w = Math.sin(x * 0.8 - Math.floor(t * 9) * 0.9 + Math.sin(y * 0.5));
    c = w > 0.7 ? tone(c, [1, 0.82, 0.62], 0.8) : w < -0.75 ? tone(c, [0.7, 0.36, 1], 0.8) : c;
    return pulse > 0.05 ? mix(c, [1, 1, 1], pulse * 0.3) : c;
  },
  // data: ones and zeros scroll through it
  tinker: function (x, y, t, c) { return dataOn(x, y, t) ? mix(c, [1, 1, 1], 0.45) : mul(c, 0.62); },
  // spirit smoke: slow curls rise through it, pale where they are thick
  witch: function (x, y, t, c) {
    var n = Math.sin(y * 0.55 + t * 1.6 + Math.sin(x * 0.5 + t * 0.7) * 1.8) + 0.5 * (vnoise(x * 0.3, (y + t * 5) * 0.3) - 0.5);
    return n > 0.62 ? tone(c, [0.93, 0.86, 1], 0.8) : n < -0.68 ? tone(c, [0.4, 0.16, 0.86], 0.75) : c;
  }
};
// A bar of one class's colour, to judge its material on its own.
var MATTER_ACC = { knight: 'ff7a2c', mage: '4aa8ff', rogue: 'e3183c', cleric: 'ffe08a', ranger: '7dff5a', bard: 'ff6fd0', tinker: '2ff5d0', witch: 'b07bff' };
Object.keys(MATTER_ACC).forEach(function (h) {
  var base = hex(MATTER_ACC[h]);
  STYLES['matter_' + h] = { k: 1, on: function () {}, draw: function (w) {
    var out = w.frame.out;
    for (var y = 0; y < H; y++) for (var x = 0; x < W; x++) { var c = MATTER[h](x, y, w.time, base), i = (y * W + x) * 3; out[i] = c[0]; out[i + 1] = c[1]; out[i + 2] = c[2]; }
    return out;
  } };
});


['knight', 'mage', 'rogue', 'cleric', 'ranger', 'bard', 'tinker', 'witch'].forEach(function (h, i) { for (var n = 1; n <= 4; n++) STYLES['ab_' + h + '_' + n] = makeDeepglow(h, 'deep', { card: h, ab: n, phase: i * 0.7 + n * 1.3, dark: 0.3 }); });

// ---- the rest of the world in the Deepglow look: monsters, props, currency -------------------------
// The rule the heroes set: a figure is a dark shape and its colour is light. Heroes own the eight
// saturated colours. Everything else in the caves is lit pale, in its area's tint; gold is the one
// warm colour kept for wealth, and ember coral for things that burn.
var PALE = { moss: hex('e2ffa8'), clay: hex('ffd2a6'), crypt: hex('cfd4ff'), deep: hex('aef2ff') };
var W_FILL = hex('0b0a14'), W_MID = hex('1a1a2e'), W_GOLD = hex('ffc94a'), W_EMBER = 'ff8f66';
function wpal(pale, alt) {
  alt = alt || W_GOLD;
  return { '#': W_FILL, '+': W_MID, o: pale, O: mix(pale, [1, 1, 1], 0.7), m: mul(pale, 0.4), e: mul(pale, 0.996), r: alt, R: mix(alt, [1, 1, 1], 0.6), d: mul(alt, 0.42) };
}
function wRows(w, h, fn) { var out = []; for (var y = 0; y < h; y++) { var s = ''; for (var x = 0; x < w; x++) s += fn(x, y) || '.'; out.push(s); } return out; }
function wOval(w, h, ch) { return wRows(w, h, function (x, y) { var dx = (x + 0.5 - w / 2) / (w / 2), dy = (y + 0.5 - h / 2) / (h / 2); return dx * dx + dy * dy <= 1 ? ch || '#' : '.'; }); }
function wDome(w, h, ch) { return wRows(w, h, function (x, y) { var dx = (x + 0.5 - w / 2) / (w / 2), dy = (h - y - 0.5) / h; return dx * dx + dy * dy <= 1 ? ch || '#' : '.'; }); }
function bump(u, t0, t1, t2) { return easeOut(seg(t0, t1, u)) * (1 - easeIn(seg(t1, t2, u))); }
function wAt(a, x, y) { var p = mApply(a._base, x + 0.5, y + 0.5); return [Math.floor(p[0]), Math.floor(p[1])]; }
function wArc(f, cx, cy, r0, r1, a0, a1, col, hot, k) { if (a1 - a0 < 2) return; arcPoints(Math.round(cx), Math.round(cy), r0, r1, a0, a1, function (X, Y, uu, v) { if (v < (1 - uu) * 0.8) return; oset(f, X, Y, v > 0.55 ? hot : col, k * (0.6 + uu)); }); }
function wRing(w, x, y, col, big) { spawn(w, { kind: 'halo', x: x, y: y, vx: 0, vy: 0, life: big ? 0.6 : 0.45, col: col, big: big }); }
function wWave(w, x, col, small) { spawn(w, { kind: 'wave', x: x, y: FLOOR, vx: 0, vy: 0, life: 0.5, col: col, small: small }); }
function wBits(w, x, y, n, sp) { var r = w.rng; for (var i = 0; i < n; i++) spawn(w, { kind: 'shard', x: x + (r() - 0.5) * 10, y: y - r() * 6, vx: (r() - 0.5) * (sp || 60), vy: -30 - r() * 60, g: 260, floor: 0.3, life: 0.5 + r() * 0.4 }); }
function wMotes(w, x, y, n, col, sx, up) { var r = w.rng; for (var i = 0; i < n; i++) spawn(w, { kind: 'mote', x: x + (r() - 0.5) * (sx || 10), y: y + (r() - 0.5) * 4, vx: (r() - 0.5) * 24, vy: -(up || 30) * (0.4 + r()), life: 0.4 + r() * 0.5, col: col }); }
function wLine(w, x, y, x2, y2, col, life, wide) { spawn(w, { kind: 'line', x: x, y: y, x2: x2, y2: y2, vx: 0, vy: 0, life: life || 0.25, col: col, wide: wide }); }
function wFlame(f, x, y, h, t, col, hot, seed, g) { g = g || 1;  // a small flickering flame standing on (x, y)
  for (var j = 0; j < h; j++) { var wv = j < h * 0.45 ? 1 : 0, sway = j > h * 0.5 ? Math.round(Math.sin(t * 11 + seed + j * 0.6)) : 0; if (j === h - 1 && ((t * 9 + seed) | 0) % 3 === 0) continue; for (var i = -wv; i <= wv; i++) oset(f, x + i + sway, y - j, j < h * 0.4 ? hot : col, g * (1.5 - j / h * 0.6)); }
}
var STRIKE = 2.0;
function struck(u, pu) { return pu < STRIKE && u >= STRIKE; }

var THINGS = {
  // ---- Mossy Hollow --------------------------------------------------------------------------------
  slime: { name: 'Slime', size: [24, 24], lights: [[0, -6, 24, 0.4]], parts: {
    body: { at: [3, 11], rows: ['......######......', '....##########....', '...############...', '..##e#####e#####..', '.###e#####e######.', '.################.', '.######+oo+######.', '######+oOOo+######', '######+oOOo+######', '#######+oo+#######', '##################', '.################.', '..##############..'] } },
    pose: function (a, u, t) { var q = Math.sin(t * 6), h = bump(u, 1.75, 2.0, 2.3), cr = bump(u, 1.45, 1.75, 1.85); a.sx = 1 - 0.06 * q + 0.16 * cr - 0.1 * h; a.sy = 1 + 0.07 * q - 0.2 * cr + 0.14 * h; a.y -= 9 * Math.sin(Math.PI * seg(1.75, 2.1, u)); a.x -= 7 * bump(u, 1.75, 2.1, 2.8); },
    tick: function (w, a, dt, u, pu, C) { if (pu < 2.1 && u >= 2.1) { wWave(w, a.x, C.pale, true); for (var i = 0; i < 5; i++) spawn(w, { kind: 'goo', x: a.x + (w.rng() - 0.5) * 16, y: a.y - 3, vx: (w.rng() - 0.5) * 70, vy: -50 - w.rng() * 40, g: 300, floor: 'stick', life: 1.2, col: C.pale }); } if (w.rng() < dt * 0.7) spawn(w, { kind: 'goo', x: a.x + (w.rng() < 0.5 ? -8 : 8), y: a.y - 4, vx: 0, vy: 0, g: 200, floor: 'stick', life: 1.4, col: C.pale }); } },
  cave_bat: { name: 'Cave bat', size: [24, 24], up: 22, lights: [[0, -8, 16, 0.25]], parts: {
    wing_back: { at: [0, 5], pivot: [9, 10], rows: ['#.........', '##...#....', '###.###...', '##########', '.#########', '..###.####', '...#...###', '........#.'] },
    body: { at: [8, 4], rows: ['o.....o.', '##...##.', '########', '#e####e#', '########', '.######.', '.#O##O#.', '..####..', '...##...'] },
    wing: { at: [14, 5], pivot: [15, 10], rows: ['.........#', '....#...##', '...###.###', '##########', '#########.', '####.###..', '###...#...', '.#........'] } },
    pose: function (a, u, t) { var fl = Math.sin(t * 15) * 34; a.p.wing = { r: fl }; a.p.wing_back = { r: -fl }; var sw = bump(u, 1.6, 2.0, 2.6); a.y += Math.sin(t * 3.1) * 3 + 12 * sw; a.x += Math.sin(t * 1.3) * 4 - 12 * sw; a.lean = -18 * sw; },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) for (var i = 0; i < 3; i++) spawn(w, { kind: 'arc', x: a.x - 6, y: a.y - 10, vx: -70 - i * 14, vy: 0, life: 0.3 + i * 0.07, col: C.pale }); } },
  spider: { name: 'Spider', size: [24, 14], up: 16, lights: [[0, -4, 14, 0.25]], parts: {
    body: { at: [1, 2], rows: ['..#...#........#...#..', '.#.#.#.#......#.#.#.#.', '.#..#...######...#..#.', '#..#...########...#..#', '#.#...##e#ee#e##...#.#', '..#...##########...#..', '.#....####oo####....#.', '.#.....###OO###.....#.', '#.......##oo##.......#', '#........####........#'] } },
    pose: function (a, u, t) { var d = bump(u, 1.5, 2.0, 2.9); a.y += Math.sin(t * 2.2) * 2 + 15 * d; a.sy = 1 + 0.08 * Math.sin(t * 9) * (d > 0.9 ? 1 : 0.3); a.lean = Math.sin(t * 1.7) * 5 * (1 - d); },
    fx: function (f, a, t, C, u, w) { var x = Math.round(a.x), y0 = w.ceilC ? w.ceilC(x) : 0, y1 = Math.round(a.y) - 11; for (var y = y0; y < y1; y++) oset(f, x + (y % 9 === 0 ? 0 : 0), y, ((y + ((t * 20) | 0)) % 7) ? C.dim : C.pale, ((y + ((t * 20) | 0)) % 7) ? 0.15 : 0.7); },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wLine(w, a.x - 6, a.y - 4, a.x - 30, a.y + 2, C.pale, 0.3); wLine(w, a.x - 6, a.y - 4, a.x - 28, a.y - 9, C.pale, 0.24); wMotes(w, a.x - 28, a.y - 2, 5, C.pale, 6, 16); } } },
  goblin: { name: 'Goblin', size: [28, 24], lights: [[-9, -12, 18, 0.4]], parts: {
    body: { at: [8, 4], rows: ['#...........#.', '##...####..##.', '.###########..', '..#e#e#####...', '..#########...', '...#mm####....', '....#####.....', '...#######....', '..#########...', '..#########...', '..#########...', '...#######....', '...###.###....', '...##...##....', '...##...##....', '..###..###....'] },
    arm: { at: [1, 3], pivot: [12, 14], rows: ['O...........', 'oO..........', '.oo.........', '..oo........', '...oo.......', '....oo......', '.....o##....', '......###...', '.......###..', '........###.', '.........###', '..........##'] } },
    pose: function (a, u, t) { var wd = bump(u, 1.5, 1.9, 2.0), st = bump(u, 1.95, 2.05, 2.5); a.p.arm = { r: Math.sin(t * 3) * 5 + 40 * wd - 38 * st, y: Math.sin(t * 5) > 0.3 ? 1 : 0 }; a.x += 3 * wd - 8 * st; a.lean = 6 * wd - 10 * st; a.y -= Math.abs(Math.sin(t * 5)) * 1.5; },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wLine(w, a.x - 10, a.y - 12, a.x - 30, a.y - 9, C.pale, 0.2, true); wMotes(w, a.x - 28, a.y - 9, 5, C.pale, 6, 20); } } },
  slime_king: { name: 'Slime King', boss: true, size: [48, 46], lights: [[2, -12, 40, 0.5], [-1, -34, 18, 0.5]], parts: function () { return {
    body: { at: [4, 19], rows: wDome(40, 27) },
    core: { at: [19, 30], rows: ['...++++++...', '.++oooooo++.', '+ooOOOOOOoo+', '+oOOOOOOOOo+', '+oOOOOOOOOo+', '+ooOOOOOOoo+', '.++oooooo++.', '...++++++...'] },
    eyes: { at: [8, 26], rows: ['ee......ee', '.ee....ee.', '.ee....ee.', '..........', '..mmmmmm..', '...mmmm...'] },
    crown: { at: [15, 9], pivot: [19, 16], rows: ['R...R...R', 'r..rRr..r', 'rr.rrr.rr', 'rrrrrrrrr', 'ddddddddd'] } }; },
    pose: function (a, u, t) { var q = Math.sin(t * 3.4), cr = bump(u, 1.3, 1.7, 1.8), h = Math.sin(Math.PI * seg(1.7, 2.15, u)); a.sx = 1 - 0.04 * q + 0.14 * cr - 0.08 * h; a.sy = 1 + 0.05 * q - 0.2 * cr + 0.12 * h; a.y -= 14 * h; a.x -= 5 * bump(u, 1.7, 2.15, 3.0); a.p.crown = { y: Math.round(Math.sin(t * 2.2) * 1.5 - 1 * h), r: Math.sin(t * 1.4) * 4 }; },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng, i; if (pu < 2.15 && u >= 2.15) { wWave(w, a.x, C.pale); w.shake = 4; for (i = 0; i < 12; i++) spawn(w, { kind: 'goo', x: a.x + (r() - 0.5) * 36, y: a.y - 4, vx: (r() - 0.5) * 130, vy: -60 - r() * 70, g: 300, floor: 'stick', life: 1.5, col: C.pale }); flashLight(w, a.x, a.y - 8, 60, C.pale, 0.3); } if (r() < dt * 1.6) spawn(w, { kind: 'goo', x: a.x + (r() - 0.5) * 38, y: a.y - 6, vx: 0, vy: 0, g: 160, floor: 'stick', life: 1.6, col: C.pale }); if (r() < dt * 2) spawn(w, { kind: 'mote', x: a.x + (r() - 0.5) * 8, y: a.y - 36, vx: 0, vy: -8, life: 0.7, col: C.alt }); } },

  // ---- The Claypits --------------------------------------------------------------------------------
  mud_golem: { name: 'Mud golem', size: [32, 30], lights: [[-1, -14, 22, 0.35]], parts: {
    body: { at: [7, 4], rows: ['.....######.......', '....########......', '....#e##e###......', '..###############.', '.#################', '.####o############', '.###oo####o#######', '.####o###oo###.###', '.#######o#o###.###', '.########o####.###', '.#############.###', '.#############.###', '.#############.###', '..############.###', '..############.###', '..#####..#####.##.', '..####....####....', '..####....####....', '..####....####....', '.#####...#####....'] },
    arm: { at: [1, 8], pivot: [8, 9], rows: ['...#####', '..######', '.######.', '.#####..', '.#####..', '.#####..', '######..', '######..', '######..', '######..', '.####...'] } },
    pose: function (a, u, t) { var up = bump(u, 1.3, 1.85, 2.0), dn = bump(u, 1.95, 2.05, 2.7); a.p.arm = { r: Math.sin(t * 1.6) * 3 + 120 * up - 20 * dn }; a.lean = 5 * up - 9 * dn; a.sy = 1 + Math.sin(t * 1.6) * 0.02 - 0.05 * dn; },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wWave(w, a.x - 12, C.pale, true); wBits(w, a.x - 12, a.y - 2, 9, 90); w.shake = 2.5; } if (w.rng() < dt * 1.2) spawn(w, { kind: 'shard', x: a.x + (w.rng() - 0.5) * 16, y: a.y - 12 - w.rng() * 8, vx: 0, vy: 0, g: 180, floor: 0.01, life: 0.7 }); } },
  clay_hound: { name: 'Clay hound', size: [30, 18], lights: [[-9, -9, 16, 0.3]], parts: {
    body: { at: [2, 3], rows: ['..#.#...................#.', '..###..................#..', '.#####.......######...#...', '#e#####..#############....', '######################....', '#####################.....', '.mOm#o#############o#.....', '...####o###########o##....', '....###.o#########.###....', '....###..########..###....', '....##....##..##....##....', '....##....##..##....##....', '....##....##..##....##....', '...###...###.###...###....'] } },
    pose: function (a, u, t) { var cr = bump(u, 1.5, 1.9, 2.0), lg = bump(u, 1.95, 2.1, 2.7); a.x += 4 * cr - 12 * lg; a.sy = 1 - 0.1 * cr + 0.04 * lg; a.sx = 1 + 0.12 * lg; a.lean = 5 * cr - 7 * lg; a.y -= Math.abs(Math.sin(t * 4)) * 1 + 3 * Math.sin(Math.PI * seg(1.95, 2.3, u)); },
    tick: function (w, a, dt, u, pu, C) { if (pu < 2.08 && u >= 2.08) { for (var j = 0; j < 3; j++) wLine(w, a.x - 12 - j * 3, a.y - 14, a.x - 18 - j * 3, a.y - 4, C.pale, 0.22 + j * 0.04); wMotes(w, a.x - 18, a.y - 8, 4, C.pale, 6, 20); } } },
  ogre: { name: 'Ogre', size: [40, 34], lights: [[-10, -22, 22, 0.35]], parts: {
    body: { at: [12, 3], rows: ['......######........', '.....########.......', '.....#e##e###.......', '.....########.......', '......#O##O#........', '...##############...', '.##################.', '####################', '####################', '####################', '####################', '.##################.', '.##################.', '..################..', '..mmmmmrRrmmmmmmmm..', '..################..', '...######..######...', '...#####....#####...', '...#####....#####...', '...#####....#####...', '...#####....#####...', '..######...######...'] },
    arm: { at: [1, 1], pivot: [14, 13], rows: ['..####........', '.#o####.......', '####o##.......', '#o#####.......', '###o###.......', '.#####........', '..#####.......', '...####.......', '....####......', '.....####.....', '......#####...', '.......######.', '........######', '.........#####'] } },
    pose: function (a, u, t) { var up = bump(u, 1.2, 1.85, 2.0), dn = bump(u, 1.95, 2.08, 2.8); a.p.arm = { r: Math.sin(t * 1.8) * 4 + 70 * up - 75 * dn }; a.lean = 5 * up - 8 * dn; a.sy = 1 + Math.sin(t * 1.8) * 0.02; a.smear = u >= 1.95 && u < 2.25 ? seg(1.95, 2.25, u) : -1; },
    fx: function (f, a, t, C) { if (a.smear >= 0) wArc(f, a.x - 2, a.y - 20, 19, 23, lerp(-160, -200, 0) + 0, 0, C.pale, C.hot, 0); if (a.smear >= 0) { var e = lerp(-120, -210, clamp(a.smear * 2, 0, 1)), s0 = lerp(-120, -210, clamp(a.smear * 1.3 - 0.3, 0, 1)); arcPoints(Math.round(a.x - 2), Math.round(a.y - 19), 19, 23, -179.9, 180, function (X, Y, uu, v) { var ang = Math.atan2(Y - (a.y - 19), X - (a.x - 2)) * 180 / Math.PI; if (ang > 0) ang -= 360; if (ang < e || ang > s0) return; oset(f, X, Y, v > 0.5 ? C.hot : C.pale, 1.4 * (1 - a.smear)); }); } },
    tick: function (w, a, dt, u, pu, C) { if (pu < 2.08 && u >= 2.08) { wWave(w, a.x - 20, C.pale, true); wBits(w, a.x - 20, a.y - 2, 8, 80); w.shake = 3; } } },
  clay_colossus: { name: 'Clay Colossus', boss: true, alt: W_EMBER, size: [56, 48], lights: [[0, -30, 30, 0.5], [0, -42, 14, 0.4]], parts: {
    body: { at: [10, 3], rows: [
      '............############............', '............############............', '............#oooooooo###............', '............############............', '.............##########.............',
      '.....##########################.....', '..################################..', '####################################', '####################################',
      '########..####++++++++####..########', '########..###++++++++++###..########', '########..###++++++++++###..########', '########..###++++++++++###..########', '########..###++++++++++###..########', '########..####++++++++####..########',
      '########..################..########', '#######...################...#######', '#######...################...#######', '#o#####...################...#####o#', '#o#####....##############....#####o#', '#o#####....##############....#####o#', '#######....##############....#######',
      '#######....##############....#######', '#######...################...#######', '#######...################...#######', '#######...#######..#######...#######', '.#####....#######..#######....#####.', '..........#######..#######..........', '..........#######..#######..........',
      '..........#######..#######..........', '..........#######..#######..........', '..........#m#####..#####m#..........', '..........#######..#######..........', '..........#######..#######..........', '..........#######..#######..........',
      '.........########..########.........', '.........########..########.........'].concat(wRows(36, 7, function (x, y) { return (x >= 8 && x <= 16) || (x >= 19 && x <= 27) ? '#' : '.'; })) } },
    pose: function (a, u, t) { var up = bump(u, 1.1, 1.8, 1.95), dn = bump(u, 1.9, 2.05, 2.9); a.y -= 3 * up; a.sy = 1 - 0.04 * dn + Math.sin(t * 1.2) * 0.008; a.flare = up + dn; },
    fx: function (f, a, t, C) { for (var i = 0; i < 8; i++) { var p = wAt(a, 24 + i, 17); wFlame(f, p[0], p[1], 2 + ((hash2(i, (t * 8) | 0) * 3) | 0) + Math.round(2 * (a.flare || 0)), t, C.alt, C.altHot, i * 1.7, 0.3 + 0.3 * (a.flare || 0)); } var e = wAt(a, 22 + Math.round(2.5 + 2.5 * Math.sin(t * 0.9)), 5); orect(f, e[0], e[1], 3, 1, [1, 1, 1], 1.6); },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 2.05 && u >= 2.05) { wWave(w, a.x, C.pale); wBits(w, a.x - 14, a.y - 2, 8, 110); wBits(w, a.x + 14, a.y - 2, 8, 110); w.shake = 5; flashLight(w, a.x, a.y - 30, 70, C.alt, 0.35); for (var i = 0; i < 16; i++) spawn(w, { kind: 'spark', x: a.x + (r() - 0.5) * 8, y: a.y - 30, vx: (r() - 0.5) * 120, vy: -40 - r() * 90, g: 220, floor: 0.4, life: 0.6 + r() * 0.5, col: C.alt, hot: C.altHot }); } if (r() < dt * 5) spawn(w, { kind: 'spark', x: a.x + (r() - 0.5) * 8, y: a.y - 34, vx: (r() - 0.5) * 14, vy: -16 - r() * 20, g: -20, life: 0.7 + r() * 0.5, col: C.alt, hot: C.altHot }); } },

  // ---- Old Crypt -----------------------------------------------------------------------------------
  skeleton: { name: 'Skeleton', size: [28, 28], lights: [[-8, -16, 18, 0.35]], parts: {
    body: { at: [11, 3], rows: ['..#####...', '.#######..', '.#e##e##..', '.#######..', '..#m#m#...', '...###....', '....#.....', '.#######..', '#.mmmmm.#.', '#..###..#.', '#.mmmmm.#.', '...###..#.', '..mmmmm.#.', '...###....', '..#####...', '..#...#...', '..#...#...', '..#...#...', '..#...#...', '..#...#...', '..#...#...', '..#...#...', '.##..##...'] },
    arm: { at: [0, 3], pivot: [11, 11], rows: ['O...........', 'oO..........', '.oo.........', '..oo........', '...oo.......', '....oo......', '.....oo.#...', '......o#....', '.......##...', '........##..', '.........##.', '..........##'] } },
    pose: function (a, u, t) { var up = bump(u, 1.4, 1.85, 2.0), dn = bump(u, 1.95, 2.06, 2.6); a.p.arm = { r: Math.sin(t * 2.4) * 5 + 55 * up - 60 * dn }; a.x += 2 * up - 6 * dn; a.lean = 4 * up - 8 * dn + Math.sin(t * 2.4) * 1.5; a.smear = u >= 1.95 && u < 2.22 ? seg(1.95, 2.22, u) : -1; },
    fx: function (f, a, t, C) { if (a.smear >= 0) { var cx = Math.round(a.x - 2), cy = Math.round(a.y - 16), e = lerp(-110, -215, clamp(a.smear * 2, 0, 1)), s0 = lerp(-110, -215, clamp(a.smear * 1.3 - 0.3, 0, 1)); arcPoints(cx, cy, 13, 16, -179.9, 180, function (X, Y, uu, v) { var ang = Math.atan2(Y - cy, X - cx) * 180 / Math.PI; if (ang > 0) ang -= 360; if (ang < e || ang > s0) return; oset(f, X, Y, v > 0.5 ? C.hot : C.pale, 1.4 * (1 - a.smear)); }); } },
    tick: function (w, a, dt, u, pu, C) { if (pu < 2.06 && u >= 2.06) wMotes(w, a.x - 16, a.y - 10, 5, C.pale, 6, 20); } },
  ghoul: { name: 'Ghoul', size: [32, 22], lights: [[-9, -12, 18, 0.4]], parts: {
    body: { at: [4, 3], rows: ['..........######........', '........##########......', '......#############.....', '....##e##e##########....', '...##################...', '...#OoOoOoO##########...', '...#+++++++###########..', '...#oOoOoOo###.#######..', '....########...########.', '.....######....########.', '.....#..##.....###..###.', '....#...##.....###...###', '...#....##....###....###', '..#.....##....###....###', '.#.#....##....##.....##.', '#.#.#..###...###....###.'] } },
    pose: function (a, u, t) { var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.1, 2.7); a.x += 3 * cr - 10 * lg; a.lean = 6 * cr - 10 * lg + Math.sin(t * 2) * 2; a.sy = 1 - 0.06 * cr + Math.sin(t * 2) * 0.03; },
    tick: function (w, a, dt, u, pu, C) { if (pu < 2.06 && u >= 2.06) { for (var j = 0; j < 3; j++) wLine(w, a.x - 14, a.y - 16 + j * 4, a.x - 28, a.y - 10 + j * 4, C.pale, 0.2 + j * 0.05); wMotes(w, a.x - 24, a.y - 8, 5, C.pale, 6, 18); } if (w.rng() < dt * 1.5) spawn(w, { kind: 'goo', x: a.x - 9 + w.rng() * 5, y: a.y - 11, vx: 0, vy: 0, g: 200, floor: 'stick', life: 1.2, col: C.pale }); } },
  wraith: { name: 'Wraith', size: [26, 30], up: 5, lights: [[-9, -14, 24, 0.55]], parts: {
    body: { at: [8, 2], rows: ['....#####....', '...#######...', '..#########..', '..##+++++##..', '..#+e++e++#..', '..#+++++++#..', '..##+++++##..', '.###########.', '.###########.', '#############', '#############', '#############', '#############', '.###########.', '.###########.', '.###########.', '..##########.', '..#########..', '..#########..', '..##.#####...', '..#..###.#...', '.....#.#.....', '.....#.......'] },
    arm: { at: [1, 12], pivot: [9, 13], rows: ['....#####', '..####...', '.##......', '.#.......'] } },
    pose: function (a, u, t) { var ch = bump(u, 1.3, 1.95, 2.3); a.y += Math.sin(t * 2.1) * 2.5; a.x += Math.sin(t * 1.1) * 2 - 4 * bump(u, 1.95, 2.1, 2.8); a.lean = Math.sin(t * 1.1) * 3 - 5 * ch; a.p.arm = { r: -18 * ch + Math.sin(t * 2.1) * 4 }; a.glow = ch; },
    fx: function (f, a, t, C) { var p = wAt(a, 1, 17), g = a.glow || 0, pp = mApply(partM(a._sp, 'arm', a._base, a.p.arm.r), 1.5, 16.5); p = [Math.floor(pp[0]), Math.floor(pp[1])]; odisc(f, p[0], p[1] + 1, 1.5 + g * 1.0, C.hot, 1.2 + g * 0.5); oset(f, p[0], p[1] - 1 - Math.round(g), C.pale, 1); a._lamp = p; for (var i = 0; i < 6; i++) { var b = wAt(a, 10 + i * 2, 25 + ((i * 3) % 4)); var yy = b[1] + Math.round(2 + 2 * Math.sin(t * 3 + i * 1.3)); if (Math.sin(t * 2.3 + i * 2.1) > -0.3) oset(f, b[0] + Math.round(Math.sin(t * 2 + i) * 1.5), yy, C.dim, 0.25); } },
    tick: function (w, a, dt, u, pu, C) { var p = a._lamp || [a.x - 9, a.y - 14]; if (struck(u, pu)) { for (var i = 0; i < 3; i++) spawn(w, { kind: 'wisp', x: p[0], y: p[1], vx: -80 - i * 20, vy: -20 + i * 20, life: 0.6, col: C.pale, p: i * 2, drag: 0.97 }); wRing(w, p[0], p[1], C.pale); flashLight(w, p[0], p[1], 46, C.pale, 0.3); } if (w.rng() < dt * 4) spawn(w, { kind: 'smoke', x: a.x + (w.rng() - 0.5) * 10, y: a.y - 2, vx: 2, vy: 6 + w.rng() * 5, life: 0.9, col: C.pale, p: w.rng() * 6.28 }); } },
  bone_lord: { name: 'Bone Lord', boss: true, size: [60, 58], lights: [[2, -30, 30, 0.5], [-18, -40, 26, 0.5], [2, -54, 14, 0.5]], parts: {
    body: { at: [20, 1], rows: [
      '.......R..R..R..R.......', '.......r..r..r..r.......', '.......rrrrrrrrrr.......', '.......##########.......', '......############......', '......##ee####ee##......', '......##ee####ee##......', '......#####..#####......', '.......##########.......', '.......#m#m#m#m##.......', '........########........',
      '..####.....##.....####..', '.######...####...######.', '########################', '########################', '.###.mmmmmmmmmmmmmm.###.', '.###...####oo####...###.', '.###.mmmmmmoOommmmm.###.', '.###...####oo####...###.', '.###..mmmmmmmmmmmm..###.', '.###....########....###.', '.##....mmmmmmmmmm....##.', '.##.....########.....##.',
      '.##....##########....##.', '.##...############...##.', '......############......', '.....##############.....', '.....##############.....', '.....##############.....', '....################....', '....################....', '....################....', '...##################...', '...##################...', '...##################...', '..####################..', '..####################..', '..####################..', '..####################..',
      '.######################.', '.######################.', '.######################.', '.######################.', '.######################.', '########################', '########################', '########################', '########################', '########################', '##.###.####.####.###.###', '#...#...##...##...#...##'] },
    arm: { at: [0, 0], pivot: [22, 20], rows: [
      '......oooooooo..........', '...oooOOOOOooooo........', '.ooOOOooo....ooo#.......', 'oOOoo...........##......', 'Ooo..............#......', 'o................##.....', '..................#.....', '..................##....', '...................#....', '...................##...', '....................#...', '....................##..', '.....................#..', '.....................##.', '......................#.', '......................##', '.....................###', '....................###.', '...................####.', '....................###.', '.....................##.', '.....................##.',
      '.....................##.', '......................#.', '......................#.', '......................#.', '......................#.', '......................#.', '......................#.', '......................#.', '......................#.', '......................#.', '......................#.', '......................#.'] } },
    pose: function (a, u, t) { var up = bump(u, 1.0, 1.8, 1.95), dn = bump(u, 1.9, 2.1, 3.0); a.y -= 2 + Math.sin(t * 1.7) * 1.5; a.p.arm = { r: Math.sin(t * 1.3) * 3 + 38 * up - 46 * dn }; a.lean = 3 * up - 5 * dn; a.smear = u >= 1.92 && u < 2.35 ? seg(1.92, 2.35, u) : -1; a.rage = up + dn; },
    fx: function (f, a, t, C) { var i, cx = Math.round(a.x - 6), cy = Math.round(a.y - 34); if (a.smear >= 0) { var e = lerp(-100, -225, clamp(a.smear * 2, 0, 1)), s0 = lerp(-100, -225, clamp(a.smear * 1.3 - 0.3, 0, 1)); arcPoints(cx, cy, 24, 29, -179.9, 180, function (X, Y, uu, v) { var ang = Math.atan2(Y - cy, X - cx) * 180 / Math.PI; if (ang > 0) ang -= 360; if (ang < e || ang > s0) return; oset(f, X, Y, v > 0.5 ? C.hot : C.pale, 1.5 * (1 - a.smear)); }); } for (i = 0; i < 3; i++) { var an = t * (1.2 + (a.rage || 0)) + i * 2.094, sx = Math.round(a.x + 2 + Math.cos(an) * 25), sy = Math.round(a.y - 30 + Math.sin(an) * 7 + Math.sin(t * 2 + i) * 2), back = Math.sin(an) < 0; if (back) continue; orect(f, sx - 1, sy - 2, 4, 3, C.pale, 0.7); orect(f, sx, sy + 1, 2, 1, C.dim, 0.2); oset(f, sx - 1, sy - 1, W_FILL, 0); oset(f, sx + 1, sy - 1, W_FILL, 0); oset(f, sx + 3, sy, C.dim, 0.3); oset(f, sx + 4, sy + 1, C.dim, 0.2); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 2.1 && u >= 2.1) { wWave(w, a.x - 22, C.pale); w.shake = 4; flashLight(w, a.x - 22, a.y - 20, 70, C.pale, 0.35); wMotes(w, a.x - 24, a.y - 6, 14, C.pale, 30, 50); } if (r() < dt * 5) spawn(w, { kind: 'mote', x: a.x + 2 + (r() - 0.5) * 4, y: a.y - 40, vx: (r() - 0.5) * 8, vy: -8 - r() * 8, life: 0.8, col: C.pale }); if (r() < dt * 2) spawn(w, { kind: 'mote', x: a.x + 2 + (r() - 0.5) * 10, y: a.y - 56, vx: 0, vy: -8, life: 0.6, col: C.alt }); } },

  // ---- Ember Deep ----------------------------------------------------------------------------------
  fire_imp: { name: 'Fire imp', alt: W_EMBER, size: [26, 22], up: 14, lights: [[7, -8, 20, 0.5]], parts: {
    wing: { at: [14, 2], pivot: [15, 8], rows: ['....#...', '...##..#', '..###.##', '.#######', '########', '.###.##.', '..#..#..'] },
    body: { at: [4, 3], rows: ['..#.......#.....', '..##.....##.....', '...#######......', '..#########.....', '..#e##e####.....', '..#########.....', '...#mmm###......', '....#####....#..', '...#######...#..', '..#########.#...', '.#.#######.##...', '...#######......', '....##.##.......', '...##...##......'] } },
    pose: function (a, u, t) { var wd = bump(u, 1.4, 1.9, 2.0), sp = bump(u, 1.95, 2.05, 2.5); a.p.wing = { r: Math.sin(t * 17) * 26 }; a.y += Math.sin(t * 3.4) * 3; a.x += Math.sin(t * 1.9) * 3 + 4 * wd - 5 * sp; a.lean = 8 * wd - 12 * sp; a.puff = wd; },
    fx: function (f, a, t, C) { var p = wAt(a, 17, 9); wFlame(f, p[0], p[1], 5, t, C.alt, C.altHot, 1); p = wAt(a, 11, 2); wFlame(f, p[0], p[1], 3, t, C.alt, C.altHot, 4); if (a.puff > 0.2) { p = wAt(a, 3, 10); odisc(f, p[0], p[1], a.puff * 2.2, C.altHot, 1.5); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (struck(u, pu)) { spawn(w, { kind: 'fire', x: a.x - 10, y: a.y - 10, vx: -95, vy: 22, life: 0.55, col: C.alt, hot: C.altHot }); flashLight(w, a.x - 10, a.y - 10, 40, C.alt, 0.3); } if (r() < dt * 6) spawn(w, { kind: 'spark', x: a.x + 8, y: a.y - 12, vx: (r() - 0.5) * 10, vy: -10 - r() * 16, g: -20, life: 0.5, col: C.alt, hot: C.altHot }); } },
  crystal_beetle: { name: 'Crystal beetle', size: [30, 18], lights: [[3, -12, 22, 0.5]], parts: {
    body: { at: [2, 2], rows: ['............O.....o.......', '.......o....O....oO.......', '.......oO..oO...ooO..o....', '......#oo##oo###oo##oo....', '....##################....', '..######################..', '.#e#####################..', '####.###################..', '#.######################..', '#..####################...', '..#..#...#....#...#..#....', '.#...#...#....#...#...#...', '.#...#...#....#...#...#...'] } },
    pose: function (a, u, t) { var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.1, 2.7); a.x += 3 * cr - 9 * lg + Math.round(Math.sin(t * 6)) * 0.5; a.sy = 1 - 0.08 * cr; a.lean = 4 * cr - 5 * lg; a.flare = cr + lg; },
    fx: function (f, a, t, C) { var G = [[14, 2], [20, 3], [9, 3], [23, 4]]; for (var i = 0; i < G.length; i++) { var q = ((t * 0.7 + i * 0.37) % 1.4) / 0.3; if (q < 1 || a.flare > 0.5) { var p = wAt(a, G[i][0], G[i][1]), s = a.flare > 0.5 ? 1 : Math.sin(q * Math.PI); oset(f, p[0], p[1], [1, 1, 1], 1.8 * s); if (s > 0.5) { oset(f, p[0] - 1, p[1], C.pale, 0.8); oset(f, p[0] + 1, p[1], C.pale, 0.8); oset(f, p[0], p[1] - 1, C.pale, 0.8); oset(f, p[0], p[1] + 1, C.pale, 0.8); } } } },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { for (var i = 0; i < 4; i++) spawn(w, { kind: 'ray', x: a.x - 2 + i * 4, y: a.y - 14, a: -Math.PI * (0.62 + i * 0.07), len: 12, vx: -70 + i * 8, vy: -40, g: 200, life: 0.5, col: C.pale }); flashLight(w, a.x, a.y - 14, 44, C.pale, 0.3); } } },
  deep_horror: { name: 'Deep horror', size: [36, 36], up: 4, lights: [[0, -22, 30, 0.45]], parts: function () { var ten = ['.##.', '.##.', '.##.', '##..', '##..', '##..', '.##.', '.##.', '..##', '..##', '..#.', '.##.', '.#..', '.#..']; return {
    t1: { at: [7, 20], pivot: [8, 21], rows: ten }, t2: { at: [13, 22], pivot: [14, 23], rows: ten }, t3: { at: [19, 22], pivot: [20, 23], rows: ten }, t4: { at: [25, 20], pivot: [26, 21], rows: ten },
    body: { at: [7, 5], rows: wOval(22, 20).map(function (r, y) { return y === 15 ? r.replace(/#/g, function (c, i) { return i > 4 && i < 17 ? (i % 2 ? 'm' : '+') : '#'; }) : r; }) } }; },
    pose: function (a, u, t) { var op = bump(u, 1.3, 1.9, 2.6); for (var i = 1; i <= 4; i++) a.p['t' + i] = { r: Math.sin(t * 2.2 + i * 1.1) * 16 + (i - 2.5) * -8 * op + (i - 2.5) * 6 }; a.y += Math.sin(t * 1.6) * 2.5 - 3 * op; a.sx = 1 + Math.sin(t * 1.6) * 0.03 + 0.08 * op; a.sy = 1 - Math.sin(t * 1.6) * 0.03 + 0.06 * op; a.open = op; },
    fx: function (f, a, t, C) { var p = wAt(a, 15, 12), E = [[10, 8, 0.3], [21, 7, 1.9], [24, 13, 3.1], [9, 15, 4.4], [19, 17, 5.2], [14, 6, 2.5]], i, look = Math.round(Math.sin(t * 0.8) * 1.2); odisc(f, p[0], p[1], 3.3, C.pale, 0.9 + (a.open || 0)); odisc(f, p[0] - 1 + look, p[1], 1.4, W_FILL, 0); oset(f, p[0] - 2 + look, p[1] - 1, [1, 1, 1], 1.2); for (i = 0; i < E.length; i++) { if ((a.open || 0) < 0.5 && Math.sin(t * 1.3 + E[i][2] * 3) < 0.1) continue; p = wAt(a, E[i][0], E[i][1]); oset(f, p[0], p[1], C.hot, 1.2); oset(f, p[0] + 1, p[1], C.pale, 0.7); } },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wRing(w, a.x, a.y - 20, C.pale, true); flashLight(w, a.x, a.y - 20, 60, C.pale, 0.4); for (var i = 0; i < 6; i++) { var an = Math.PI * (0.75 + i * 0.1); spawn(w, { kind: 'ray', x: a.x - 4, y: a.y - 20, a: an, len: 10 + w.rng() * 8, vx: Math.cos(an) * 60, vy: Math.sin(an) * 60, life: 0.35, col: C.pale }); } } if (w.rng() < dt * 1.5) spawn(w, { kind: 'goo', x: a.x + (w.rng() - 0.5) * 18, y: a.y - 6, vx: 0, vy: 0, g: 160, floor: 'stick', life: 1.2, col: C.pale }); } },
  deep_maw: { name: 'Deep Maw', boss: true, alt: W_EMBER, size: [64, 50], lights: [[-22, -40, 30, 0.7], [-8, -18, 30, 0.5]],
    frames: [0.26, 0.42, 0.6].map(function (sl) { return function () { var cx = 38, cy = 27, rx = 23, ry = 21, ax = 44, ay = 27; return {
      tail: { at: [52, 14], pivot: [53, 26], rows: ['........##', '......####', '....#####.', '..######..', '.######...', '######....', '######....', '######....', '.######...', '..######..', '....#####.', '......####', '........##'] },
      fin: { at: [30, 0], rows: ['......#.....#.....#...', '.....##....##....##...', '....###...###...###...', '...####..####..####...', '..#####.#####.#####...', '.#####################', '######################'] },
      body: { at: [0, 0], rows: wRows(64, 50, function (x, y) { var dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; if (dx * dx + dy * dy > 1) return '.'; if (x >= ax) return '#'; var open = (ax - x) * sl + 0.5, d = Math.abs(y + 0.5 - ay); if (d > open + 2.5) return '#'; if (d > open) return ((x >> 1) % 2) ? '#' : (d > open + 1.2 ? 'o' : 'O'); if (d > open - 2.2 && ((x >> 1) % 2) === 0) return 'o'; return x > ax - 9 ? (d < 1.6 ? 'r' : 'd') : x > ax - 15 ? 'd' : '+'; }) },
      eye: { at: [38, 10], rows: ['.ee.', 'eOOe', '.ee.'] } }; }; }),
    pose: function (a, u, t) { var snap = bump(u, 1.92, 2.02, 2.4), wd = bump(u, 1.2, 1.85, 1.95); var open = 0.5 + 0.5 * Math.sin(t * 1.6) * 0.5 + wd - 2 * snap; a.frame = open > 0.95 ? 2 : open > 0.2 ? 1 : 0; a.p.tail = { r: Math.sin(t * 2.4) * 10 }; a.y += 3 + Math.sin(t * 1.3) * 1.5; a.x += 3 * wd - 9 * snap; a.lean = -3 * wd + 5 * snap; a.snap = snap; a.wd = wd; },
    fx: function (f, a, t, C) { var p0 = wAt(a, 34, 7), sway = Math.sin(t * 1.9) * 3, tip = [p0[0] - 24 + sway, p0[1] + 5 + Math.sin(t * 2.7) * 2], i, n = 14; for (i = 0; i <= n; i++) { var s = i / n, x = lerp(p0[0], tip[0], s), y = lerp(p0[1], tip[1], s) - Math.sin(s * Math.PI) * 9; oset(f, x, y, W_FILL, 0); } var pl = 0.75 + 0.25 * Math.sin(t * 4); odisc(f, tip[0], tip[1] + 2, 2.2, C.hot, 2.0 * pl + (a.wd || 0)); oset(f, tip[0], tip[1] + 2, [1, 1, 1], 1); a._lure = tip; },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng, L = a._lure || [a.x - 22, a.y - 40]; if (pu < 2.02 && u >= 2.02) { w.shake = 5; wWave(w, a.x - 18, C.pale); flashLight(w, a.x - 20, a.y - 22, 70, C.pale, 0.35); for (var i = 0; i < 14; i++) spawn(w, { kind: 'spark', x: a.x - 22 + (r() - 0.5) * 10, y: a.y - 24, vx: -30 - r() * 110, vy: -70 + r() * 110, g: 160, floor: 0.3, life: 0.4 + r() * 0.4, col: C.pale, hot: C.hot }); } if (r() < dt * 5) spawn(w, { kind: 'mote', x: L[0] + (r() - 0.5) * 6, y: L[1] + 2, vx: (r() - 0.5) * 6, vy: 6 + r() * 6, life: 0.7, col: C.pale }); if (r() < dt * 4) spawn(w, { kind: 'spark', x: a.x - 2, y: a.y - 22, vx: -20 - r() * 20, vy: -6 - r() * 14, g: -20, life: 0.6, col: C.alt, hot: C.altHot }); } },

  // ---- props ---------------------------------------------------------------------------------------
  chest: { name: 'Chest', size: [22, 18], lights: [[0, -9, 26, 0.6, 'alt']], parts: {
    body: { at: [2, 9], rows: ['##################', '#+######rr######+#', '#+######dd######+#', '#+##############+#', '#+##############+#', '#+##############+#', '##################', '##################', '#.##############.#'] },
    lid: { at: [2, 3], pivot: [19, 8], rows: ['..##############..', '.################.', '##################', '#+##############+#', '#+######rr######+#', '##################'] } },
    pose: function (a, u, t) { var op = bump(u, 1.2, 1.7, 3.3); a.p.lid = { r: 28 * op, y: -Math.round(op) }; a.open = op; a.sy = 1 + 0.06 * bump(u, 1.2, 1.35, 1.6); },
    fx: function (f, a, t, C) { var k = a.open || 0, i; for (i = 1; i <= 16; i++) { var p = wAt(a, 2 + i, 9); oset(f, p[0], p[1], k > 0.3 ? C.altHot : C.alt, 0.5 + 1.6 * k); if (k > 0.5) oset(f, p[0], p[1] - 1, C.alt, 1.2 * k); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 1.45 && u >= 1.45) { flashLight(w, a.x, a.y - 10, 50, C.alt, 0.5); for (var i = 0; i < 7; i++) spawn(w, { kind: 'gold', x: a.x + (r() - 0.5) * 10, y: a.y - 10, vx: (r() - 0.5) * 90, vy: -80 - r() * 60, g: 240, life: 2, home: { after: 0.45 + i * 0.05, x: function () { return W - 6; }, y: function () { return 5; }, speed: 150 } }); } if ((a.open || 0) > 0.5 && r() < dt * 14) spawn(w, { kind: 'mote', x: a.x + (r() - 0.5) * 14, y: a.y - 9, vx: (r() - 0.5) * 8, vy: -16 - r() * 22, life: 0.7, col: C.alt }); } },
  locked_gate: { name: 'Locked gate', size: [34, 44], lights: [[0, -20, 22, 0.5, 'alt']], parts: {
    body: { at: [1, 1], rows: wRows(32, 43, function (x, y) { var dx = (x + 0.5 - 16) / 16, top = y < 16 ? Math.sqrt(Math.max(0, 1 - Math.pow((16 - y - 0.5) / 16, 2))) : 1; if (Math.abs(dx) > top) return '.'; var inner = y < 16 ? Math.sqrt(Math.max(0, 1 - Math.pow((16 - y - 0.5) / 12, 2))) * 0.75 : 0.75; if (y >= 4 && Math.abs(dx) <= inner) { if (y >= 19 && y <= 26 && x >= 12 && x <= 19) return (x === 15 || x === 16) && (y === 22 || y === 23 || y === 24) ? '#' : (y === 19 || y === 26 || x === 12 || x === 19) ? 'd' : 'r'; return (x % 5 === 1) || y === 12 || y === 32 ? '#' : '.'; } return (y % 8 === 7 && Math.abs(dx) > inner) ? '+' : '#'; }) } },
    pose: function (a, u, t) { a.rattle = bump(u, 1.8, 1.9, 2.4); a.x += Math.round(Math.sin(t * 50) * 1.2 * a.rattle); },
    fx: function (f, a, t, C) { var p = wAt(a, 16, 24), pl = 0.6 + 0.4 * Math.sin(t * 2.5); oset(f, p[0], p[1], C.altHot, 1.4 * pl + 2 * (a.rattle || 0)); oset(f, p[0] + 1, p[1], C.altHot, 1.4 * pl); },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wRing(w, a.x, a.y - 20, C.alt); for (var i = 0; i < 6; i++) spawn(w, { kind: 'spark', x: a.x, y: a.y - 20, vx: (w.rng() - 0.5) * 80, vy: -30 - w.rng() * 50, g: 260, floor: 0.4, life: 0.6, col: C.alt, hot: C.altHot }); } } },
  rune_seal: { name: 'Rune seal', size: [30, 32], lights: [[0, -15, 26, 0.55]], parts: {
    body: { at: [1, 2], rows: wRows(28, 30, function (x, y) { var dx = (x + 0.5 - 14) / 14, dy = (y + 0.5 - 14) / 14, d = Math.sqrt(dx * dx + dy * dy); if (y >= 26) return x >= 4 && x <= 23 ? '#' : '.'; if (d > 1) return '.'; if (d > 0.8 && d < 0.9) return 'm'; return '#'; }) } },
    pose: function (a, u, t) { a.wake = bump(u, 1.2, 2.0, 3.2); },
    fx: function (f, a, t, C, u) { var R = [['o.o', 'ooo', '.o.'], ['oo.', '.oo', 'oo.'], ['.o.', 'ooo', 'o.o'], ['o..', 'ooo', '..o'], ['ooo', 'o.o', '.o.'], ['.oo', 'oo.', '.oo']], k = a.wake || 0, c = wAt(a, 14, 15), i, x, y; for (i = 0; i < 6; i++) { var an = i * Math.PI / 3 - Math.PI / 2 + t * 0.25 * k, lit = k > 0.05 ? clamp(k * 7 - i, 0, 1) : (((t * 1.2) | 0) % 6 === i ? 0.5 : 0.12), px = Math.round(c[0] + Math.cos(an) * 8.5), py = Math.round(c[1] + Math.sin(an) * 8.5); for (y = 0; y < 3; y++) for (x = 0; x < 3; x++) if (R[i][y][x] === 'o') oset(f, px + x - 1, py + y - 1, lit > 0.7 ? C.hot : lit > 0.3 ? C.pale : C.dim, lit * 1.4); } if (k > 0.3) { odisc(f, c[0], c[1], 1 + 2.2 * k, C.hot, 1.5 * k); } else { oset(f, c[0], c[1], C.dim, 0.2); } },
    tick: function (w, a, dt, u, pu, C) { if (pu < 2.05 && u >= 2.05) { wRing(w, a.x, a.y - 15, C.pale, true); flashLight(w, a.x, a.y - 15, 56, C.pale, 0.5); wMotes(w, a.x, a.y - 15, 12, C.pale, 20, 40); } } },
  rubble: { name: 'Rubble', size: [34, 20], lights: [[-10, -10, 16, 0.4]], parts: {
    body: { at: [1, 2], rows: ['..............####..............', '....O.......#######.............', '...ooo.....#########....####....', '..ooooo...###########..######...', '....m....+###########.########..', '..#####..#####################..', '.#######.######################.', '.#######+######################.', '#########################+#####.', '###############+################', '################################', '################################', '################################', '.##############################.', '.##############################.', '################################', '################################', '################################'] } },
    pose: function (a, u, t) { a.hit = bump(u, 1.95, 2.02, 2.4); a.x += Math.round(Math.sin(t * 60) * a.hit); },
    fx: function (f, a, t, C) { var S = [[22, 3, 2], [27, 6, 1], [12, 0, 1]]; for (var i = 0; i < S.length; i++) { var p = wAt(a, S[i][0], S[i][1]), pl = 0.7 + 0.3 * Math.sin(t * 1.6 + i * 2); orect(f, p[0] - S[i][2], p[1], S[i][2] * 2 + 1, 1, C.pale, 0.8 * pl); orect(f, p[0] - S[i][2] + 1, p[1] - 1, Math.max(1, S[i][2] * 2 - 1), 1, C.hot, 1.0 * pl); } },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wBits(w, a.x, a.y - 14, 12, 110); w.shake = 2.5; } } },
  wanderer: { name: 'Hurt wanderer', size: [24, 22], lights: [[-9, -7, 24, 0.6, 'alt']], parts: {
    body: { at: [6, 5], rows: ['#.........#..', '##..####.##..', '.#########...', '..#e##e###...', '..########...', '...######....', '...#######...', '..#########..', '.###########.', '.####o######.', '.###ooo#####.', '.####o######.', '..##########.', '.#####..#####', '######..#####'] },
    lamp: { at: [0, 11], rows: ['..##..', '.#rr#.', '.rRRr.', '.rRRr.', '.#rr#.', '.####.'] } },
    pose: function (a, u, t) { a.sy = 1 + Math.sin(t * 2.2) * 0.03; a.lean = Math.sin(t * 1.1) * 2; a.heal = bump(u, 1.6, 2.1, 3.2); },
    fx: function (f, a, t, C) { var k = a.heal || 0, p = wAt(a, 11, 15); if (k > 0.05) { arcPoints(p[0], p[1] - 6 + Math.round(10 * (1 - k)), 8, 9, -180, 180, function (X, Y, uu) { if (Math.abs(Y - (p[1] - 6 + Math.round(10 * (1 - k)))) < 3) oset(f, X, Y, C.pale, 1.2 * k); }); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (u > 1.7 && u < 2.8 && r() < dt * 14) spawn(w, { kind: 'mote', x: a.x + (r() - 0.5) * 16, y: a.y - 2, vx: 0, vy: -24 - r() * 20, life: 0.6, col: C.pale }); if (r() < dt * 2) spawn(w, { kind: 'mote', x: a.x - 9 + (r() - 0.5) * 2, y: a.y - 10, vx: (r() - 0.5) * 4, vy: -8, life: 0.6, col: C.alt }); } },
  campfire: { name: 'Camp', alt: W_EMBER, size: [46, 30], lights: [[-12, -8, 40, 0.6, 'alt']], parts: {
    tent: { at: [20, 3], rows: wRows(26, 27, function (x, y) { var hw = y * 0.48 + 0.5; if (Math.abs(x + 0.5 - 13) > hw) return '.'; if (y > 12 && Math.abs(x + 0.5 - 13) < (y - 12) * 0.22 + 0.5) return '+'; return '#'; }) },
    logs: { at: [3, 25], rows: ['..#......#..', '.###....###.', '############', '.##########.'] } },
    pose: function (a, u, t) { a.sy = 1; },
    fx: function (f, a, t, C) { var p = wAt(a, 9, 25), i; for (i = -2; i <= 2; i++) wFlame(f, p[0] + i, p[1], 7 - Math.abs(i) * 2 + ((hash2(i + 5, (t * 9) | 0) * 2) | 0), t, C.alt, C.altHot, i * 2.3, 0.4); var top = wAt(a, 33, 3); for (i = 0; i < 6; i++) oset(f, top[0], top[1] - i, W_FILL, 0); for (i = 0; i < 7; i++) { var wy = Math.round(Math.sin(t * 4 + i * 0.8) * (i / 5)); orect(f, top[0] + 1 + i, top[1] - 6 + wy, 1, i < 5 ? 3 : 2, i % 3 === 2 ? mul(W_GOLD, 0.7) : W_GOLD, 0.5); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (r() < dt * 9) spawn(w, { kind: 'spark', x: a.x - 14 + (r() - 0.5) * 6, y: a.y - 10, vx: (r() - 0.5) * 16, vy: -18 - r() * 26, g: -16, life: 0.8 + r() * 0.6, col: C.alt, hot: C.altHot }); } },

  // ---- currency and resources (16 by 16, as the game's icons are) -----------------------------------
  i_gold: { name: 'Gold', size: [16, 16], icon: true, lights: [], parts: { body: { at: [3, 3], rows: ['...rrrr...', '.rrRRRRrr.', '.rRrrrrdr.', 'rRrrRRrrdr', 'rRrRrrdrdr', 'rRrRrrdrdr', 'rRrrdddrdr', '.rRrrrrdr.', '.rrddddrr.', '...rrrr...'] } },
    pose: function (a, u, t) { a.sx = 0.3 + 0.7 * Math.abs(Math.cos(t * 1.5)); a.y -= 2 + Math.round(Math.sin(t * 2.2) * 1); },
    tick: function (w, a, dt, u, pu, C) { if (w.rng() < dt * 1.2) spawn(w, { kind: 'glint', x: Math.round(a.x - 3 + w.rng() * 6), y: Math.round(a.y - 10 + w.rng() * 6), vx: 0, vy: 0, life: 0.4, col: C.alt }); } },
  i_glowcap: { name: 'Glowcap', size: [16, 16], icon: true, pale: 'moss', lights: [], parts: { body: { at: [2, 2], rows: ['....oooo....', '..ooOOoooo..', '.oOOoooOooo.', 'ooOoooooOooo', 'oooooooooooo', 'mmmmmmmmmmmm', '....+mm+....', '....+mm+....', '....+mm+....', '....mmm+....', '...mmmmm....', '..#######...'] } },
    pose: function (a, u, t) { a.sy = 1 + Math.sin(t * 2) * 0.04; a.sx = 1 - Math.sin(t * 2) * 0.03; },
    tick: function (w, a, dt, u, pu, C) { if (w.rng() < dt * 3) spawn(w, { kind: 'mote', x: a.x + (w.rng() - 0.5) * 12, y: a.y - 8, vx: (w.rng() - 0.5) * 6, vy: -5 - w.rng() * 6, life: 1.1, col: C.pale }); } },
  i_clay: { name: 'Clay', size: [16, 16], icon: true, pale: 'clay', lights: [], parts: { body: { at: [1, 4], rows: ['....mmmmmm....', '..mmoooommmm..', '.mmoommmmmmmm.', '.mommmOOmmmmm.', 'mmmmmOmmOmmmmm', 'mmmmOmOmmOmmmm', 'mmmmOmmOOmmmmm', '.mmmmOmmmmmmm.', '.mmmmmOOOmmmm.', '..mmmmmmmmmm..', '...++++++++...'] } },
    pose: function (a, u, t) { a.sy = 1 + Math.sin(t * 1.5) * 0.02; },
    tick: function () {} },
  i_bone: { name: 'Old bone', size: [16, 16], icon: true, pale: 'crypt', lights: [], parts: { body: { at: [1, 2], rows: ['..........oO..', '.........oOOoo', '.........oooOo', '........mooo..', '.......moo....', '......moo.....', '.....moo......', '....moo.......', '..ooom........', 'oOooo.........', 'ooOOo.........', '..oo..........'] } },
    pose: function (a, u, t) { a.lean = Math.sin(t * 1.4) * 5; a.y -= 1; },
    tick: function (w, a, dt, u, pu, C) { if (w.rng() < dt * 1.5) spawn(w, { kind: 'mote', x: a.x + (w.rng() - 0.5) * 12, y: a.y - 4 - w.rng() * 8, vx: 0, vy: -5, life: 0.9, col: C.pale }); } },
  i_ember: { name: 'Ember', size: [16, 16], icon: true, alt: W_EMBER, pale: 'deep', lights: [], parts: { body: { at: [2, 7], rows: ['...######...', '.####r#####.', '####rR#r####', '###rRr##r###', '##r#r###Rr##', '.###r##rR##.', '..########..'] } },
    pose: function (a, u, t) { },
    fx: function (f, a, t, C) { var p = wAt(a, 8, 7); for (var i = -1; i <= 1; i++) wFlame(f, p[0] + i * 2, p[1], 5 - Math.abs(i) * 2, t, C.alt, C.altHot, i * 2.1 + 1); },
    tick: function (w, a, dt, u, pu, C) { if (w.rng() < dt * 5) spawn(w, { kind: 'spark', x: a.x + (w.rng() - 0.5) * 6, y: a.y - 9, vx: (w.rng() - 0.5) * 10, vy: -10 - w.rng() * 14, g: -14, life: 0.7, col: C.alt, hot: C.altHot }); } }
};

// A scene: one area's cave (or a plain dark plate for icons) with a list of things standing in it.
// opt.things: [{ id, x, off (seconds into its loop), pale (another area's tint) }]. opt.loot: the first
// thing is killed on a loop and drops gold.
function makeScene(areaKey, opt) {
  var S = { name: 'scene', k: 1, on: function () { }, dark: opt.dark || 0.3 }, A = AREAS[areaKey], D = A.D.map(hex), FLORA = hex(A.flora), FLORA2 = hex(A.flora2), ICE = hex('e2ffff'), HOT = hex('ffe2a8');
  var list = opt.things, sps = [], CYC = 4.0, plain = !!opt.plain;
  S.init = function (w) {
    list.forEach(function (it, i) {
      var T = THINGS[it.id], pale = PALE[it.pale || T.pale || areaKey], pal = wpal(pale, T.alt ? hex(T.alt) : null);
      var mk = function (parts) { var s = makeSprite(T.size[0], T.size[1], T.pivot || [T.size[0] >> 1, T.size[1] - 1], pal, typeof parts === 'function' ? parts() : parts); s.pal = pal; return s; };
      var alts = T.frames ? T.frames.map(mk) : [mk(T.parts)];
      sps[i] = { T: T, alts: alts, pal: pal, C: { pale: pale, hot: pal.O, dim: pal.m, alt: pal.r, altHot: pal.R } };
    });
    var bg = w.bg = { col: new Float32Array(W * H * 3), solid: new Uint8Array(W * H) }, x, y, i;
    function ridge(x, base, amp, f1, ph) { return base - Math.round(amp * (0.55 * Math.abs(Math.sin(x * f1 + ph)) + 0.3 * Math.abs(Math.sin(x * f1 * 2.7 + ph * 3)) + 0.15 * Math.sin(x * f1 * 6.1))); }
    function hang(x, base, amp, f1, ph) { return base + Math.round(amp * (0.6 * Math.pow(Math.abs(Math.sin(x * f1 + ph)), 3) + 0.4 * Math.pow(Math.abs(Math.sin(x * f1 * 2.3 + ph * 2)), 4))); }
    function put(x, y, col) { if (x < 0 || y < 0 || x >= W || y >= H) return; var i3 = (y * W + x) * 3; bg.col[i3] = col[0]; bg.col[i3 + 1] = col[1]; bg.col[i3 + 2] = col[2]; }
    var ph = opt.phase || 0;
    w.shrooms = []; w.torches = []; w.candles = []; w.vines = []; w.spores = []; w.acts = null;
    if (plain) { for (i = 0; i < W * H; i++) { var pc = mul(W_MID, 0.55 + 0.25 * ((i / W) | 0) / H); bg.col[i * 3] = pc[0]; bg.col[i * 3 + 1] = pc[1]; bg.col[i * 3 + 2] = pc[2]; } return; }
    w.ceilC = function (x) { return hang(x, 5, 7, 0.09, 0.4 + ph) + (hash2(x >> 1, 3) < 0.3 ? 1 : 0); };
    var gx = opt.glowX === undefined ? 0.6 : opt.glowX;
    for (y = 0; y < H; y++) for (x = 0; x < W; x++) {
      var g = y / H + (bayer(x, y) - 0.5) * 0.09, col = g < 0.22 ? D[3] : g < 0.45 ? D[4] : g < 0.62 ? D[5] : D[6], sol = 0;
      var glowX = Math.exp(-Math.pow((x - W * gx) / (W * 0.24), 2)) * Math.exp(-Math.pow((y - FLOOR * 0.68) / (FLOOR * 0.43), 2)), dz = (bayer(x, y) - 0.5) * 0.2;
      if (glowX + dz > 0.55) col = D[7]; else if (glowX + dz > 0.3 && col !== D[6]) col = D[6];
      if (y > ridge(x, FLOOR - 4, 23, 0.021, 0.8 + ph) || y < hang(x, 2, 15, 0.03, 2.0 + ph)) col = D[5];
      if (y > ridge(x, FLOOR - 2, 16, 0.037, 2.6 + ph) || y < hang(x, 2, 13, 0.043, 0.2 + ph)) col = D[4];
      if (y > ridge(x, FLOOR, 9, 0.06, 0.5 + ph) || y < hang(x, 4, 9, 0.07, 1.1 + ph)) col = D[3];
      if (y >= FLOOR || y < w.ceilC(x)) { sol = 1; col = y === FLOOR ? D[3] : y === FLOOR + 1 && hash2(x, 2) < 0.5 ? D[2] : D[1]; if (y > FLOOR + 10 || y < w.ceilC(x) - 6) col = D[0]; }
      var i3 = (y * W + x) * 3; bg.col[i3] = col[0]; bg.col[i3 + 1] = col[1]; bg.col[i3 + 2] = col[2]; bg.solid[y * W + x] = sol;
    }
    var st = [[W - 7, 13, 3], [4, 8, 2]];
    for (i = 0; i < st.length; i++) for (y = 0; y < st[i][1]; y++) { var hw = Math.max(0, Math.round(st[i][2] * (1 - Math.pow(y / st[i][1], 1.6)))); for (x = -hw; x <= hw; x++) put(st[i][0] + x, FLOOR - 1 - y, x === -hw && hw > 0 ? D[3] : D[1]); }
    if (A.torches) { w.torches = [[14, FLOOR - 34]]; for (i = 0; i < w.torches.length; i++) { for (y = 0; y < 7; y++) put(w.torches[i][0], w.torches[i][1] + y, D[0]); for (x = -2; x <= 2; x++) { put(w.torches[i][0] + x, w.torches[i][1], D[0]); put(w.torches[i][0] + x, w.torches[i][1] + 1, D[0]); } } }
    else if (areaKey === 'crypt') { w.candles = [[8, 0], [12, 2], [W - 14, 1]]; for (i = 0; i < w.candles.length; i++) for (y = 0; y < 4 + w.candles[i][1]; y++) put(w.candles[i][0], FLOOR - 1 - y, D[6]); }
    else { w.shrooms = [[6, 4], [12, 6], [W - 16, 4]]; for (i = 0; i < w.shrooms.length; i++) for (y = 0; y < w.shrooms[i][1]; y++) put(w.shrooms[i][0], FLOOR - 1 - y, D[2]); }
    if (areaKey !== 'crypt') w.vines = [[22, 7], [W - 12, 9]];
    for (i = 0; i < 8; i++) w.spores.push({ x: w.rng() * W, y: 8 + w.rng() * 50, p: w.rng() * 6.28, s: 0.3 + w.rng(), c: w.rng() < 0.3 ? 1 : 0 });
  };
  function acts(w) {
    var out = [];
    list.forEach(function (it, i) {
      var T = sps[i].T, u = (w.time + (it.off || 0)) % CYC, a = { x: it.x, y: FLOOR - (T.up || 0) - (it.up || 0), sx: 1, sy: 1, lean: 0, p: {}, u: u, frame: 0, smear: -1 };
      if (opt.loot && i === 0) {  // struck dead at 2.0, back at 3.4
        var lu = w.time % CYC; a.u = u = lu < 1.9 ? lu * 0.4 : 0.5; a.dead = lu >= 2.0 && lu < 3.3; a.dither = lu >= 3.3 ? seg(3.3, 3.9, lu) : 1; a.flash = lu >= 1.92 && lu < 2.0; a.lu = lu;
      }
      T.pose(a, u, w.time, w); out.push(a);
    });
    return out;
  }
  S.tick = function (w, P, dt) {
    var A2 = acts(w), prev = w.acts;
    for (var i = 0; i < A2.length; i++) {
      var a = A2[i], pu = prev ? prev[i].u : a.u, T = sps[i].T; if (pu > a.u) pu = -1;
      if (prev) { a._lamp = prev[i]._lamp; a._lure = prev[i]._lure; }
      if (opt.loot && i === 0) {
        var pl = prev ? prev[i].lu : a.lu, r = w.rng, C = sps[i].C; if (pl > a.lu) pl = -1;
        if (pl < 1.72 && a.lu >= 1.72) wLine(w, 6, FLOOR - 26, a.x, a.y - 7, hex('4aa8ff'), 0.3, true);
        if (pl < 2.0 && a.lu >= 2.0) {
          pop(w, a.x, a.y - 16, '24', { col: hex('4aa8ff'), scale: 2, life: 1.0 }); w.shake = 3; flashLight(w, a.x, a.y - 8, 60, C.pale, 0.35); wRing(w, a.x, a.y - 7, C.pale);
          for (var k = 0; k < 14; k++) spawn(w, { kind: 'goo', x: a.x + (r() - 0.5) * 12, y: a.y - 4 - r() * 8, vx: (r() - 0.5) * 150, vy: -50 - r() * 90, g: 300, floor: 'stick', life: 1.3, col: C.pale });
          for (k = 0; k < 6; k++) spawn(w, { kind: 'gold', x: a.x + (r() - 0.5) * 10, y: a.y - 8, vx: (r() - 0.5) * 110, vy: -90 - r() * 60, g: 280, floor: 0.45, life: 2.4, home: { after: 0.75 + k * 0.06, x: function () { return W - 8; }, y: function () { return 6; }, speed: 150, done: function (w2) { flashLight(w2, W - 8, 6, 22, W_GOLD, 0.2); } } });
          spawn(w, { kind: 'cap', x: a.x, y: a.y - 8, vx: 26, vy: -120, g: 280, floor: 0.4, life: 2.6, col: C.pale, home: { after: 1.05, x: function () { return W - 8; }, y: function () { return 6; }, speed: 150, done: function (w2) { flashLight(w2, W - 8, 6, 22, C.pale, 0.2); } } });
        }
        if (!a.dead && a.lu < 2.0) T.tick(w, a, dt, a.u, pu, C);
        continue;
      }
      if (T.tick) T.tick(w, a, dt, a.u, pu, sps[i].C);
    }
    w.acts = A2;
  };
  S.draw = function (w) {
    var f = w.frame, i, x, y, t = w.time, p, u, A2 = w.acts || acts(w);
    f.col.set(w.bg.col); f.solid.set(w.bg.solid); if (!f.own) f.own = new Uint8Array(W * H); OWN = 0;
    if (!plain) {
      for (y = 0; y < FLOOR; y++) for (x = 0; x < W; x++) {
        var q = (y * W + x) * 3; if (f.solid[y * W + x]) continue;
        var fg = clamp((y - (FLOOR - 26)) / 26, 0, 1); fg = fg * fg * (0.10 + 0.07 * Math.sin(x * 0.045 + t * 0.5) * Math.sin(x * 0.021 - t * 0.3));
        f.col[q] += fg * A.fog[0]; f.col[q + 1] += fg * A.fog[1]; f.col[q + 2] += fg * A.fog[2];
      }
      for (i = 0; i < w.shrooms.length; i++) { var m = w.shrooms[i], pl = 0.8 + 0.3 * Math.sin(t * 1.6 + i * 2); orect(f, m[0] - 2, FLOOR - 2 - m[1], 5, 1, FLORA, 0.9 * pl); orect(f, m[0] - 1, FLOOR - 3 - m[1], 3, 1, mix(FLORA, ICE, 0.6), 1.1 * pl); }
      for (i = 0; i < w.torches.length; i++) { var tc = w.torches[i], fh = 4 + ((t * 9 + i * 3) | 0) % 3; for (y = 0; y < fh; y++) { var fw = y < 2 ? 1 : 0; for (x = -fw; x <= fw; x++) oset(f, tc[0] + x + (y === fh - 1 ? Math.round(Math.sin(t * 13 + i)) : 0), tc[1] - 1 - y, y < 2 ? FLORA2 : FLORA, 1.8); } }
      for (i = 0; i < w.candles.length; i++) { var cd = w.candles[i]; oset(f, cd[0], FLOOR - 5 - cd[1], FLORA, 1.6); if (((t * 7 + i * 2) | 0) % 3) oset(f, cd[0], FLOOR - 6 - cd[1], FLORA2, 1.3); }
      for (i = 0; i < w.vines.length; i++) { var vn = w.vines[i], vy0 = w.ceilC(vn[0]); for (y = 0; y < vn[1]; y++) { var vx = vn[0] + Math.round(Math.sin(y * 0.3 + t * 0.9 + i) * (y / vn[1]) * 2.4); pset(f.col, vx, vy0 + y, D[1]); if (y === vn[1] - 1) { oset(f, vx, vy0 + y, FLORA2, 1.2); oset(f, vx, vy0 + y + 1, mix(FLORA2, ICE, 0.5), 1.2); } } }
      for (i = 0; i < w.spores.length; i++) { var s = w.spores[i], px = (s.x + t * 4 * s.s + Math.sin(t * 0.5 + s.p) * 9) % W, py = s.y - ((t * 3 * s.s) % 30) + Math.sin(t * 0.7 + s.p) * 5; if (Math.sin(t * 1.3 * s.s + s.p) > -0.2) padd(f.emit, px, py, s.c ? FLORA2 : FLORA, 0.55); }
    }
    var lights = [];
    if (!plain) { if (w.torches.length) lights.push({ x: w.torches[0][0], y: w.torches[0][1], r: 46 + Math.sin(t * 13) * 2, col: mul(FLORA, 0.7) }); else { lights.push({ x: 8, y: FLOOR - 8, r: 28, col: mul(FLORA, 0.5) }); lights.push({ x: W - 16, y: FLOOR - 6, r: 22, col: mul(FLORA, 0.4) }); } }
    for (i = 0; i < A2.length; i++) {
      var a = A2[i], T = sps[i].T, sp = sps[i].alts[a.frame | 0] || sps[i].alts[0], id = 20 + i, pal = sps[i].pal, C = sps[i].C;
      a._sp = sp; a._base = baseM(sp, a); if (a.dead) continue;
      var bl = ((t + i * 1.37) % (3.1 + (i % 3) * 0.6)) < 0.11;
      (function (a, pal, bl) {
        var shade = function (c) { if (a.flash) return ICE; if (bl && c === pal.e) return W_FILL; return c; };
        for (var k = 0; k < sp.order.length; k++) { var nm = sp.order[k], tr = a.p[nm]; if (tr && tr.hide) continue; blitPart(f, sp, nm, tr ? partM(sp, nm, a._base, tr.r || 0, tr.x || 0, tr.y || 0) : a._base, id, shade); }
      })(a, pal, bl);
      if (a.dither !== undefined && a.dither < 1) for (var n = 0; n < W * H; n++) if (f.aid[n] === id && bayer(n % W, (n / W) | 0) > a.dither) f.aid[n] = 0;
      if (T.lights) for (var li = 0; li < T.lights.length; li++) { var L0 = T.lights[li]; lights.push({ x: a.x + L0[0], y: a.y + L0[1], r: L0[2], col: mul(L0[4] === 'alt' ? C.alt : (T.alt && T.boss && li === 0 ? C.alt : C.pale), L0[3]) }); }
    }
    for (i = 0; i < w.lights.length; i++) { var l = w.lights[i]; u = 1 - l.age / l.life; lights.push({ x: l.x, y: l.y, r: l.r * (0.5 + 0.5 * u), col: l.col, k: u }); }
    // what is bright glows; every edge takes a faint rim of the thing's own light and of the lights near it
    for (y = 1; y < H - 1; y++) for (x = 1; x < W - 1; x++) {
      i = y * W + x; var me = f.aid[i]; if (!me) continue;
      var i3 = i * 3, mx = Math.max(f.acol[i3], f.acol[i3 + 1], f.acol[i3 + 2]);
      if (mx > 0.5) { padd(f.emit, x, y, [f.acol[i3], f.acol[i3 + 1], f.acol[i3 + 2]], mx > 0.95 && Math.min(f.acol[i3], f.acol[i3 + 1], f.acol[i3 + 2]) > 0.85 ? 0.5 : 1.0); continue; }
      if (mx > 0.2) continue;
      var rr = 0, rg = 0, rb = 0, cc = sps[me - 20].C.pale;
      if (f.aid[i - W] !== me || f.aid[i + W] !== me || f.aid[i - 1] !== me || f.aid[i + 1] !== me) { rr = cc[0] * 0.15; rg = cc[1] * 0.15; rb = cc[2] * 0.15; }
      if (f.aid[i - W] !== me && !plain) { rr = Math.max(rr, D[4][0] * 0.8); rg = Math.max(rg, D[4][1] * 0.8); rb = Math.max(rb, D[4][2] * 0.8); }
      for (var j = 0; j < lights.length; j++) {
        var L = lights[j], dx = L.x - x, dy = L.y - y, d = Math.sqrt(dx * dx + dy * dy), R = L.r * 1.5; if (d > R) continue;
        var ex = dx > 2 ? 1 : dx < -2 ? -1 : 0, ey = dy > 2 ? 1 : dy < -2 ? -1 : 0, k = Math.min(1, (1 - d / R) * 1.6) * (L.k === undefined ? 1 : L.k);
        if ((ex && f.aid[i + ex] !== me) || (ey && f.aid[i + ey * W] !== me)) { rr = Math.max(rr, L.col[0] * k); rg = Math.max(rg, L.col[1] * k); rb = Math.max(rb, L.col[2] * k); }
      }
      f.acol[i3] = Math.max(f.acol[i3], rr); f.acol[i3 + 1] = Math.max(f.acol[i3 + 1], rg); f.acol[i3 + 2] = Math.max(f.acol[i3 + 2], rb);
    }
    for (i = 0; i < A2.length; i++) if (sps[i].T.fx && !A2[i].dead) sps[i].T.fx(f, A2[i], t, sps[i].C, A2[i].u, w);
    for (i = 0; i < w.parts.length; i++) {
      p = w.parts[i]; u = p.age / p.life;
      if (p.kind === 'ray') { var l1 = p.len * (0.3 + easeOut(u)), l0 = p.len * easeOut(u) * 0.8; oline(f, Math.round(p.x + Math.cos(p.a) * l0), Math.round(p.y + Math.sin(p.a) * l0), Math.round(p.x + Math.cos(p.a) * l1), Math.round(p.y + Math.sin(p.a) * l1), u < 0.4 ? ICE : p.col, 1.5 * (1 - u)); }
      else if (p.kind === 'mote') { if (u > 0.7 && ((p.age * 20) | 0) % 2) continue; oset(f, p.x, p.y, u < 0.3 ? ICE : p.col, 1.4 * (1 - u * 0.5)); }
      else if (p.kind === 'spark') { if (u > 0.85 && ((p.age * 20) | 0) % 2) continue; oset(f, p.x, p.y, u < 0.25 ? p.hot : u < 0.7 ? p.col : mul(p.col, 0.5), 1.5 * (1 - u * 0.7)); }
      else if (p.kind === 'line') { oline(f, Math.round(p.x), Math.round(p.y), Math.round(p.x2), Math.round(p.y2), u < 0.4 ? ICE : p.col, 2.2 * (1 - u)); if (p.wide && u < 0.55) { oline(f, Math.round(p.x), Math.round(p.y) + 1, Math.round(p.x2), Math.round(p.y2) + 1, p.col, 1.2 * (1 - u)); } }
      else if (p.kind === 'arc') { var ar = 3 + p.age * 22; arcPoints(Math.round(p.x), Math.round(p.y), ar - 1, ar, 135, 225, function (X, Y) { oset(f, X, Y, p.col, 1.3 * (1 - u)); }); }
      else if (p.kind === 'goo') { if (u > 0.9 && ((p.age * 14) | 0) % 2) continue; var cool = clamp((u - 0.25) / 0.5, 0, 1); oset(f, p.x, p.y, mix(p.col, D[1], cool), 1.1 * (1 - cool)); }
      else if (p.kind === 'wisp') { var wx = p.x, wy = p.y + Math.sin(t * 9 + p.p) * 1.5; oset(f, wx, wy, ICE, 1.6 * (1 - u)); oset(f, wx + 1, wy, p.col, 1.2 * (1 - u)); oset(f, wx + 2, wy, p.col, 0.8 * (1 - u)); oset(f, wx + 4, wy, mul(p.col, 0.6), 0.4 * (1 - u)); }
      else if (p.kind === 'fire') { odisc(f, p.x, p.y, 2.2, p.hot, 2); for (var fi = 1; fi < 6; fi++) if ((fi + ((t * 30) | 0)) % 2) oset(f, p.x + fi * 2, p.y - fi * 0.5 + Math.sin(t * 20 + fi) * 1.2, p.col, 1.2 - fi * 0.15); }
      else if (p.kind === 'gold') { x = Math.round(p.x); y = Math.round(p.y) - 1; oset(f, x, y - 1, W_GOLD, 1.2); oset(f, x - 1, y, W_GOLD, 1.2); oset(f, x + 1, y, W_GOLD, 1.2); oset(f, x, y + 1, W_GOLD, 1.2); oset(f, x, y, HOT, 1.4); }
      else if (p.kind === 'cap') { x = Math.round(p.x); y = Math.round(p.y) - 2; orect(f, x - 2, y, 5, 1, p.col, 1.2); orect(f, x - 1, y - 1, 3, 1, mix(p.col, [1, 1, 1], 0.6), 1.4); oset(f, x, y + 1, mul(p.col, 0.5), 0.3); oset(f, x, y + 2, mul(p.col, 0.5), 0.3); }
      else if (p.kind === 'shard') { if (u > 0.75 && ((p.age * 20) | 0) % 2) continue; orect(f, p.x, p.y, u < 0.5 ? 2 : 1, u < 0.5 ? 2 : 1, D[0], 0); }
      else if (p.kind === 'wave') { var wl = (p.small ? 20 : 40) * easeOut(u); for (x = -wl; x <= wl; x++) if (Math.abs(x) > wl - 12 * (1 - u) - 2) { oset(f, p.x + x, FLOOR - 1, ICE, 1.6 * (1 - u)); if (Math.abs(x) > wl - 4) oset(f, p.x + x, FLOOR - 2, p.col, 1.2 * (1 - u)); } }
      else if (p.kind === 'halo') { var hr = p.big ? 8 + 30 * easeOut(u) : 5 + 11 * easeOut(u); arcPoints(Math.round(p.x), Math.round(p.y), hr - 1, hr, -180, 180, function (X, Y, a2) { if (((a2 * 24) | 0) % 2 || u < 0.6) oset(f, X, Y, p.col, 1.3 * (1 - u)); }); }
      else if (p.kind === 'smoke') { var sk = 1 - u; oset(f, Math.round(p.x + Math.sin(p.age * 3 + p.p) * (1 + p.age * 2)), p.y, mul(p.col, 0.3 + 0.5 * sk), 0.4 * sk); }
      else if (p.kind === 'glint') { var gs = Math.sin(u * Math.PI); oset(f, p.x, p.y, [1, 1, 1], 1.6 * gs); if (gs > 0.45) { oset(f, p.x - 1, p.y, p.col, 0.8 * gs); oset(f, p.x + 1, p.y, p.col, 0.8 * gs); oset(f, p.x, p.y - 1, p.col, 0.8 * gs); oset(f, p.x, p.y + 1, p.col, 0.8 * gs); } }
    }
    for (i = 0; i < w.pops.length; i++) { p = w.pops[i]; u = p.age / p.life; if (u > 0.85 && ((p.age * 20) | 0) % 2) continue; drawText(f, p.text, p.x + 1, p.y - 12 * easeOut(u) + 1, p.scale, D[0]); drawText(f, p.text, p.x, p.y - 12 * easeOut(u), p.scale, u < 0.12 ? ICE : p.col, null, 0.3); }
    if (opt.loot) { x = W - 12; y = 3; orect(f, x, y + 1, 7, 5, W_GOLD, 0.5); orect(f, x + 1, y, 5, 7, W_GOLD, 0.5); orect(f, x + 2, y + 2, 3, 3, mul(W_GOLD, 0.55), 0); }
    if (!plain) for (x = 0; x < W; x++) {
      var top = Math.round(0.45 * (7 * Math.pow(Math.abs(Math.sin(x * 0.09 + 0.4)), 5) + 5 * Math.pow(Math.abs(Math.sin(x * 0.031)), 2))) + (x < 7 ? Math.round((7 - x) * 0.9) : 0) + (x > W - 7 ? Math.round((x - W + 7) * 0.9) : 0);
      if (!opt.loot || x < W - 20) for (y = 0; y < top; y++) oset(f, x, y, D[0], 0);
      var bot = Math.round(0.6 * (4 + 3 * Math.sin(x * 0.05) + 5 * Math.pow(Math.abs(Math.sin(x * 0.61 + Math.sin(t * 0.8 + x * 0.05) * 0.25)), 9)));
      for (y = H - bot; y < H; y++) oset(f, x, y, D[0], 0);
    }
    return composite(w, lights, { ambient: [S.dark, S.dark, S.dark * 1.08], earth: 0.5, heroFloor: 1, bloom: plain ? 0.7 : 0.9, bloomR: 2, bloomWide: plain ? 0.5 : 1.0, haze: [0.05, 0.05, 0.05], post: plain ? null : function (out) {
      for (var yy = 0; yy < H; yy++) for (var xx = 0; xx < W; xx++) { var dx = (xx - W / 2) / (W / 2), dy = (yy - H / 2) / (H / 2), v = 1 - 0.38 * Math.pow(dx * dx * 0.7 + dy * dy * 0.5, 1.2), q = (yy * W + xx) * 3; out[q] *= v; out[q + 1] *= v; out[q + 2] *= v; }
    } });
  };
  return S;
}
var WORLD_AREAS = [['moss', ['slime', 'cave_bat', 'spider', 'goblin', 'slime_king']], ['clay', ['mud_golem', 'clay_hound', 'ogre', 'clay_colossus']], ['crypt', ['skeleton', 'ghoul', 'wraith', 'bone_lord']], ['deep', ['fire_imp', 'crystal_beetle', 'deep_horror', 'deep_maw']]];
WORLD_AREAS.forEach(function (ar, ai) { ar[1].forEach(function (id, i) { STYLES['m_' + id] = makeScene(ar[0], { things: [{ id: id, x: THINGS[id].boss ? 66 : 64, off: 0 }], phase: ai * 1.9 + i * 0.8 }); }); });
[['chest', 'moss', 60], ['locked_gate', 'clay', 60], ['rune_seal', 'crypt', 60], ['rubble', 'clay', 60], ['wanderer', 'moss', 62], ['campfire', 'moss', 58]].forEach(function (p, i) { STYLES['p_' + p[0]] = makeScene(p[1], { things: [{ id: p[0], x: p[2] }], phase: 3.3 + i * 1.1 }); });
['i_gold', 'i_glowcap', 'i_clay', 'i_bone', 'i_ember'].forEach(function (id) { STYLES[id] = makeScene('moss', { plain: true, things: [{ id: id, x: 14 }] }); });
STYLES.loot = makeScene('moss', { loot: true, things: [{ id: 'slime', x: 62 }], phase: 2.2, glowX: 0.5 });

// ---- monsters, second pass ---------------------------------------------------------------------------
// Each monster gets: one silhouette you can name from its shadow, one light that is its own, a part that
// moves while it waits, and an attack that winds up before it lands. Loaded after world.js; replaces entries.
function G(w, h) {
  var g = [], o; for (var y = 0; y < h; y++) { g.push([]); for (var x = 0; x < w; x++) g[y].push('.'); }
  o = {
    set: function (x, y, c) { x = Math.round(x); y = Math.round(y); if (x >= 0 && y >= 0 && x < w && y < h) g[y][x] = c || '#'; return o; },
    line: function (x0, y0, x1, y1, c) { var n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1; for (var i = 0; i <= n; i++) o.set(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n, c); return o; },
    poly: function (pts, c) { for (var i = 0; i < pts.length - 1; i++) o.line(pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], c); return o; },
    thick: function (pts, c) { o.poly(pts, c); return o.poly(pts.map(function (p) { return [p[0] + 1, p[1]]; }), c); },
    oval: function (cx, cy, rx, ry, c) { for (var y = 0; y < h; y++) for (var x = 0; x < w; x++) { var dx = (x - cx) / rx, dy = (y - cy) / ry; if (dx * dx + dy * dy <= 1) g[y][x] = c || '#'; } return o; },
    rect: function (x, y, ww, hh, c) { for (var j = 0; j < hh; j++) for (var i = 0; i < ww; i++) o.set(x + i, y + j, c); return o; },
    mirror: function () { for (var y = 0; y < h; y++) for (var x = 0; x < w / 2; x++) { var a = g[y][x], b = g[y][w - 1 - x]; if (a === '.') g[y][x] = b; else if (b === '.') g[y][w - 1 - x] = a; } return o; },
    rows: function () { return g.map(function (r) { return r.join(''); }); }
  };
  return o;
}
function flipRows(rows) { return rows.map(function (r) { return r.split('').reverse().join(''); }); }
function setCh(rows, x, y, ch) { rows[y] = rows[y].slice(0, x) + ch + rows[y].slice(x + ch.length); }
function swipe(f, cx, cy, r0, r1, a0, a1, s, C, k) {  // a blade's trail from angle a0 to a1 (degrees, negative = up-left)
  if (s < 0) return; var e = lerp(a0, a1, clamp(s * 2, 0, 1)), s0 = lerp(a0, a1, clamp(s * 1.3 - 0.3, 0, 1)); cx = Math.round(cx); cy = Math.round(cy);
  arcPoints(cx, cy, r0, r1, -179.9, 180, function (X, Y, uu, v) { var ang = Math.atan2(Y - cy, X - cx) * 180 / Math.PI; if (ang > 0) ang -= 360; if (ang < e || ang > s0) return; oset(f, X, Y, v > 0.5 ? C.hot : C.pale, (k || 1.4) * (1 - s)); });
}

// ---- Mossy Hollow ------------------------------------------------------------------------------------
THINGS.slime = { name: 'Slime', size: [24, 24], lights: [[3, -5, 22, 0.45]], parts: {
  body: { at: [3, 10], rows: ['.......####.......', '.....########.....', '....##########....', '...#m##########...', '..#m############..', '..###############.', '.##e####e########.', '.##e####e####++##.', '###########+oo+###', '##########+oOOo+##', '###########+oo+###', '##################', '##################', '.################.'] } },
  pose: function (a, u, t) { var q = Math.sin(t * 5), h = bump(u, 1.75, 2.0, 2.3), cr = bump(u, 1.35, 1.75, 1.85); a.sx = 1 - 0.07 * q + 0.22 * cr - 0.12 * h; a.sy = 1 + 0.08 * q - 0.28 * cr + 0.2 * h; a.y -= 11 * Math.sin(Math.PI * seg(1.75, 2.1, u)); a.x -= 8 * bump(u, 1.75, 2.1, 2.8); a.land = bump(u, 2.1, 2.16, 2.5); a.sx += 0.2 * a.land; a.sy -= 0.22 * a.land; },
  fx: function (f, a, t, C) { for (var i = 0; i < 3; i++) { var k = (t * 0.5 + i * 0.37) % 1, p = wAt(a, 4 + i * 3 + (i === 2 ? 5 : 0), 12 - k * 7); if (k < 0.85) oset(f, p[0], p[1], C.dim, 0.25 + 0.2 * k); } },
  tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 2.1 && u >= 2.1) { wWave(w, a.x, C.pale, true); for (var i = 0; i < 7; i++) spawn(w, { kind: 'goo', x: a.x + (r() - 0.5) * 16, y: a.y - 3, vx: (r() - 0.5) * 90, vy: -50 - r() * 50, g: 300, floor: 'stick', life: 1.2, col: C.pale }); } if (r() < dt * 0.8) spawn(w, { kind: 'goo', x: a.x + (r() < 0.5 ? -8 : 8), y: a.y - 4, vx: 0, vy: 0, g: 200, floor: 'stick', life: 1.4, col: C.pale }); } };

(function () {
  var WUP = ['.........#...', '.......###...', '.....#####..#', '...########.#', '..###########', '.############', '#########.###', '######..#..##', '###.........#', '#............', '.............'];
  var WMID = ['.............', '.............', '.............', '....###..##..', '..###########', '#############', '############.', '###.###.####.', '#....#...##..', '.............', '.............'];
  var WDN = ['.............', '.............', '.............', '.............', '####.........', '########.....', '###########..', '.###########.', '..##.####.###', '..#...##...##', '.......#....#'];
  var BODY = ['#......#', '##....##', '###..###', '########', '#e####e#', '########', '.######.', '.#O##O#.', '..####..', '...##...'];
  THINGS.cave_bat = { name: 'Cave bat', size: [36, 22], up: 22, lights: [[0, -10, 18, 0.3]],
    frames: [WUP, WMID, WDN].map(function (wg) { return function () { return { wing_back: { at: [1, 3], rows: flipRows(wg) }, wing: { at: [22, 3], rows: wg }, body: { at: [14, 4], rows: BODY } }; }; }),
    pose: function (a, u, t) { var sw = bump(u, 1.55, 2.0, 2.7), wd = bump(u, 1.2, 1.55, 1.7), fl = Math.sin(t * (13 + 8 * sw)); a.frame = sw > 0.75 ? 0 : fl > 0.35 ? 0 : fl < -0.35 ? 2 : 1; a.y += Math.sin(t * 3.1) * 3 - 5 * wd + 15 * sw - (a.frame === 2 ? 1 : 0); a.x += Math.sin(t * 1.3) * 4 + 5 * wd - 16 * sw; a.lean = 8 * wd - 22 * sw; },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { for (var i = 0; i < 3; i++) spawn(w, { kind: 'arc', x: a.x - 8, y: a.y - 8, vx: -70 - i * 14, vy: 0, life: 0.3 + i * 0.07, col: C.pale }); wLine(w, a.x + 10, a.y - 22, a.x - 6, a.y - 8, C.dim, 0.18); } } };
})();

(function () {
  function sp(tuck) {
    var g = G(15, 17).oval(15, 5, 5.5, 5).oval(15, 11.5, 3.4, 2.8);
    var L = tuck ? [[[12, 10], [8, 7], [7, 11]], [[12, 11], [7, 10], [6, 14]], [[12, 12], [9, 13], [8, 16]], [[13, 13], [11, 15], [11, 16]]]
                 : [[[12, 10], [6, 4], [2, 8]], [[12, 11], [4, 8], [0, 13]], [[12, 12], [5, 12], [2, 16]], [[13, 13], [9, 15], [8, 16]]];
    L.forEach(function (l) { g.poly(l, 'm'); });
    g.set(13, 11, 'e').set(12, 12, 'm').set(14, 14, 'O').set(14, 3, 'o').set(14, 4, 'O').set(14, 5, 'O').set(14, 6, 'o').set(13, 5, 'm');
    var rows = g.rows(); return rows.map(function (r) { return r + r.split('').reverse().join(''); });
  }
  THINGS.spider = { name: 'Spider', size: [30, 18], up: 16, lights: [[0, -8, 16, 0.35]],
    frames: [function () { return { body: { at: [0, 0], rows: sp(false) } }; }, function () { return { body: { at: [0, 0], rows: sp(true) } }; }],
    pose: function (a, u, t) { var d = bump(u, 1.55, 2.0, 2.9), wd = bump(u, 1.2, 1.55, 1.65); a.y += Math.sin(t * 2.2) * 2 - 4 * wd + 16 * d; a.frame = (wd > 0.4 || (u > 2.25 && u < 2.9) || Math.sin(t * 2.2 + 1) > 0.93) ? 1 : 0; a.lean = Math.sin(t * 1.7) * 6 * (1 - d); a.bite = u >= 2.0 && u < 2.25; },
    fx: function (f, a, t, C, u, w) { var x = Math.round(a.x), y0 = w.ceilC ? w.ceilC(x) : 0, y1 = Math.round(a.y) - 16; for (var y = y0; y < y1; y++) { var hit = !((y + ((t * 20) | 0)) % 7); oset(f, x, y, hit ? C.pale : C.dim, hit ? 0.7 : 0.15); } if (a.bite) { var p = wAt(a, 14, 15); oset(f, p[0], p[1] + 1, C.hot, 1.6); oset(f, p[0] + 2, p[1] + 1, C.hot, 1.6); } },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wLine(w, a.x - 3, a.y - 1, a.x - 26, a.y + 3, C.pale, 0.3); wLine(w, a.x - 3, a.y - 1, a.x - 26, a.y - 8, C.pale, 0.24); wLine(w, a.x - 24, a.y - 9, a.x - 25, a.y + 4, C.dim, 0.3); wMotes(w, a.x - 25, a.y - 2, 5, C.pale, 6, 16); } } };
})();

THINGS.goblin = { name: 'Goblin', size: [30, 26], lights: [[-9, -10, 18, 0.45]], parts: {
  body: { at: [12, 16], rows: ['..#####..', '.#######.', '.#######.', '#########', '##mmmmm##', '.#######.', '.###.###.', '.##...##.', '.##...##.', '###..###.'] },
  head: { at: [9, 8], pivot: [15, 15], rows: ['#..........#', '##..####..##', '.##########.', '..########..', '..#e##e###..', '..########..', '...#OmO###..', '....####....'] },
  arm: { at: [3, 14], pivot: [12, 19], rows: ['O.........', 'oO........', '.oO.......', '..oo##....', '....####..', '......####'] } },
  pose: function (a, u, t) { var wd = bump(u, 1.45, 1.9, 2.0), st = bump(u, 1.95, 2.04, 2.5), hop = Math.abs(Math.sin(t * 5)); a.p.arm = { r: Math.sin(t * 3) * 6 + 26 * wd - 14 * st, x: 3 * wd - 7 * st }; a.p.head = { r: Math.sin(t * 2.5) * 5 + 8 * wd - 10 * st, y: hop > 0.6 ? -1 : 0 }; a.x += 4 * wd - 10 * st; a.lean = 7 * wd - 12 * st; a.y -= hop * 1.5 * (1 - st); a.sy = 1 - 0.08 * wd; },
  tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { wLine(w, a.x - 12, a.y - 10, a.x - 32, a.y - 9, C.pale, 0.2, true); wMotes(w, a.x - 30, a.y - 9, 6, C.pale, 6, 20); spawn(w, { kind: 'arc', x: a.x - 24, y: a.y - 9, vx: -40, vy: 0, life: 0.25, col: C.pale }); } } };

(function () {
  var K = THINGS.slime_king, old = K.parts;
  K.parts = function () {
    var p = old(), out = { body: p.body };
    out.skirt = { at: [1, 43], rows: ['.####..########################..#####..', '##..###...##....####...##...####.....###'] };
    out.eaten = { at: [30, 28], rows: ['.mmm.....', 'mmmmm....', 'm#m#m..m.', 'mmmmm.mmm', '.m.m...m.', '.......m.', '.......m.'] };
    out.core = p.core; out.eyes = p.eyes; out.crown = p.crown; return out;
  };
  K.fx = function (f, a, t, C) { for (var i = 0; i < 5; i++) { var k = (t * 0.35 + i * 0.23) % 1, p = wAt(a, 9 + i * 7, 42 - k * (14 + (i % 3) * 4)); if (k < 0.9) oset(f, p[0], p[1], C.dim, 0.2 + 0.25 * k); } };
})();

// ---- The Claypits ------------------------------------------------------------------------------------
THINGS.mud_golem = { name: 'Mud golem', size: [36, 32], lights: [[-3, -18, 24, 0.45]], parts: function () { return {
  body: { at: [0, 0], rows: G(36, 32).oval(18, 10.5, 11, 4.5).rect(11, 10, 14, 10).rect(12, 20, 12, 3).rect(11, 23, 6, 7).rect(19, 23, 6, 7).rect(9, 30, 9, 2).rect(18, 30, 9, 2).rect(27, 10, 5, 13).oval(29.5, 24, 3.5, 3.5).rect(21, 5, 3, 2).set(25, 6).set(13, 6)
    .poly([[15, 12], [18, 15], [16, 18], [19, 21]], 'o').set(18, 15, 'O').set(17, 14, 'O').poly([[19, 15], [22, 14]], 'm').poly([[15, 18], [13, 19]], 'm').set(22, 13, 'm').rows() },
  head: { at: [10, 2], pivot: [14, 8], rows: ['..#####..', '.#######.', '#########', '#ee#ee###', '#########', '#########', '.#######.'] },
  arm: { at: [1, 8], pivot: [7, 10], rows: G(11, 22).rect(3, 0, 6, 12).oval(5, 16.5, 5.2, 5).set(2, 15, 'm').set(3, 17, 'm').set(5, 15, 'm').rows() } }; },
  pose: function (a, u, t) { var up = bump(u, 1.2, 1.85, 2.0), dn = bump(u, 1.95, 2.05, 2.8), br = Math.sin(t * 1.6); a.p.arm = { r: br * 3 + 125 * up - 22 * dn }; a.p.head = { y: br > 0.5 ? 1 : 0, r: 6 * up - 10 * dn }; a.lean = 6 * up - 11 * dn; a.sy = 1 + br * 0.02 - 0.06 * dn; a.x += 2 * up - 4 * dn; a.glow = up + dn; },
  fx: function (f, a, t, C) { var p = wAt(a, 17, 15), g = 0.5 + 0.5 * Math.sin(t * 2.2) + (a.glow || 0); odisc(f, p[0], p[1], 0.8 + 0.7 * Math.min(1.5, g), C.hot, 0.5 + 0.6 * g); },
  tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (struck(u, pu)) { wWave(w, a.x - 14, C.pale, true); wBits(w, a.x - 14, a.y - 2, 11, 100); w.shake = 3; flashLight(w, a.x - 14, a.y - 4, 34, C.pale, 0.25); } if (r() < dt * 1.6) spawn(w, { kind: 'shard', x: a.x + (r() - 0.5) * 18, y: a.y - 10 - r() * 10, vx: 0, vy: 0, g: 180, floor: 0.01, life: 0.7 }); } };

THINGS.clay_hound = { name: 'Clay hound', size: [36, 22], lights: [[-12, -9, 18, 0.45]], parts: {
  tail: { at: [29, 3], pivot: [29, 9], rows: ['....##', '...##.', '..##..', '.##...', '##....', '##....', '#.....'] },
  body: { at: [9, 8], rows: ['....################....', '..####################..', '.#####################..', '.####m##########m#####..', '.#####m########m######..', '.####m#########m######..', '..####################..', '..#####.########.#####..', '..####...######...####..', '..####....####....####..', '..###..............###..', '..###..............###..', '..###..............###..', '.####.............####..'] },
  jaw: { at: [1, 12], pivot: [10, 12], rows: ['#O#O#O####', '##########', '.########.'] },
  head: { at: [1, 3], pivot: [11, 9], rows: ['...#.....#..', '...##...##..', '..#########.', '.###########', '#ee#########', '############', '############', '#o#o#o####..', '............'] } },
  pose: function (a, u, t) { var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.1, 2.7), pant = Math.sin(t * 7) > 0 ? 1 : 0, sn = bump(u, 2.02, 2.1, 2.2); a.x += 5 * cr - 14 * lg; a.sy = 1 - 0.12 * cr + 0.04 * lg; a.sx = 1 + 0.1 * lg; a.lean = 6 * cr - 8 * lg; a.y -= 4 * Math.sin(Math.PI * seg(1.95, 2.3, u)); a.p.jaw = { r: -(4 * pant + 10 * cr + 26 * lg) * (1 - sn), y: pant }; a.p.head = { r: 4 * cr + 8 * lg - 8 * sn }; a.p.tail = { r: Math.sin(t * 9) * 14 * (1 - cr) - 20 * cr }; a.open = lg * (1 - sn) + 0.3 * cr; },
  fx: function (f, a, t, C) { if (a.open > 0.25) { var p = wAt(a, 4, 12); orect(f, p[0], p[1], 4, 1, C.pale, 0.6 * a.open); } },
  tick: function (w, a, dt, u, pu, C) { if (pu < 2.08 && u >= 2.08) { for (var j = 0; j < 3; j++) { wLine(w, a.x - 15 - j * 3, a.y - 15, a.x - 19 - j * 3, a.y - 9, C.pale, 0.22 + j * 0.04); wLine(w, a.x - 15 - j * 3, a.y - 2, a.x - 19 - j * 3, a.y - 8, C.pale, 0.22 + j * 0.04); } wMotes(w, a.x - 20, a.y - 8, 5, C.pale, 6, 20); flashLight(w, a.x - 18, a.y - 8, 26, C.pale, 0.2); } if (pu < 1.95 && u >= 1.95) wBits(w, a.x + 10, a.y - 1, 4, 50); } };

(function () {
  var K = THINGS.ogre, pose0 = K.pose, tick0 = K.tick, rows = K.parts.arm.rows = ['..o###........', '.#######......', 'o###o###......', '########......', '.###o##o......', '.######.......', '..#####.......', '...####.......', '....####......', '.....####.....', '......#####...', '.......######.', '........######', '.........#####'];
  K.parts.body.rows[1] = '....##########......'; K.parts.body.rows[2] = '....##e###e###......'; K.parts.body.rows[3] = '....##########......'; K.parts.body.rows[4] = '.....O######O.......';
  K.lights = [[-10, -22, 22, 0.45]];
  K.pose = function (a, u, t) { pose0(a, u, t); var up = bump(u, 1.2, 1.85, 2.0), dn = bump(u, 1.95, 2.08, 2.8); a.sy += 0.04 * up - 0.07 * dn; a.x += 3 * up - 6 * dn; };
})();

(function () {
  var K = THINGS.clay_colossus, R = K.parts.body.rows.slice(), armL = [], armR = [], y;
  setCh(R, 0, 9, '########..######++++######..########');
  for (y = 9; y <= 26; y++) { armL.push(R[y].slice(0, 8)); armR.push(R[y].slice(28)); R[y] = '..........' + R[y].slice(10, 26) + '..........'; }
  setCh(R, 12, 17, 'm'); setCh(R, 13, 18, 'mm'); setCh(R, 22, 21, 'm'); setCh(R, 21, 22, 'm'); setCh(R, 12, 30, 'm'); setCh(R, 13, 31, 'm'); setCh(R, 23, 36, 'm');
  K.parts = { arm_r: { at: [38, 12], pivot: [42, 12], rows: armR }, body: { at: [10, 3], rows: R }, lid: { at: [24, 0], rows: ['...##...', '.######.', '########'] }, arm_l: { at: [10, 12], pivot: [14, 12], rows: armL } };
  var fx0 = K.fx, tick0 = K.tick;
  K.pose = function (a, u, t) { var up = bump(u, 1.0, 1.8, 1.95), dn = bump(u, 1.92, 2.05, 2.9), br = Math.sin(t * 1.2); a.y -= 3 * up; a.sy = 1 - 0.05 * dn + br * 0.008; a.flare = up + dn; a.p.arm_l = { r: br * 2 + 150 * up - 14 * dn }; a.p.arm_r = { r: -br * 2 - 150 * up + 14 * dn }; a.p.lid = { y: Math.round(-2 * up + (dn > 0.5 ? 1 : 0)) }; };
  K.fx = function (f, a, t, C) { fx0(f, a, t, C); var g = a.flare || 0; if (g > 0.3) { var p = wAt(a, 28, 2); for (var i = 0; i < 4; i++) oset(f, p[0] - 3 + i * 2, p[1] - ((t * 14 + i * 3) | 0) % 4, C.alt, 0.9 * g); } };
})();

// ---- Old Crypt ---------------------------------------------------------------------------------------
THINGS.skeleton = { name: 'Skeleton', size: [28, 28], lights: [[-8, -16, 18, 0.4]], parts: {
  body: { at: [10, 9], rows: ['....##....', '.########.', '#.mmmmmm.#', '#..####..#', '#.mmmmmm.#', '#..####..#', '..mmmmmm.#', '....##...#', '...####...', '..######..', '..##..##..', '..##..##..', '..#....#..', '..##..##..', '..##..##..', '..#....#..', '..#....#..', '.###..###.', '.###..###.'] },
  jaw: { at: [12, 8], rows: ['#m#m#m', '.####.'] },
  head: { at: [11, 1], pivot: [15, 8], rows: ['.######.', '########', '########', '#ee##ee#', '#ee##ee#', '###..###', '.######.'] },
  arm: { at: [0, 3], pivot: [11, 11], rows: ['O...........', 'oO..........', '.oo.........', '..oo........', '...oo.......', '....oo......', '.....oo.#...', '......o#....', '.......##...', '........##..', '.........##.', '..........##'] } },
  pose: function (a, u, t) { var up = bump(u, 1.4, 1.85, 2.0), dn = bump(u, 1.95, 2.06, 2.6), rat = Math.sin(t * 2.4), chat = (u > 0.5 && u < 1.2) || up > 0.3 ? ((t * 12) | 0) % 2 : 0; a.p.arm = { r: rat * 5 + 60 * up - 64 * dn }; a.p.head = { r: rat * 4 + 6 * up - 9 * dn, y: -chat }; a.p.jaw = { y: dn > 0.4 ? 1 : 0 }; a.x += 3 * up - 8 * dn; a.lean = 5 * up - 10 * dn + rat * 1.5; a.smear = u >= 1.95 && u < 2.22 ? seg(1.95, 2.22, u) : -1; },
  fx: function (f, a, t, C) { swipe(f, a.x - 2, a.y - 16, 13, 16, -110, -215, a.smear, C); },
  tick: function (w, a, dt, u, pu, C) { if (pu < 2.06 && u >= 2.06) { wMotes(w, a.x - 16, a.y - 10, 6, C.pale, 6, 20); wBits(w, a.x, a.y - 12, 2, 40); } } };

(function () {
  var K = THINGS.ghoul, pose0 = K.pose; K.lights = [[-9, -12, 18, 0.5]];
  K.parts.claw = { at: [0, 10], pivot: [9, 12], rows: ['O....###..', '.o.####...', 'O.###.....', '.o##......', 'O.#.......'] };
  K.pose = function (a, u, t) { pose0(a, u, t); var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.06, 2.6); a.p.claw = { r: Math.sin(t * 2) * 6 + 55 * cr - 50 * lg, x: -3 * lg }; a.smear = u >= 1.95 && u < 2.2 ? seg(1.95, 2.2, u) : -1; };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 6, a.y - 9, 10, 12, -120, -200, a.smear, C, 1.1); swipe(f, a.x - 6, a.y - 9, 13, 14, -125, -195, a.smear, C, 0.8); };
})();

(function () {
  var K = THINGS.wraith, R = K.parts.body.rows; R[4] = '..#+e++e++#..'; R[5] = '..#++e+e++#..'.replace(/e/g, '+'); R.push('....#........');
  var fx0 = K.fx; K.fx = function (f, a, t, C) { fx0(f, a, t, C); var g = a.glow || 0; if (g > 0.4) { var p = wAt(a, 12, 6), p2 = wAt(a, 15, 6); oset(f, p[0], p[1], C.hot, 1.4 * g); oset(f, p2[0], p2[1], C.hot, 1.4 * g); } };
})();

// ---- Ember Deep --------------------------------------------------------------------------------------
THINGS.fire_imp = { name: 'Fire imp', alt: W_EMBER, size: [30, 24], up: 14, lights: [[12, -12, 20, 0.5]], parts: function () { return {
  wing: { at: [16, 4], pivot: [17, 11], rows: ['...#....#..', '..##...##..', '.###..###.#', '###########', '###########', '.####.####.', '..##...##..', '..#....#...'] },
  body: { at: [0, 0], rows: G(30, 24).oval(13, 14.5, 4.6, 5.2).set(12, 15, 'd').set(13, 16, 'd').set(14, 15, 'd').set(13, 14, 'r').poly([[11, 19], [10, 22]]).poly([[15, 19], [16, 22]]).set(9, 22).set(17, 22).poly([[16, 17], [21, 19], [24, 16], [25, 11]]).poly([[17, 18], [21, 20], [25, 16]]).poly([[10, 13], [6, 15]]).poly([[10, 14], [7, 16]]).rows() },
  head: { at: [5, 1], pivot: [11, 10], rows: ['#..........#', '##........##', '.##......##.', '..########..', '.##########.', '############', '#ee######ee#', '############', '.##m#m#m###.', '..########..'] } }; },
  pose: function (a, u, t) { var wd = bump(u, 1.35, 1.9, 2.0), sp = bump(u, 1.95, 2.05, 2.5); a.p.wing = { r: Math.sin(t * 17) * 24 }; a.p.head = { r: Math.sin(t * 2.3) * 5 + 14 * wd - 16 * sp, x: -2 * sp }; a.y += Math.sin(t * 3.4) * 3 - 3 * wd; a.x += Math.sin(t * 1.9) * 3 + 5 * wd - 6 * sp; a.lean = 8 * wd - 12 * sp; a.puff = wd; },
  fx: function (f, a, t, C) { var p = wAt(a, 25, 10); wFlame(f, p[0], p[1], 5, t, C.alt, C.altHot, 1); var hm = partM(a._sp, 'head', a._base, a.p.head.r, a.p.head.x || 0, 0), q = mApply(hm, 11.5, 3.5); if (a.puff > 0.2) { q = mApply(hm, 4.5, 9.5); odisc(f, Math.floor(q[0]) - 1, Math.floor(q[1]), a.puff * 2.4, C.altHot, 1.5); } },
  tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (struck(u, pu)) { spawn(w, { kind: 'fire', x: a.x - 12, y: a.y - 13, vx: -95, vy: 24, life: 0.55, col: C.alt, hot: C.altHot }); flashLight(w, a.x - 12, a.y - 13, 40, C.alt, 0.3); } if (r() < dt * 6) spawn(w, { kind: 'spark', x: a.x + 10, y: a.y - 14, vx: (r() - 0.5) * 10, vy: -10 - r() * 16, g: -20, life: 0.5, col: C.alt, hot: C.altHot }); } };

(function () {
  var SP = [[11, 7, -2], [18, 13, 1], [25, 9, 3], [30, 4, 2]];  // crystal: x, height, lean
  function top(x) { return Math.round(20 - 8 * Math.sqrt(Math.max(0, 1 - Math.pow((x - 20) / 14, 2)))) + 1; }
  THINGS.crystal_beetle = { name: 'Crystal beetle', size: [38, 26], lights: [[3, -16, 24, 0.55]], parts: function () {
    var g = G(38, 26).oval(20, 20, 14, 8).rect(0, 22, 38, 4, '.').oval(5, 18.5, 3.6, 3).poly([[2, 17], [0, 14], [1, 12]]).poly([[3, 17], [1, 14]]);
    g.poly([[11, 21], [8, 23], [8, 25]]).poly([[18, 21], [17, 23], [16, 25]]).poly([[27, 21], [29, 23], [30, 25]]).set(7, 25).set(15, 25).set(31, 25);
    g.set(4, 18, 'e').poly([[9, 19], [14, 17], [22, 16], [30, 18]], 'm');
    SP.forEach(function (s) { for (var j = 0; j < s[1]; j++) { var k = j / s[1], hw = Math.round((1 - k) * 2.3), x = s[0] + Math.round(s[2] * k), y = top(s[0]) - j; for (var i = -hw; i <= hw; i++) g.set(x + i, y, i < 0 ? 'm' : i === 0 && hw ? 'o' : 'O'); } });
    return { body: { at: [0, 0], rows: g.rows() } }; },
    pose: function (a, u, t) { var cr = bump(u, 1.3, 1.9, 2.0), lg = bump(u, 1.95, 2.1, 2.7); a.x += 3 * cr - 9 * lg + (Math.sin(t * 6) > 0 ? 0.5 : 0); a.sy = 1 - 0.1 * cr + 0.05 * lg; a.lean = 5 * cr - 6 * lg; a.flare = cr + lg; a.y -= Math.abs(Math.sin(t * 6)) * 0.8; },
    fx: function (f, a, t, C) { for (var i = 0; i < SP.length; i++) { var s = SP[i], q = ((t * 0.7 + i * 0.37) % 1.4) / 0.3, on = a.flare > 0.5; if (q < 1 || on) { var p = wAt(a, s[0] + Math.round(s[2]), top(s[0]) - s[1]), k = on ? 1 : Math.sin(q * Math.PI); oset(f, p[0], p[1], [1, 1, 1], 2.2 * k); } } },
    tick: function (w, a, dt, u, pu, C) { if (struck(u, pu)) { for (var i = 0; i < 5; i++) spawn(w, { kind: 'ray', x: a.x - 8 + i * 4, y: a.y - 16, a: -Math.PI * (0.64 + i * 0.06), len: 13, vx: -80 + i * 8, vy: -40, g: 200, life: 0.5, col: C.pale }); flashLight(w, a.x, a.y - 16, 46, C.pale, 0.3); } } };
})();

// ---- monsters, third pass ----------------------------------------------------------------------------
// What the liked ones share (slime, bat, spider, goblin, mud golem, wraith, deep horror): a round, heavy
// body, few parts, one or two lights. The rest are redrawn to that. Loaded after monsters2.js.
(function () {
  var K = THINGS.slime_king;
  K.parts = function () { return {
    body: { at: [2, 16], rows: G(44, 30).oval(22, 15, 18, 14).oval(22, 24, 21.5, 7).rect(0, 30, 44, 2, '.').poly([[8, 7], [11, 4]], 'm').poly([[6, 10], [7, 8]], 'm').rect(11, 13, 2, 4, 'e').rect(19, 13, 2, 4, 'e')
      .oval(31, 19, 6, 5, '+').oval(31, 19, 4.6, 3.6, 'o').oval(31, 19, 3, 2.2, 'O').rows() },
    crown: { at: [19, 11], pivot: [23, 17], rows: ['R...R...R', 'r..rRr..r', 'rr.rrr.rr', 'rrrrrrrrr', 'ddddddddd'] } }; };
  K.lights = [[6, -12, 40, 0.5], [0, -34, 18, 0.5]];
  K.fx = function (f, a, t, C) { for (var i = 0; i < 5; i++) { var k = (t * 0.35 + i * 0.23) % 1, p = wAt(a, 8 + i * 6, 42 - k * (12 + (i % 3) * 4)); if (k < 0.9) oset(f, p[0], p[1], C.dim, 0.2 + 0.25 * k); } };
})();

(function () {
  var K = THINGS.clay_hound;
  K.size = [36, 22]; K.lights = [[-12, -10, 20, 0.45]];
  K.parts = function () { return {
    tail: { at: [31, 2], pivot: [31, 7], rows: ['...##', '..##.', '.##..', '##...', '##...', '#....'] },
    body: { at: [0, 0], rows: G(36, 22).oval(23, 11, 10.5, 6.5).rect(14, 14, 4, 8).rect(20, 15, 3, 7).rect(25, 15, 3, 7).rect(29, 14, 4, 8).set(13, 21).set(28, 21).poly([[19, 7], [21, 10], [19, 12]], 'm').poly([[27, 7], [26, 10], [28, 12]], 'm').rows() },
    jaw: { at: [1, 12], pivot: [11, 13], rows: ['O#O#O#O####', '###########', '.#########.'] },
    head: { at: [0, 1], pivot: [12, 8], rows: G(15, 13).oval(7, 7, 6.6, 5.6).poly([[3, 3], [2, 0]]).poly([[4, 3], [3, 0]]).poly([[10, 3], [11, 0]]).poly([[9, 3], [10, 0]]).rect(0, 11, 15, 2, '.').set(3, 6, 'e').set(3, 7, 'e').set(7, 6, 'e').set(7, 7, 'e').set(2, 10, 'o').set(4, 10, 'o').set(6, 10, 'o').set(8, 10, 'o').rows() } }; };
  K.fx = function (f, a, t, C) { if (a.open > 0.25) { var p = wAt(a, 3, 12); orect(f, p[0], p[1], 5, 1, C.pale, 0.7 * a.open); } };
})();

(function () {
  var K = THINGS.ogre;
  K.parts = { body: { at: [0, 0], rows: G(40, 34).oval(23, 19, 11.5, 9.5).oval(22, 12, 10.5, 6).oval(19, 6, 5.6, 5).rect(15, 26, 6, 6).rect(25, 26, 6, 6).rect(13, 32, 9, 2).rect(24, 32, 9, 2).rect(33, 11, 5, 11).oval(35, 23, 3.2, 3.2)
      .set(16, 5, 'e').set(20, 5, 'e').set(15, 8, 'O').set(15, 7, 'O').set(21, 8, 'O').set(21, 7, 'O').poly([[13, 24], [33, 24]], 'm').set(22, 24, 'r').set(23, 24, 'R').set(24, 24, 'r').rows() },
    arm: K.parts.arm };
})();

(function () {
  var K = THINGS.clay_colossus;
  function arm() { return G(13, 27).rect(4, 0, 6, 15).oval(6.5, 20, 6.4, 6.4).poly([[4, 18], [6, 21], [5, 24]], 'd').set(8, 19, 'd').rows(); }
  K.parts = function () { return {
    arm_r: { at: [38, 13], pivot: [45, 15], rows: arm() },
    body: { at: [0, 0], rows: G(56, 48).oval(28, 16, 20, 7).rect(17, 16, 22, 15).oval(28, 31, 11, 5).rect(18, 33, 8, 13).rect(30, 33, 8, 13).rect(16, 45, 11, 3).rect(29, 45, 11, 3)
      .oval(28, 22, 6, 4, '+').rect(22, 22, 13, 7, '+').poly([[12, 13], [15, 16], [14, 19]], 'd').poly([[42, 12], [40, 15]], 'd').poly([[20, 38], [22, 41]], 'd').poly([[35, 36], [34, 40]], 'd').rows() },
    head: { at: [21, 1], pivot: [28, 10], rows: ['.....####.....', '....######....', '..##########..', '.############.', '##############', '##++++++++++##', '##############', '##############', '.############.'] },
    arm_l: { at: [5, 13], pivot: [11, 15], rows: arm() } }; };
  K.pose = function (a, u, t) { var up = bump(u, 1.0, 1.8, 1.95), dn = bump(u, 1.92, 2.05, 2.9), br = Math.sin(t * 1.2); a.y -= 3 * up; a.sy = 1 - 0.05 * dn + br * 0.01; a.flare = up + dn; a.p.arm_l = { r: br * 3 + 150 * up - 14 * dn }; a.p.arm_r = { r: -br * 3 - 150 * up + 14 * dn }; a.p.head = { y: Math.round(-2 * up + (dn > 0.5 ? 1 : 0) + (br > 0.6 ? 1 : 0)) }; };
  K.fx = function (f, a, t, C) { var g = a.flare || 0, i, p; for (i = 0; i < 11; i++) { p = wAt(a, 23 + i, 28); wFlame(f, p[0], p[1], 2 + ((hash2(i, (t * 8) | 0) * 4) | 0) + Math.round(2 * g), t, C.alt, C.altHot, i * 1.7, 0.35 + 0.3 * g); }
    var hm = partM(a._sp, 'head', a._base, 0, 0, a.p.head.y), e = mApply(hm, 24.5 + Math.round(3.5 + 3.5 * Math.sin(t * 0.9)), 6.5); orect(f, Math.floor(e[0]), Math.floor(e[1]), 3, 1, [1, 1, 1], 1.6); };
  K.lights = [[0, -22, 30, 0.5], [0, -42, 14, 0.4]];
})();

(function () {
  var K = THINGS.skeleton; K.size = [28, 26];
  K.parts = {
    body: { at: [11, 14], rows: ['...##...', '.######.', '#mmmmmm#', '#.####.#', '#mmmmmm#', '..####..', '..####..', '.######.', '.##..##.', '.##..##.', '.##..##.', '###.###.'] },
    head: { at: [10, 5], pivot: [15, 13], rows: ['..######..', '.########.', '##########', '#ee####ee#', '#ee####ee#', '####..####', '.########.', '.#m#m#m#m.', '..######..'] },
    arm: { at: [0, 8], pivot: [11, 16], rows: ['O...........', 'oO..........', '.oo.........', '..oo........', '...oo.......', '....oo......', '.....oo.#...', '......o#....', '.......##...', '........##..', '.........##.', '..........##'] } };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 2, a.y - 11, 13, 16, -110, -215, a.smear, C); };
  K.lights = [[-8, -14, 18, 0.4]];
})();

(function () {
  var K = THINGS.ghoul, pose0 = K.pose; K.size = [34, 24]; K.lights = [[-10, -10, 20, 0.5]];
  K.parts = function () { return {
    body: { at: [0, 0], rows: G(34, 24).oval(21, 11, 10.5, 8.5).rect(18, 17, 5, 6).rect(26, 17, 5, 6).rect(16, 22, 7, 2).rect(25, 22, 7, 2).set(18, 2).set(19, 2).set(23, 1).set(24, 1).set(28, 3).set(29, 4).rows() },
    head: { at: [2, 5], pivot: [11, 7], rows: G(13, 12).oval(6.5, 6, 6.2, 5.6).set(3, 4, 'e').set(7, 4, 'e').set(1, 7, 'O').set(2, 8, 'O').set(3, 7, 'O').set(4, 8, 'O').set(5, 7, 'O').set(6, 8, 'O').set(7, 7, 'O').set(8, 8, 'O').set(9, 7, 'O').rows() },
    claw: { at: [3, 14], pivot: [13, 16], rows: ['O....####..', '.o.#####...', 'O.####.....', '.o###......', 'O.##.......'] } }; };
  K.pose = function (a, u, t) { pose0(a, u, t); var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.06, 2.6); a.p.head = { r: Math.sin(t * 2) * 4 + 8 * cr - 10 * lg, y: Math.sin(t * 2) > 0.5 ? 1 : 0 }; };
})();

(function () {
  var K = THINGS.bone_lord, g = G(24, 57), y, x;
  for (y = 16; y < 57; y++) { var hw = 5.5 + (y - 16) * 0.165 + (y > 50 ? 0.4 : 0); for (x = Math.round(12 - hw); x < Math.round(12 + hw); x++) if (y < 55 || ((x + (y - 55)) % 4 < 2)) g.set(x, y); }
  g.oval(11.5, 17, 9.5, 3.4).oval(11.5, 10, 6.8, 5.8);
  for (y = 19; y < 52; y++) { g.set(11, y, '+'); g.set(12, y, '+'); }
  [20, 23, 26].forEach(function (ry) { g.poly([[9, ry], [14, ry]], 'm'); }); g.set(11, 29, 'o').set(12, 29, 'o').set(11, 30, 'O').set(12, 30, 'O').set(11, 31, 'o').set(12, 31, 'o');
  g.rect(7, 8, 3, 3, 'e').rect(13, 8, 3, 3, 'e').set(11, 12, '+').set(12, 12, '+'); [7, 9, 11, 13, 15].forEach(function (tx) { g.set(tx, 14, 'm'); });
  g.rect(6, 4, 12, 1, 'r').rect(6, 5, 12, 1, 'd'); [6, 9, 12, 15, 17].forEach(function (cx) { g.set(cx, 3, 'r'); g.set(cx, 2, 'R'); });
  K.parts = { body: { at: [20, 1], rows: g.rows() }, arm: K.parts.arm };
})();

(function () {
  var WU = ['.....#.#', '...#####', '.#######', '########', '####.#.#', '##......', '........'], WD = ['........', '........', '###.....', '######..', '########', '.###.###', '..#...#.'];
  var BODY = G(15, 16).oval(7, 8.5, 6.7, 6.1).poly([[2, 5], [0, 0]]).poly([[3, 4], [1, 1]]).poly([[12, 5], [14, 0]]).poly([[11, 4], [13, 1]]).rect(2, 7, 1, 3, 'e').rect(7, 7, 1, 3, 'e').set(2, 12, 'd').set(3, 12, 'r').set(4, 12, 'r').set(5, 12, 'r').set(6, 12, 'r').set(7, 12, 'd').set(4, 15).set(10, 15).rows();
  THINGS.fire_imp = { name: 'Fire imp', alt: W_EMBER, size: [34, 24], up: 13, lights: [[13, -14, 22, 0.55, 'alt']],
    frames: [WU, WD].map(function (wg) { return function () { return { tail: { at: [22, 8], rows: G(10, 12).thick([[0, 9], [4, 11], [7, 8], [7, 3]]).rows() }, wing_back: { at: [3, 9], rows: flipRows(wg) }, wing: { at: [24, 9], rows: wg }, body: { at: [10, 6], rows: BODY } }; }; }),
    pose: function (a, u, t) { var wd = bump(u, 1.35, 1.9, 2.0), sp = bump(u, 1.95, 2.05, 2.5); a.frame = Math.sin(t * 16) > 0 ? 0 : 1; a.y += Math.sin(t * 3.4) * 3 - 3 * wd - (a.frame ? 1 : 0); a.x += Math.sin(t * 1.9) * 3 + 5 * wd - 6 * sp; a.lean = 10 * wd - 14 * sp; a.sx = 1 + 0.12 * wd - 0.1 * sp; a.sy = 1 + 0.1 * wd; a.puff = wd; },
    fx: function (f, a, t, C) { var p = wAt(a, 30, 10); wFlame(f, p[0], p[1], 6, t, C.alt, C.altHot, 1); if (a.puff > 0.2) { p = wAt(a, 10, 18); odisc(f, p[0], p[1], a.puff * 2.4, C.altHot, 1.5); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (struck(u, pu)) { spawn(w, { kind: 'fire', x: a.x - 9, y: a.y - 6, vx: -95, vy: 24, life: 0.55, col: C.alt, hot: C.altHot }); flashLight(w, a.x - 8, a.y - 8, 40, C.alt, 0.3); } if (r() < dt * 6) spawn(w, { kind: 'spark', x: a.x + 13, y: a.y - 15, vx: (r() - 0.5) * 10, vy: -10 - r() * 16, g: -20, life: 0.5, col: C.alt, hot: C.altHot }); } };
})();

(function () {
  var SP = [[13, 8, -3], [19, 13, 1], [26, 9, 4]];
  function top(x) { return Math.round(24 - 9 * Math.sqrt(Math.max(0, 1 - Math.pow((x - 19) / 12, 2)))) + 1; }
  var K = THINGS.crystal_beetle; K.size = [38, 30]; K.lights = [[2, -20, 26, 0.55]];
  K.parts = function () {
    var g = G(38, 30).oval(19, 24, 12, 9).rect(0, 27, 38, 3, '.').oval(6, 23, 4.2, 3.6).poly([[3, 21], [1, 18], [2, 16]]).poly([[4, 21], [2, 18]]).rect(10, 27, 3, 3).rect(18, 27, 3, 3).rect(26, 27, 3, 3).rect(4, 26, 2, 3);
    g.set(4, 22, 'e').set(4, 23, 'e').poly([[10, 22], [14, 26]], 'm');
    SP.forEach(function (s) { for (var j = 0; j < s[1]; j++) { var k = j / s[1], hw = Math.round((1 - k) * 2.6), x = s[0] + Math.round(s[2] * k), y = top(s[0]) - j; for (var i = -hw; i <= hw; i++) g.set(x + i, y, i < 0 ? 'm' : i === 0 && hw ? 'o' : 'O'); } });
    return { body: { at: [0, 0], rows: g.rows() } }; };
  K.fx = function (f, a, t, C) { for (var i = 0; i < SP.length; i++) { var s = SP[i], q = ((t * 0.7 + i * 0.37) % 1.4) / 0.3, on = a.flare > 0.5; if (q < 1 || on) { var p = wAt(a, s[0] + Math.round(s[2]), top(s[0]) - s[1]), k = on ? 1 : Math.sin(q * Math.PI); oset(f, p[0], p[1], [1, 1, 1], 2.2 * k); } } };
  var tick0 = K.tick; K.tick = function (w, a, dt, u, pu, C) { tick0(w, { x: a.x, y: a.y - 4 }, dt, u, pu, C); };
})();

// Deep Maw: fangs of uneven length instead of a grille
THINGS.deep_maw.frames = [0.26, 0.42, 0.6].map(function (sl) { return function () { var cx = 38, cy = 27, rx = 23, ry = 21, ax = 44, ay = 27, TL = [4.5, 2.5, 6, 3, 5, 2.5]; return {
  tail: { at: [52, 14], pivot: [53, 26], rows: ['........##', '......####', '....#####.', '..######..', '.######...', '######....', '######....', '######....', '.######...', '..######..', '....#####.', '......####', '........##'] },
  fin: { at: [30, 0], rows: ['......#.....#.....#...', '.....##....##....##...', '....###...###...###...', '...####..####..####...', '..#####.#####.#####...', '.#####################', '######################'] },
  body: { at: [0, 0], rows: wRows(64, 50, function (x, y) { var dx = (x + 0.5 - cx) / rx, dy = (y + 0.5 - cy) / ry; if (dx * dx + dy * dy > 1) return '.'; if (x >= ax) return '#'; var open = (ax - x) * sl + 0.5, d = Math.abs(y + 0.5 - ay); if (d > open) return '#';
    var ph = x % 4, up = y < ay, len = TL[((x >> 2) + (up ? 0 : 3)) % 6] * (ph === 1 || ph === 2 ? 1 : 0.5), in0 = open - d; if (x < ax - 4 && in0 < len && open > 2.5) return in0 > len * 0.55 ? 'O' : 'o';
    return x > ax - 9 ? (d < 1.6 ? 'r' : 'd') : x > ax - 15 ? 'd' : '+'; }) },
  eye: { at: [37, 9], rows: ['##...', '.ee#.', 'eOOe#', '.eee.'] } }; }; });

// ---- monsters, fourth pass ---------------------------------------------------------------------------
// Kept: slime, cave bat, spider, goblin, slime king, mud golem, wraith, deep horror, deep maw.
// Redrawn by hand here: clay hound, ogre, colossus (steadied), skeleton, ghoul, bone lord, fire imp,
// crystal beetle. Loaded after monsters3.js.

// Clay hound: a fired-clay guardian dog. Sits like a statue, then springs.
THINGS.clay_hound = { name: 'Clay hound', size: [26, 24], lights: [[-6, -14, 20, 0.45]], parts: {
  tail: { at: [18, 10], pivot: [18, 15], rows: ['.##.', '####', '##.#', '.###', '..##', '.##.'] },
  body: { at: [3, 13], rows: ['..#############....', '..##############...', '.########m######...', '.#########m######..', '.########m#######..', '.####.###########..', '.####.####m######..', '.####..####m#####..', '.####..##########..', '.####...#########..', '#####..##########..'] },
  head: { at: [1, 4], pivot: [10, 12], rows: ['....##.....##....', '...####...####...', '..#############..', '.###############.', '.#e####e########.', '.###############.', '.##OoOoOo#######.', '..##############.', '...#############.'] } },
  pose: function (a, u, t) { var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.1, 2.75), air = Math.sin(Math.PI * seg(1.95, 2.35, u)), look = Math.sin(t * 0.7) > 0.86 ? 1 : 0; a.x += 3 * cr - 16 * lg; a.y -= 7 * air; a.sy = 1 - 0.14 * cr + 0.06 * air; a.sx = 1 + 0.08 * cr; a.lean = 4 * cr - 16 * air; a.p.head = { r: 6 * look + 6 * cr - 10 * lg, y: cr > 0.5 ? 1 : 0 }; a.p.tail = { r: (Math.sin(t * 0.9) > 0.7 ? Math.sin(t * 14) * 16 : 0) - 24 * cr + 20 * lg }; a.open = lg; },
  fx: function (f, a, t, C) { if (a.open > 0.3) { var hm = partM(a._sp, 'head', a._base, a.p.head.r, 0, a.p.head.y), p = mApply(hm, 4.5, 10.5); orect(f, Math.floor(p[0]), Math.floor(p[1]), 6, 1, C.hot, 1.2 * a.open); } },
  tick: function (w, a, dt, u, pu, C) { if (pu < 2.08 && u >= 2.08) { for (var j = 0; j < 3; j++) { wLine(w, a.x - 11 - j * 3, a.y - 17, a.x - 15 - j * 3, a.y - 11, C.pale, 0.22 + j * 0.04); wLine(w, a.x - 11 - j * 3, a.y - 5, a.x - 15 - j * 3, a.y - 11, C.pale, 0.22 + j * 0.04); } wMotes(w, a.x - 16, a.y - 11, 5, C.pale, 6, 20); flashLight(w, a.x - 14, a.y - 11, 26, C.pale, 0.2); } if (pu < 1.95 && u >= 1.95) wBits(w, a.x + 6, a.y - 1, 5, 50); if (pu < 2.35 && u >= 2.35) wBits(w, a.x, a.y - 1, 4, 40); } };

// Ogre: head, underbite and tusks, a belly over a belt, bowed legs, a studded club.
(function () {
  var K = THINGS.ogre;
  K.parts = {
    body: { at: [12, 6], rows: ['........######............', '.......########...........', '.......#e####e#...........', '.......########...........', '......O########O..........', '......O########O..........', '......##########..........', '...##################.....', '.######################...', '########################..', '########################..', '.#######################..', '..####################.###', '..####################.###', '.#####################.###', '.#####################.###', '.#####################.###', '.#####################.###', '..####################.###', '..mmmmmmmmrRrmmmmmmmmm.###', '...######m##m########..###', '...#####m####m#######...#.', '....#######..#######......', '....######....######......', '....######....######......', '....######....######......', '...#######...#######......', '..########..########......'] },
    arm: { at: [1, 3], pivot: [14, 15], rows: ['..O.O.........', '.#####........', 'O######.......', '.######O......', 'O#####........', '.#####........', '..####........', '...####.......', '....####......', '.....####.....', '......#####...', '.......######.', '........######', '.........#####'] } };
  K.size = [40, 34]; K.lights = [[-8, -24, 22, 0.45]];
  K.pose = function (a, u, t) { var up = bump(u, 1.2, 1.85, 2.0), dn = bump(u, 1.95, 2.08, 2.8); a.p.arm = { r: Math.sin(t * 1.8) * 4 + 70 * up - 75 * dn }; a.lean = 5 * up - 8 * dn; a.x += 3 * up - 6 * dn; a.y -= (Math.sin(t * 1.8) > 0.7 ? 1 : 0); a.smear = u >= 1.95 && u < 2.25 ? seg(1.95, 2.25, u) : -1; };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 2, a.y - 19, 19, 23, -120, -210, a.smear, C); };
})();

// Clay Colossus: same figure, standing still. Only the fire and the eye move until it strikes.
(function () {
  var K = THINGS.clay_colossus, parts0 = K.parts;
  K.parts = function () { var p = parts0(), R = p.body.rows, x;
    for (x = 17; x <= 38; x++) { if (R[18][x] === '#') setCh(R, x, 18, 'm'); if (x < 22 || x > 34) setCh(R, x, 31, 'm'); }
    [[12, 12], [16, 11], [40, 11], [44, 12]].forEach(function (s) { setCh(R, s[0], s[1], 'm'); });
    ['.##.', '####', '####'].forEach(function (r, i) { for (x = 0; x < 4; x++) if (r[x] === '#') { setCh(R, 11 + x, 7 + i, '#'); setCh(R, 41 + x, 7 + i, '#'); } });
    [p.arm_l, p.arm_r].forEach(function (ar) { ar.rows[12] = ar.rows[12].replace(/#/g, 'm'); });
    return p; };
  K.pose = function (a, u, t) { var up = bump(u, 1.0, 1.8, 1.95), dn = bump(u, 1.92, 2.05, 2.9); a.y -= Math.round(3 * up); a.sy = 1 - 0.05 * dn; a.flare = up + dn; a.p.arm_l = { r: 150 * up - 14 * dn }; a.p.arm_r = { r: -150 * up + 14 * dn }; a.p.head = { y: Math.round(-2 * up + (dn > 0.5 ? 1 : 0)) }; };
  var tick0 = K.tick; K.tick = function (w, a, dt, u, pu, C) { tick0(w, a, dt, u, pu, C); var r = w.rng; if (r() < dt * 3) spawn(w, { kind: 'spark', x: a.x + (r() < 0.5 ? -15 : 15), y: a.y - 41, vx: (r() - 0.5) * 8, vy: -12 - r() * 14, g: -16, life: 0.7, col: C.alt, hot: C.altHot }); };
})();

// Skeleton: tall and thin, ribs you can see through.
(function () {
  var K = THINGS.skeleton; K.size = [28, 34]; K.lights = [[-8, -20, 18, 0.45]];
  K.parts = {
    body: { at: [10, 13], rows: ['.....#.....', '..#######..', '.#mmmmmmm.#', '.....#....#', '..mmmmmmm.#', '.....#....#', '...mmmmm..#', '.....#....#', '.....#....#', '....###...#', '...#####..m', '...##.##...', '...#...#...', '...#...#...', '...#...#...', '...m...m...', '...#...#...', '...#...#...', '...#...#...', '...#...#...', '..###.###..'] },
    jaw: { at: [13, 12], rows: ['m.m.m', '.###.'] },
    head: { at: [12, 5], pivot: [15, 12], rows: ['.#####.', '#######', '#ee#ee#', '#ee#ee#', '###.###', '.#####.', '.m#m#m.'] },
    arm: { at: [0, 3], pivot: [11, 14], rows: ['O...........', 'oO..........', '.oo.........', '..oo........', '...oo.......', '....oo......', '.....oo.#...', '......o#....', '.......#....', '........#...', '.........m..', '..........##'] } };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 2, a.y - 19, 13, 16, -110, -215, a.smear, C); };
  var tick0 = K.tick; K.tick = function (w, a, dt, u, pu, C) { tick0(w, { x: a.x, y: a.y - 6 }, dt, u, pu, C); };
})();

// Ghoul: gaunt and bent double, a head that hangs, one long arm that drags its claws.
(function () {
  var K = THINGS.ghoul, tick0 = K.tick; K.size = [30, 28]; K.lights = [[-9, -12, 20, 0.5]];
  K.parts = {
    body: { at: [4, 9], rows: ['............#m#m#m......', '..........#########.....', '.........##########m....', '........#############...', '.......##############...', '.......#############m...', '........#############...', '.........############...', '..........##########....', '............########....', '............#######.....', '...........#######......', '...........######.......', '...........##.###.......', '...........##..##.......', '..........##...##.......', '..........##...##.......', '..........##....##......', '.........###...###......'] },
    head: { at: [5, 11], pivot: [12, 13], rows: ['.######.', '########', '#e##e###', '########', '#OoOoO##', '.######.'] },
    claw: { at: [10, 13], pivot: [14, 14], rows: ['....##', '...##.', '...##.', '..##..', '..##..', '..#...', '..#...', '.##...', '.##...', '.#....', '.#....', '###...', '#.#.#.', 'O.O.O.'] } };
  K.pose = function (a, u, t) { var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.06, 2.6), sw = Math.sin(t * 1.8); a.x += 3 * cr - 9 * lg; a.lean = 5 * cr - 9 * lg + sw * 1.5; a.p.head = { r: sw * 6 + 10 * cr - 14 * lg, y: sw > 0.4 ? 1 : 0 }; a.p.claw = { r: sw * 5 - 60 * cr + 75 * lg }; a.smear = u >= 1.95 && u < 2.2 ? seg(1.95, 2.2, u) : -1; };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 2, a.y - 13, 13, 15, -235, -150, a.smear, C, 1.2); swipe(f, a.x - 2, a.y - 13, 16, 17, -230, -155, a.smear, C, 0.8); };
  K.tick = function (w, a, dt, u, pu, C) { if (pu < 2.06 && u >= 2.06) wMotes(w, a.x - 18, a.y - 8, 6, C.pale, 6, 18); if (w.rng() < dt * 1.5) spawn(w, { kind: 'goo', x: a.x - 8 + w.rng() * 4, y: a.y - 12, vx: 0, vy: 0, g: 200, floor: 'stick', life: 1.2, col: C.pale }); };
})();

// Bone Lord: a giant crowned skull in a ragged cloak, with two loose hands.
(function () {
  var TAT = [9, 4, 11, 6, 10, 3, 8, 11, 5, 9, 2, 10, 7, 11, 4, 9, 6, 11, 3, 8, 10, 5, 9, 4, 11, 7];
  THINGS.bone_lord = { name: 'Bone Lord', boss: true, size: [64, 58], up: 3, lights: [[0, -38, 36, 0.5], [0, -54, 14, 0.5]], parts: function () {
    var cl = G(26, 32), x, y; for (y = 0; y < 32; y++) for (x = 0; x < 26; x++) if (Math.abs(x - 12.5) <= 12.5 - y * 0.14 && y < 20 + TAT[x]) cl.set(x, y);
    var sk = G(26, 20).oval(13, 9.5, 12.6, 9.7).rect(5, 12, 16, 8).oval(7.5, 10.5, 3.7, 3.7, '+').oval(18.5, 10.5, 3.7, 3.7, '+').rect(7, 10, 2, 2, 'e').rect(18, 10, 2, 2, 'e').set(12, 15, '+').set(13, 15, '+').set(12, 14, '+').set(13, 16, '+').set(12, 16, '+');
    for (x = 6; x < 20; x += 2) sk.set(x, 19, 'O');
    var hand = ['.#######.', '#########', '#m#m#m#m#', '#########', '#.#.#.#.#', '#.#.#.#.#', '..#.#.#..'];
    return { cloak: { at: [19, 22], rows: cl.rows() }, jaw: { at: [25, 25], rows: ['#o#o#o#o#o#o#o', '##############', '##############', '.############.', '..##########..'] }, skull: { at: [19, 5], rows: sk.rows() },
      crown: { at: [24, 2], rows: ['R...R..RR..R...R', 'r..rr..rr..rr..r', 'rrrrrrrrrrrrrrrr', 'dddddddddddddddd'] }, hand_l: { at: [4, 30], rows: hand }, hand_r: { at: [51, 30], rows: hand } }; },
    pose: function (a, u, t) { var up = bump(u, 1.0, 1.8, 1.95), dn = bump(u, 1.92, 2.05, 2.9), b = Math.sin(t * 1.5); a.y += Math.round(b * 1.6); a.open = 0.25 * (Math.sin(t * 0.8) > 0.6 ? 1 : 0) + up * 0.6 + dn; a.p.jaw = { y: Math.round(1 + 3 * Math.min(1, a.open)) }; a.p.crown = { y: Math.round(-1 * up) }; a.p.hand_l = { x: Math.round(-3 * up - 6 * dn), y: Math.round(-b * 2 - 16 * up + 23 * dn) }; a.p.hand_r = { x: Math.round(2 * up), y: Math.round(Math.cos(t * 1.5) * 2 - 5 * up + 3 * dn) }; a.lean = 2 * up - 3 * dn; },
    fx: function (f, a, t, C) { var o = Math.min(1, a.open || 0), p = wAt(a, 26, 25), i; if (o > 0.2) orect(f, p[0], p[1], 12, Math.round(1 + 3 * o), C.pale, 0.5 + 0.9 * o); if (o > 0.7) orect(f, p[0] + 2, p[1] + 1, 8, 2, C.hot, 1.6 * o); for (i = 0; i < 7; i++) { var b = wAt(a, 21 + i * 4, 50 + (i * 5) % 4), yy = b[1] + Math.round(2 + 2 * Math.sin(t * 3 + i * 1.3)); if (Math.sin(t * 2.3 + i * 2.1) > -0.3) oset(f, b[0] + Math.round(Math.sin(t * 2 + i) * 1.5), yy, C.dim, 0.25); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 2.05 && u >= 2.05) { wWave(w, a.x - 30, C.pale); w.shake = 5; flashLight(w, a.x - 30, FLOOR - 4, 60, C.pale, 0.35); wBits(w, a.x - 30, FLOOR - 2, 10, 110); wMotes(w, a.x - 30, FLOOR - 4, 12, C.pale, 24, 50); wRing(w, a.x - 2, a.y - 26, C.pale, true); } if (r() < dt * 4) spawn(w, { kind: 'smoke', x: a.x + (r() - 0.5) * 22, y: a.y - 4, vx: 2, vy: 6 + r() * 5, life: 0.9, col: C.pale, p: r() * 6.28 }); if (r() < dt * 2) spawn(w, { kind: 'mote', x: a.x + (r() - 0.5) * 12, y: a.y - 54, vx: 0, vy: -8, life: 0.6, col: C.alt }); } };
})();

// Fire imp: a goblin's small burning cousin. Big horned head, ember grin, a fireball thrown from the hand.
THINGS.fire_imp = { name: 'Fire imp', alt: W_EMBER, size: [30, 26], up: 10, lights: [[10, -10, 20, 0.5, 'alt']], parts: function () { return {
  wing: { at: [17, 7], pivot: [18, 14], rows: ['...#....#..', '..##...##..', '.###..###.#', '###########', '###########', '.####.####.', '..##...##..', '..#....#...'] },
  tail: { at: [17, 13], rows: G(10, 10).thick([[0, 6], [3, 8], [6, 6], [7, 2]]).set(6, 1).set(9, 1).set(7, 0).set(8, 0).rows() },
  body: { at: [8, 13], rows: ['.....####..', '....######.', '###.######.', '..########.', '.....####..', '.....#..#..', '.....#..#..', '....##..#..', '........##.'] },
  head: { at: [8, 4], pivot: [14, 12], rows: ['#..........#', '##........##', '.##.####.##.', '..########..', '.##########.', '.#e###e####.', '.##########.', '..#rRrRr##..', '...######...'] } }; },
  pose: function (a, u, t) { var wd = bump(u, 1.35, 1.9, 2.0), sp = bump(u, 1.95, 2.05, 2.5); a.p.wing = { r: Math.sin(t * 17) * 22 }; a.p.head = { r: Math.sin(t * 2.3) * 5 + 10 * wd - 12 * sp, y: Math.sin(t * 3.4) > 0.6 ? -1 : 0 }; a.y += Math.sin(t * 3.4) * 2.5 - 2 * wd; a.x += Math.sin(t * 1.9) * 2 + 4 * wd - 6 * sp; a.lean = 7 * wd - 12 * sp; a.puff = wd; },
  fx: function (f, a, t, C) { var p = wAt(a, 24, 12); wFlame(f, p[0], p[1], 4, t, C.alt, C.altHot, 1); if (a.puff > 0.15) { p = wAt(a, 6, 15); odisc(f, p[0], p[1], a.puff * 2.6, C.altHot, 1.6); odisc(f, p[0], p[1], a.puff * 1.2, [1, 1, 1], 1.2); } },
  tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (struck(u, pu)) { spawn(w, { kind: 'fire', x: a.x - 10, y: a.y - 10, vx: -95, vy: 18, life: 0.55, col: C.alt, hot: C.altHot }); flashLight(w, a.x - 10, a.y - 10, 40, C.alt, 0.3); } if (r() < dt * 5) spawn(w, { kind: 'spark', x: a.x + 9, y: a.y - 14, vx: (r() - 0.5) * 10, vy: -10 - r() * 16, g: -20, life: 0.5, col: C.alt, hot: C.altHot }); } };

// Crystal beetle: one light. A rhinoceros beetle whose horn is a single big crystal.
THINGS.crystal_beetle = { name: 'Crystal beetle', size: [34, 18], lights: [[-10, -11, 24, 0.55]], parts: {
  body: { at: [4, 4], rows: ['.O........................', '.OO.......................', '.oOO......#######.........', '..oOO...###mmmmm###.......', '..moOO.##############.....', '...moOO###############....', '....moO################...', '.....mo################...', '...####e###############...', '...####################...', '....##################....', '.....#.#....#..#...#.#....', '....#..#...#...#...#..#...', '....#..#...#...#...#..#...'] } },
  pose: function (a, u, t) { var cr = bump(u, 1.3, 1.9, 2.0), lg = bump(u, 1.95, 2.1, 2.8), step = Math.sin(t * 5) > 0 ? 1 : 0; a.x += 6 * cr - 15 * lg + step * 0.6; a.y -= step * (1 - cr) * 0.6; a.lean = 5 * cr - 9 * lg; a.sy = 1 - 0.06 * cr; a.flare = cr + lg; },
  fx: function (f, a, t, C) { var p = wAt(a, 5, 4), tw = ((t * 0.6) % 1.6) / 0.35, k = a.flare > 0.4 ? 1 : tw < 1 ? Math.sin(tw * Math.PI) : 0; if (k > 0) { oset(f, p[0], p[1], [1, 1, 1], 2.4 * k); oset(f, p[0], p[1] - 1, C.pale, 1.2 * k); oset(f, p[0] - 1, p[1], C.pale, 1.2 * k); } if (a.flare > 0.6) for (var i = 0; i < 6; i++) { var q = wAt(a, 6 + i, 5 + i); oset(f, q[0], q[1], C.hot, 1.4 * a.flare); } },
  tick: function (w, a, dt, u, pu, C) { if (pu < 2.05 && u >= 2.05) { for (var i = 0; i < 4; i++) spawn(w, { kind: 'ray', x: a.x - 14, y: a.y - 12, a: Math.PI * (0.85 + i * 0.1), len: 10 + i * 2, vx: -60, vy: -20 + i * 12, life: 0.4, col: C.pale }); flashLight(w, a.x - 14, a.y - 12, 44, C.pale, 0.3); wRing(w, a.x - 15, a.y - 11, C.pale); } if (pu < 1.95 && u >= 1.95) wBits(w, a.x + 10, a.y - 1, 5, 50); } };

// ---- fourth pass, second try at four of them ---------------------------------------------------------
// Ghoul: half out of the ground, dragging itself forward on one long arm.
(function () {
  var K = THINGS.ghoul; K.size = [34, 18]; K.lights = [[-8, -10, 20, 0.5], [2, -20, 16, 0.4]];
  K.parts = {
    body: { at: [8, 2], rows: ['......#..#.#..............', '.....#########............', '....###########...........', '...#############..........', '...#e###e########.........', '...###############........', '...#OoOoOo#########.......', '....################......', '....#################.....', '...###################....', '..#####################...', '.#######################..', '.#######################..', '########################..', '#m##m####m###m####m##m##..', '.#..##.#...#..##.#..#.#...'] },
    claw: { at: [0, 9], pivot: [13, 11], rows: ['.........#####', '......#######.', '....#####.....', '..####........', '.###..........', 'O#O#O.........', 'O.O.O.........'] } };
  K.pose = function (a, u, t) { var cr = bump(u, 1.35, 1.9, 2.0), lg = bump(u, 1.95, 2.06, 2.6), sw = Math.sin(t * 1.8), scr = Math.sin(t * 0.8) > 0.5 ? Math.sin(t * 12) * 4 : 0; a.x += 2 * cr - 7 * lg; a.lean = 4 * cr - 8 * lg + sw * 1.2; a.sy = 1 + sw * 0.03 + 0.08 * cr - 0.06 * lg; a.p.claw = { r: scr + 70 * cr - 22 * lg, x: Math.round(-3 * lg) }; a.smear = u >= 1.95 && u < 2.2 ? seg(1.95, 2.2, u) : -1; };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 4, a.y - 7, 13, 15, -100, -185, a.smear, C, 1.3); swipe(f, a.x - 4, a.y - 7, 16, 17, -105, -180, a.smear, C, 0.8); };
  K.tick = function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 2.06 && u >= 2.06) { wMotes(w, a.x - 18, a.y - 4, 6, C.pale, 6, 18); wBits(w, a.x - 16, a.y - 1, 5, 60); } if (r() < dt * 2) wBits(w, a.x + (r() - 0.5) * 20, a.y - 1, 1, 20); if (r() < dt * 1.5) spawn(w, { kind: 'goo', x: a.x - 3 + r() * 5, y: a.y - 9, vx: 0, vy: 0, g: 200, floor: 'stick', life: 1.0, col: C.pale }); };
})();

// Bone Lord: skull face that reads in its own light, a wide mantle, bigger hands.
(function () {
  var K = THINGS.bone_lord, TAT = [6, 2, 9, 4, 8, 1, 7, 10, 3, 8, 2, 9, 5, 10, 3, 8, 5, 10, 2, 7, 9, 4, 8, 3, 10, 6, 9, 2, 7, 4, 10, 5, 8, 1, 6, 3];
  K.parts = function () {
    var cl = G(36, 34), x, y; for (y = 0; y < 34; y++) for (x = 0; x < 36; x++) { var hw = y < 5 ? 12 + y * 1.2 : 18 - (y - 5) * 0.2; if (Math.abs(x - 17.5) <= hw && y < 23 + TAT[x]) cl.set(x, y); }
    var sk = G(26, 21).oval(13, 9, 12.6, 9.4).rect(6, 12, 14, 9).oval(7.5, 10, 3.9, 3.6, 'm').oval(18.5, 10, 3.9, 3.6, 'm').oval(7.5, 10.4, 2.6, 2.4, '#').oval(18.5, 10.4, 2.6, 2.4, '#').rect(7, 10, 2, 2, 'e').rect(18, 10, 2, 2, 'e').set(12, 15, 'm').set(13, 15, 'm').set(12, 14, 'm').set(13, 16, 'm').set(12, 16, 'm').set(13, 14, 'm');
    for (x = 7; x < 19; x += 2) { sk.set(x, 20, 'O'); sk.set(x, 19, 'o'); }
    var hand = ['...#####...', '.#########.', '###########', '#m##m##m##m', '###########', '##.##.##.##', '##.##.##.##', '##.##.##.##', '.#..#..#..#'];
    return { cloak: { at: [14, 22], rows: cl.rows() }, jaw: { at: [26, 26], rows: ['o#o#o#o#o#o#', '############', '############', '.##########.'] }, skull: { at: [19, 5], rows: sk.rows() },
      crown: { at: [24, 2], rows: ['R...R..RR..R...R', 'r..rr..rr..rr..r', 'rrrrrrrrrrrrrrrr', 'dddddddddddddddd'] }, hand_l: { at: [1, 30], rows: hand }, hand_r: { at: [52, 30], rows: hand } }; };
  K.fx = function (f, a, t, C) { var o = Math.min(1, a.open || 0), p = wAt(a, 27, 26), i; if (o > 0.2) orect(f, p[0], p[1], 10, Math.round(1 + 3 * o), C.pale, 0.5 + 0.9 * o); if (o > 0.7) orect(f, p[0] + 2, p[1] + 1, 6, 2, C.hot, 1.6 * o); for (i = 0; i < 9; i++) { var b = wAt(a, 16 + i * 4, 52 + (i * 5) % 4), yy = b[1] + Math.round(2 + 2 * Math.sin(t * 3 + i * 1.3)); if (Math.sin(t * 2.3 + i * 2.1) > -0.3) oset(f, b[0] + Math.round(Math.sin(t * 2 + i) * 1.5), yy, C.dim, 0.25); } };
})();

// Fire imp: seen from the front, even on both sides. One flame, between the horns.
(function () {
  var WU = ['.....#.#', '...#####', '.#######', '########', '####.#.#', '##......', '........'], WD = ['........', '........', '###.....', '######..', '########', '.###.###', '..#...#.'];
  THINGS.fire_imp = { name: 'Fire imp', alt: W_EMBER, size: [30, 26], up: 10, lights: [[0, -24, 16, 0.5, 'alt'], [0, -22, 20, 0.45]],
    frames: [WU, WD].map(function (wg) { return function () { return {
      wing_back: { at: [3, 11], rows: flipRows(wg) }, wing: { at: [19, 11], rows: wg },
      body: { at: [11, 14], rows: ['.######.', '########', '########', '.######.', '..####..', '..#..#.#', '..#..#.#', '.##..###', '......#.', '.....###'] },
      head: { at: [9, 5], pivot: [15, 13], rows: ['#..........#', '##........##', '.##.####.##.', '..########..', '.##########.', '.#ee####ee#.', '.##########.', '..#rRrRrR#..', '...######...'] } }; }; }),
    pose: function (a, u, t) { var wd = bump(u, 1.35, 1.9, 2.0), sp = bump(u, 1.95, 2.05, 2.5); a.frame = Math.sin(t * 15) > 0 ? 0 : 1; a.p.head = { r: Math.sin(t * 2.3) * 5 + 8 * wd - 10 * sp, y: (a.frame ? 0 : -1) }; a.y += Math.sin(t * 3.4) * 2.5 - 3 * wd + (a.frame ? 1 : 0); a.x += Math.sin(t * 1.9) * 2 + 4 * wd - 6 * sp; a.lean = 6 * wd - 10 * sp; a.puff = wd; },
    fx: function (f, a, t, C) { var hm = partM(a._sp, 'head', a._base, a.p.head.r, 0, a.p.head.y), q = mApply(hm, 15, 7.5); wFlame(f, Math.floor(q[0]), Math.floor(q[1]), 5 + Math.round(3 * (a.puff || 0)), t, C.alt, C.altHot, 2); wFlame(f, Math.floor(q[0]) + 1, Math.floor(q[1]), 3, t, C.alt, C.altHot, 5); if (a.puff > 0.15) { var p = wAt(a, 7, 19); odisc(f, p[0], p[1], a.puff * 2.6, C.altHot, 1.6); odisc(f, p[0], p[1], a.puff * 1.2, [1, 1, 1], 1.2); } },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng; if (struck(u, pu)) { spawn(w, { kind: 'fire', x: a.x - 9, y: a.y - 7, vx: -95, vy: 14, life: 0.55, col: C.alt, hot: C.altHot }); flashLight(w, a.x - 9, a.y - 7, 36, C.alt, 0.3); } if (r() < dt * 5) spawn(w, { kind: 'spark', x: a.x, y: a.y - 24, vx: (r() - 0.5) * 10, vy: -10 - r() * 16, g: -20, life: 0.5, col: C.alt, hot: C.altHot }); } };
})();

// Crystal beetle: a taller shell that catches light from above, studded with small crystals behind the horn.
(function () {
  var K = THINGS.crystal_beetle; K.size = [38, 18]; K.lights = [[-12, -11, 24, 0.55], [4, -20, 22, 0.7]];
  K.parts = { body: { at: [4, 5], rows: ['.O............................', '.OO...........................', '.oOO.........##o##o##.........', '..oOO......############.......', '..moOO...######m#########.....', '...moOO.#######m##########....', '....moO########m###########...', '.....mo#######m############...', '...####e######m############...', '...###########m############...', '....##########m###########....', '.....#..#......#..#....#..#...', '....#...#.....#...#....#...#..'] } };
  K.fx = function (f, a, t, C) { var p = wAt(a, 5, 5), tw = ((t * 0.6) % 1.6) / 0.35, k = a.flare > 0.4 ? 1 : tw < 1 ? Math.sin(tw * Math.PI) : 0; if (k > 0) { oset(f, p[0], p[1], [1, 1, 1], 2.4 * k); oset(f, p[0], p[1] - 1, C.pale, 1.2 * k); oset(f, p[0] - 1, p[1], C.pale, 1.2 * k); } if (a.flare > 0.6) for (var i = 0; i < 6; i++) { var q = wAt(a, 6 + i, 6 + i); oset(f, q[0], q[1], C.hot, 1.4 * a.flare); } };
})();
THINGS.clay_hound.tick = function (w, a, dt, u, pu, C) { if (pu < 2.08 && u >= 2.08) { wLine(w, a.x - 11, a.y - 16, a.x - 15, a.y - 11, C.pale, 0.22); wLine(w, a.x - 11, a.y - 6, a.x - 15, a.y - 11, C.pale, 0.22); wMotes(w, a.x - 16, a.y - 11, 5, C.pale, 6, 20); } if (pu < 1.95 && u >= 1.95) wBits(w, a.x + 6, a.y - 1, 5, 50); if (pu < 2.35 && u >= 2.35) wBits(w, a.x, a.y - 1, 4, 40); };

// ---- monsters, fifth pass ----------------------------------------------------------------------------
// Clay hound (cuter, drawn poses), two-headed ogre with a massive club, skeleton with a rune greatsword,
// ghoul and Bone Lord again. New shared motif: light that drools. A lit strand stretches from a mouth, a
// blade or a hand, lets go, and the drop cools on the floor.
function drool(f, x, y, t, C, seed, max) { var k = (t * 0.7 + seed) % 1, len = 1 + Math.floor(k * (max || 4)); for (var j = 0; j < len; j++) oset(f, x, y + j, j === len - 1 ? C.hot : C.pale, j === len - 1 ? 1.3 : 0.7); }
function droolDrop(w, x, y, t, dt, C, seed) { var k = (t * 0.7 + seed) % 1, pk = ((t - dt) * 0.7 + seed) % 1; if (pk > k) spawn(w, { kind: 'goo', x: x, y: y + 4, vx: 0, vy: 10, g: 220, floor: 'stick', life: 1.5, col: C.pale }); }
function sym(half) { return half + half.split('').reverse().join(''); }

// Clay hound: a clay pup. Three drawn poses: sit, bow, leap.
(function () {
  var HEAD = ['..##.....#....', '.####...###...', '.###########..', '##############', '#ee#####ee####', '#ee#####ee####', '####m#########', '###O#O########', '.############.', '..##########..'];
  var TAIL = ['.##.', '####', '##.#', '.###', '..##', '.##.'];
  var SIT = ['.##############..', '###############..', '########m#######.', '#########m######.', '####.###m#######.', '####.###########.', '####..##########.', '####..##########.', '####...#########.', '#####.##########.'];
  var BOW = ['..............####..', '............#######.', '..........#########.', '.......#####m######.', '....########m######.', '.##################.', '###########...#####.', '####..........####..', '###...........####..'];
  var LEAP = ['....##################..', '..###########m##########', '#############m##########', '####.################.##', '##....############.....#'];
  THINGS.clay_hound = { name: 'Clay hound', size: [30, 24], lights: [[-7, -14, 20, 0.5]],
    frames: [
      function () { return { tail: { at: [23, 12], pivot: [23, 17], rows: TAIL }, body: { at: [8, 14], rows: SIT }, head: { at: [3, 4], pivot: [11, 13], rows: HEAD } }; },
      function () { return { tail: { at: [24, 10], pivot: [24, 15], rows: TAIL }, body: { at: [6, 15], rows: BOW }, head: { at: [0, 10], pivot: [9, 19], rows: HEAD } }; },
      function () { return { tail: { at: [26, 9], pivot: [26, 14], rows: TAIL }, body: { at: [4, 13], rows: LEAP }, head: { at: [0, 6], pivot: [9, 15], rows: HEAD } }; }],
    pose: function (a, u, t) {
      var bow = u >= 1.3 && u < 1.92, leap = u >= 1.92 && u < 2.3, land = u >= 2.3 && u < 2.55, back = u >= 2.55 && u < 3.05, happy = u >= 3.05 && u < 3.7;
      var air = Math.sin(Math.PI * seg(1.92, 2.3, u)), fw = easeOut(seg(1.92, 2.3, u)) * (1 - seg(2.55, 3.05, u)), wagOn = bow || happy || Math.sin(t * 0.9) > 0.55, tilt = Math.sin(t * 0.6 + 1) > 0.8 ? 1 : 0;
      a.frame = leap ? 2 : (bow || land) ? 1 : 0;
      a.x -= 17 * fw - (bow ? Math.sin(t * 32) * 0.7 + 2 * seg(1.3, 1.9, u) : 0); a.y -= 9 * air + (back ? Math.abs(Math.sin(seg(2.55, 3.05, u) * Math.PI * 3)) * 3 : 0) + (happy ? Math.abs(Math.sin(t * 13)) * 1.5 : 0);
      a.lean = leap ? -14 + 26 * seg(1.92, 2.3, u) : 0; a.sy = 1 + (a.frame === 0 ? Math.sin(t * 6) * 0.025 : 0) - (land ? 0.1 * (1 - seg(2.3, 2.55, u)) : 0);
      a.p.tail = { r: wagOn ? Math.sin(t * (bow ? 26 : 16)) * 22 : 0 }; a.p.head = { r: (a.frame === 0 ? 10 * tilt + (happy ? Math.sin(t * 13) * 5 : 0) : 0) - (leap ? 12 : 0), y: a.frame === 0 && Math.sin(t * 6) > 0.6 ? 1 : 0 }; a.bite = u >= 2.02 && u < 2.3 ? 1 : 0; a.pant = a.frame === 0; },
    fx: function (f, a, t, C) { var hd = a._sp.parts && a._sp.parts.head, ox = a.frame === 0 ? 3 : 0, oy = a.frame === 0 ? 4 : a.frame === 1 ? 10 : 6, hm = partM(a._sp, 'head', a._base, a.p.head.r, 0, a.p.head.y), p = mApply(hm, ox + 4.5, oy + 8.5); p = [Math.floor(p[0]), Math.floor(p[1])];
      if (a.bite) { orect(f, p[0] - 2, p[1] - 1, 5, 2, C.hot, 1.6); } else if (a.pant) drool(f, p[0], p[1] + 1, t, C, 0.3, 3); a._lamp = p; },
    tick: function (w, a, dt, u, pu, C) { var p = a._lamp || [a.x - 8, a.y - 11]; if (pu < 2.04 && u >= 2.04) { wLine(w, p[0] - 2, p[1] - 5, p[0] - 6, p[1], C.pale, 0.22); wLine(w, p[0] - 2, p[1] + 5, p[0] - 6, p[1], C.pale, 0.22); wMotes(w, p[0] - 5, p[1], 5, C.pale, 6, 20); flashLight(w, p[0] - 4, p[1], 20, C.pale, 0.2); } if (pu < 1.92 && u >= 1.92) wBits(w, a.x + 8, a.y - 1, 5, 50); if (pu < 2.3 && u >= 2.3) wBits(w, a.x, a.y - 1, 5, 40); if (a.pant) droolDrop(w, p[0], p[1], w.time, dt, C, 0.3); } };
})();

// Ogre: two heads that do not agree, and a club as long as it is tall.
THINGS.ogre = { name: 'Ogre', size: [52, 38], lights: [[-6, -27, 24, 0.45], [9, -30, 18, 0.35]], parts: {
  body: { at: [22, 18], rows: ['....#####################.', '..########################', '.#########################', '##########################', '##########################', '##########################', '.#########################', '.########################.', '..#######################.', '..#######################.', '..#######################.', '..mmmmmmmmmmrRrmmmmmmmmmm.', '...#####################..', '...######m#####m########..', '....########..#########...', '....#######....########...', '....#######....########...', '....#######....########...', '...########...#########...', '..#########..##########...'] },
  head_r: { at: [33, 9], pivot: [39, 18], rows: ['......#.....', '..########..', '.##########.', '.####ee####.', '.####ee####.', 'O##########O', 'O##########O', '.##########.', '..########..'] },
  head_l: { at: [21, 10], pivot: [26, 18], rows: ['..#######..', '.#########.', '.#ee###ee#.', '.#########.', 'O#########O', 'O##mmmmm##O', '.#########.', '..#######..'] },
  club: { at: [4, 0], pivot: [23, 21], rows: ['....O..O............', '...#######..........', '..#########.........', '.O#########O........', '..#########.........', '.O#########.........', '..#########O........', '..#########.........', '.O########..........', '...#######..........', '....######..........', '.....#####..........', '......#####.........', '.......#####........', '........#####.......', '.........#####......', '..........#####.....', '...........#####....', '............#####...', '.............#####..', '..............######', '...............#####'] } },
  pose: function (a, u, t) { var up = bump(u, 1.15, 1.85, 2.0), dn = bump(u, 1.95, 2.08, 2.8), laugh = u > 2.3 && u < 3.1 ? Math.abs(Math.sin(t * 14)) : 0, look = Math.sin(t * 0.7); a.p.club = { r: Math.sin(t * 1.6) * 3 + 48 * up - 88 * dn }; a.p.head_l = { r: look * 6 + 8 * up - 6 * dn, y: Math.round(-laugh * 2) }; a.p.head_r = { r: -look * 7 + 10 * up - 8 * dn, y: Math.sin(t * 1.6) > 0.6 ? 1 : 0 }; a.lean = 5 * up - 9 * dn; a.x += 3 * up - 6 * dn; a.sy = 1 + 0.03 * up - 0.05 * dn; a.smear = u >= 1.95 && u < 2.25 ? seg(1.95, 2.25, u) : -1; },
  fx: function (f, a, t, C) { swipe(f, a.x - 3, a.y - 17, 24, 30, -105, -200, a.smear, C, 1.5); },
  tick: function (w, a, dt, u, pu, C) { if (pu < 2.08 && u >= 2.08) { wWave(w, a.x - 28, C.pale); wBits(w, a.x - 28, a.y - 2, 12, 110); w.shake = 4.5; flashLight(w, a.x - 28, a.y - 4, 40, C.pale, 0.3); } } };

// Skeleton: both hands on a rune greatsword, point resting on the floor. The runes drip.
(function () {
  var K = THINGS.skeleton; K.size = [32, 34]; K.lights = [[-10, -12, 20, 0.5]];
  K.parts = {
    body: { at: [14, 13], rows: ['.....#.....', '..#######..', '.#mmmmmmm.#', '.....#....#', '..mmmmmmm.#', '.....#....#', '...mmmmm..#', '.....#....#', '.....#....#', '....###...#', '...#####..m', '...##.##...', '...#...#...', '...#...#...', '...#...#...', '...m...m...', '...#...#...', '...#...#...', '...#...#...', '...#...#...', '..###.###..'] },
    jaw: { at: [17, 12], rows: ['m.m.m', '.###.'] },
    head: { at: [16, 5], pivot: [19, 12], rows: ['.#####.', '#######', '#ee#ee#', '#ee#ee#', '###.###', '.#####.', '.m#m#m.'] },
    blade: { at: [5, 13], pivot: [15, 14], rows: ['...#.......', '...#.....##', '...#...###.', '#.####.#...', '#######....', '.#mOm#.....', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '...m.......', '...m.......'] } };
  K.pose = function (a, u, t) { var up = bump(u, 1.25, 1.85, 1.97), dn = bump(u, 1.95, 2.05, 2.7), rat = Math.sin(t * 2.2), chat = (u > 0.4 && u < 1.0) ? ((t * 12) | 0) % 2 : 0; a.p.blade = { r: rat * 1.5 + 118 * up - 10 * dn }; a.p.head = { r: rat * 3 + 8 * up - 9 * dn, y: -chat }; a.p.jaw = { y: dn > 0.4 ? 1 : 0 }; a.x += 3 * up - 6 * dn; a.lean = 5 * up - 8 * dn; a.sy = 1 + 0.03 * up - 0.04 * dn; a.rest = up < 0.05 && dn < 0.05; a.smear = u >= 1.93 && u < 2.2 ? seg(1.93, 2.2, u) : -1; };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 1, a.y - 19, 15, 19, -95, -205, a.smear, C, 1.6); if (a.rest) { var p = wAt(a, 8, 28); drool(f, p[0] - 1, p[1], t, C, 0.1, 4); drool(f, p[0] + 1, p[1] - 6, t, C, 0.55, 3); } };
  K.tick = function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 2.05 && u >= 2.05) { wWave(w, a.x - 12, C.pale, true); flashLight(w, a.x - 12, a.y - 4, 34, C.pale, 0.3); for (var i = 0; i < 5; i++) spawn(w, { kind: 'ray', x: a.x - 12, y: a.y - 2, a: -Math.PI * (0.3 + i * 0.1), len: 7 + r() * 5, vx: 0, vy: 0, life: 0.35, col: C.pale }); wMotes(w, a.x - 12, a.y - 3, 8, C.pale, 14, 30); } if (a.rest) { droolDrop(w, a.x - 9, a.y - 5, w.time, dt, C, 0.1); if (r() < dt * 2) spawn(w, { kind: 'mote', x: a.x - 8 + (r() - 0.5) * 3, y: a.y - 6 - r() * 10, vx: -3, vy: 5, life: 0.7, col: C.pale }); } };
})();

// Ghoul: hunched, ribs showing, a jaw that hangs open on a lit mouth. It drools light.
THINGS.ghoul = { name: 'Ghoul', size: [30, 24], lights: [[-11, -9, 20, 0.55]], parts: {
  body: { at: [8, 4], rows: ['......#..#..#.......', '.....########.......', '...###########......', '..#############.....', '.###############....', '################....', '################....', '.##m#m#m########....', '..#############.....', '...m#m#m######......', '....##########......', '.....########.......', '......#######.......', '.......######.......', '.......##.###.......', '......##...##.......', '......##...##.......', '.....##....##.......', '.....##.....##......', '....###....###......'] },
  jaw: { at: [1, 13], pivot: [8, 13], rows: ['#o#o###', '#######', '.#####.'] },
  head: { at: [1, 7], pivot: [9, 10], rows: ['..#####..', '.#######.', '#e#######', '#########', '#########', '#OoOoO##.'] },
  claw: { at: [9, 11], pivot: [12, 12], rows: ['...##', '..##.', '..##.', '.##..', '.##..', '.#...', '.#...', '##...', '##...', '#....', '###..', '#.#.#', 'O.O.O'] } },
  pose: function (a, u, t) { var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.95, 2.06, 2.6), sw = Math.sin(t * 1.8), snap = bump(u, 2.0, 2.05, 2.25); a.x += 3 * cr - 10 * lg; a.lean = 5 * cr - 9 * lg + sw * 1.5; a.sy = 1 + sw * 0.02; a.gape = Math.max(0, Math.round((1.4 + 0.6 * sw + 2 * cr) * (1 - snap))); a.p.head = { r: sw * 4 + 8 * cr - 10 * lg }; a.p.jaw = { y: a.gape, r: sw * 4 + 8 * cr - 10 * lg }; a.p.claw = { r: sw * 5 - 55 * cr + 70 * lg }; a.smear = u >= 1.95 && u < 2.2 ? seg(1.95, 2.2, u) : -1; },
  fx: function (f, a, t, C) { var p = wAt(a, 2, 13), g = a.gape || 0; if (g > 0) { orect(f, p[0], p[1], 5, g, C.pale, 0.9); orect(f, p[0] + 1, p[1], 3, Math.max(1, g - 1), C.hot, 1.3); drool(f, p[0], p[1] + g + 2, t, C, 0.2, 4); drool(f, p[0] + 3, p[1] + g + 2, t, C, 0.65, 3); } a._lamp = [p[0], p[1] + g + 2]; swipe(f, a.x - 4, a.y - 11, 12, 14, -215, -140, a.smear, C, 1.2); swipe(f, a.x - 4, a.y - 11, 15, 16, -210, -145, a.smear, C, 0.8); },
  tick: function (w, a, dt, u, pu, C) { var p = a._lamp || [a.x - 12, a.y - 8]; if (pu < 2.04 && u >= 2.04) { wMotes(w, a.x - 18, a.y - 9, 7, C.pale, 6, 18); flashLight(w, a.x - 14, a.y - 10, 24, C.pale, 0.25); for (var i = 0; i < 4; i++) spawn(w, { kind: 'goo', x: p[0], y: p[1], vx: -30 - w.rng() * 50, vy: -20 - w.rng() * 40, g: 280, floor: 'stick', life: 1.4, col: C.pale }); } if ((a.gape || 0) > 0) { droolDrop(w, p[0], p[1], w.time, dt, C, 0.2); droolDrop(w, p[0] + 3, p[1], w.time, dt, C, 0.65); } } };

// Bone Lord: a horned lich. Wide and armoured at the top, a robe that thins to nothing, light held in
// both hands that drips. It raises them and bone spikes come up out of the floor.
(function () {
  var TOP = ['..........#.......', '..........##......', '...........##....r', '...........###..rR', '............###rrr', '............######', '............######', '............##ee##', '............##ee##', '.............#####', '.............#m#m#', '..............####', '................##', '..#....#......####', '.###..###...######', '##################', '##################', '.#########..mmmmmm', '..######......####', '...##.......mmmmmo', '..............###O', '............mmmmmo', '..............####', '.............mmmm#', '...............###', '...............###'];
  var TAT = [3, 7, 1, 5, 8, 2, 6, 9, 4, 7, 2, 8, 5, 9, 3, 6, 9, 4, 7, 1, 8, 5, 9, 2, 6, 3, 8, 1, 5, 7, 2, 6, 4, 8, 3, 5];
  var ARM = ['.........###', '.......####.', '.....####...', '....###.....', '...###......', '..###.......', '..##........', '.###........', '.##.........', 'm#m.........', '#.#.........'];
  THINGS.bone_lord = { name: 'Bone Lord', boss: true, size: [64, 58], up: 3, lights: [[0, -40, 34, 0.5], [-24, -28, 18, 0.5], [24, -28, 18, 0.5], [0, -56, 12, 0.5, 'alt']], parts: function () {
    var rows = TOP.map(sym), g = G(36, 38), x, y;
    for (y = 0; y < 38; y++) for (x = 0; x < 36; x++) { var hw = y < 24 ? 8.5 + y * 0.08 : 10.4 - (y - 24) * 0.45; if (Math.abs(x - 17.5) <= hw && y < 27 + TAT[x]) g.set(x, y); }
    for (y = 10; y < 30; y++) if (y % 3 !== 0) { g.set(17, y, '+'); g.set(18, y, '+'); }
    return { robe: { at: [14, 18], rows: g.rows() }, arm_l: { at: [7, 19], pivot: [18, 20], rows: ARM }, arm_r: { at: [45, 19], pivot: [45, 20], rows: flipRows(ARM) }, body: { at: [14, 2], rows: rows } }; },
    pose: function (a, u, t) { var up = bump(u, 1.0, 1.8, 1.95), dn = bump(u, 1.92, 2.05, 2.8), b = Math.sin(t * 1.5); a.y += Math.round(b * 1.6); a.p.arm_l = { r: b * 4 + 62 * up - 22 * dn }; a.p.arm_r = { r: -b * 4 - 62 * up + 22 * dn }; a.lean = -2 * dn; a.cast = up + dn; a.spk = u >= 2.0 && u < 3.1 ? u - 2.0 : -1; },
    fx: function (f, a, t, C) { var c = a.cast || 0, i, j, hl = mApply(partM(a._sp, 'arm_l', a._base, a.p.arm_l.r), 8.5, 30.5), hr = mApply(partM(a._sp, 'arm_r', a._base, a.p.arm_r.r), 55.5, 30.5), H = [[Math.floor(hl[0]), Math.floor(hl[1])], [Math.floor(hr[0]), Math.floor(hr[1])]];
      for (i = 0; i < 2; i++) { var pl = 0.75 + 0.25 * Math.sin(t * 4 + i * 2); odisc(f, H[i][0], H[i][1] + 2, 1.6 + 1.4 * Math.min(1, c), C.hot, 1.3 * pl + 0.6 * c); oset(f, H[i][0], H[i][1] + 2, [1, 1, 1], 1.2); if (c < 0.3) drool(f, H[i][0], H[i][1] + 4, t, C, 0.15 + i * 0.5, 5); }
      var m = wAt(a, 31, 13); if (c < 0.3) drool(f, m[0], m[1], t, C, 0.4, 3); if (c > 0.5) { var e1 = wAt(a, 28, 9), e2 = wAt(a, 33, 9); orect(f, e1[0], e1[1], 2, 2, [1, 1, 1], 1.5 * c); orect(f, e2[0], e2[1], 2, 2, [1, 1, 1], 1.5 * c); }
      for (i = 0; i < 9; i++) { var b = wAt(a, 20 + i * 3, 50 + (i * 5) % 4), yy = b[1] + Math.round(2 + 2 * Math.sin(t * 3 + i * 1.3)); if (Math.sin(t * 2.3 + i * 2.1) > -0.3) oset(f, b[0] + Math.round(Math.sin(t * 2 + i) * 1.5), yy, C.dim, 0.25); }
      if (a.spk >= 0) for (i = 0; i < 5; i++) { var t0 = i * 0.07, rise = clamp((a.spk - t0) / 0.07, 0, 1), fall = clamp((a.spk - 0.6 - t0) / 0.3, 0, 1), hg = Math.round((8 + (i % 2) * 5) * rise * (1 - fall)), sx = Math.round(a.x - 22 - i * 7); for (j = 0; j < hg; j++) { var hwd = j < hg * 0.4 ? 1 : 0; orect(f, sx - hwd, FLOOR - 1 - j, 2 * hwd + 1, 1, W_FILL, 0); oset(f, sx - hwd, FLOOR - 1 - j, C.pale, 0.9 * (1 - fall)); } if (hg > 1) { oset(f, sx, FLOOR - 1 - hg, C.hot, 1.8 * (1 - fall)); oset(f, sx, FLOOR - 2 - hg, C.pale, 1.0 * (1 - fall)); } }
      a._lamp = H[0]; a._lure = H[1]; },
    tick: function (w, a, dt, u, pu, C) { var r = w.rng, L = a._lamp || [a.x - 24, a.y - 26], R = a._lure || [a.x + 24, a.y - 26], i;
      if (pu < 2.0 && u >= 2.0) { w.shake = 5; flashLight(w, a.x - 30, FLOOR - 6, 70, C.pale, 0.4); wWave(w, a.x - 30, C.pale); wRing(w, L[0], L[1], C.pale); wRing(w, R[0], R[1], C.pale); }
      for (i = 0; i < 5; i++) { var ts = 2.0 + i * 0.07; if (pu < ts && u >= ts) { wBits(w, a.x - 22 - i * 7, FLOOR - 2, 3, 70); wMotes(w, a.x - 22 - i * 7, FLOOR - 6, 3, C.pale, 4, 40); } }
      if ((a.cast || 0) < 0.3) { droolDrop(w, L[0], L[1] + 5, w.time, dt, C, 0.15); droolDrop(w, R[0], R[1] + 5, w.time, dt, C, 0.65); } else if (r() < dt * 14) { var hnd = r() < 0.5 ? L : R; spawn(w, { kind: 'mote', x: hnd[0] + (r() - 0.5) * 6, y: hnd[1], vx: (r() - 0.5) * 20, vy: -20 - r() * 20, life: 0.5, col: C.pale }); }
      if (r() < dt * 4) spawn(w, { kind: 'smoke', x: a.x + (r() - 0.5) * 14, y: a.y - 6, vx: 2, vy: 6 + r() * 5, life: 0.9, col: C.pale, p: r() * 6.28 }); if (r() < dt * 2) spawn(w, { kind: 'mote', x: a.x + (r() - 0.5) * 4, y: a.y - 54, vx: 0, vy: -8, life: 0.6, col: C.alt }); } };
})();

// ---- monsters, sixth pass ----------------------------------------------------------------------------
// Skeleton holds the sword upright. Ghoul polished (second arm, twitch). Bone Lord pushed toward a
// classic floating lich. Ogre taller.

(function () {
  var K = THINGS.skeleton; K.size = [32, 38]; K.lights = [[-10, -22, 20, 0.5]];
  K.parts = {
    body: { at: [14, 17], rows: K.parts.body.rows },
    jaw: { at: [17, 16], rows: K.parts.jaw.rows },
    head: { at: [16, 9], pivot: [19, 16], rows: K.parts.head.rows },
    blade: { at: [5, 2], pivot: [15, 18], rows: ['...m.......', '...m.......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '..mOm......', '..m#m......', '.#mOm#.....', '#######....', '#.###.#..##', '...#####.#.', '...#...##..', '...#.......'] } };
  K.pose = function (a, u, t) { var up = bump(u, 1.3, 1.85, 1.97), dn = bump(u, 1.95, 2.05, 2.7), rat = Math.sin(t * 2.2), chat = (u > 0.4 && u < 1.0) ? ((t * 12) | 0) % 2 : 0; a.p.blade = { r: rat * 1.5 + 28 * up - 96 * dn, y: Math.round(-2 * up) }; a.p.head = { r: rat * 3 + 8 * up - 9 * dn, y: -chat }; a.p.jaw = { y: dn > 0.4 ? 1 : 0 }; a.x += 3 * up - 7 * dn; a.lean = 5 * up - 9 * dn; a.sy = 1 + 0.03 * up - 0.04 * dn; a.rest = up < 0.05 && dn < 0.05; a.smear = u >= 1.94 && u < 2.2 ? seg(1.94, 2.2, u) : -1; };
  K.fx = function (f, a, t, C) { swipe(f, a.x - 1, a.y - 19, 13, 18, -80, -178, a.smear, C, 1.6); if (a.rest) { var p = wAt(a, 5, 19); drool(f, p[0], p[1], t, C, 0.1, 4); drool(f, p[0] + 6, p[1], t, C, 0.55, 3); var tip = wAt(a, 8, 1), k = ((t * 0.5) % 1.5) / 0.3; if (k < 1) oset(f, tip[0], tip[1], [1, 1, 1], 2 * Math.sin(k * Math.PI)); } };
  K.tick = function (w, a, dt, u, pu, C) { var r = w.rng; if (pu < 2.05 && u >= 2.05) { wWave(w, a.x - 17, C.pale, true); flashLight(w, a.x - 17, a.y - 4, 34, C.pale, 0.3); for (var i = 0; i < 5; i++) spawn(w, { kind: 'ray', x: a.x - 17, y: a.y - 2, a: -Math.PI * (0.3 + i * 0.1), len: 7 + r() * 5, vx: 0, vy: 0, life: 0.35, col: C.pale }); wMotes(w, a.x - 17, a.y - 3, 8, C.pale, 14, 30); } if (a.rest) { droolDrop(w, a.x - 11, a.y - 15, w.time, dt, C, 0.1); droolDrop(w, a.x - 5, a.y - 15, w.time, dt, C, 0.55); } };
})();

(function () {
  var K = THINGS.ghoul, P = K.parts, pose0 = K.pose, CL = P.claw.rows;
  var body = P.body.rows.slice(); body[0] = '......m..m..m.......';
  K.parts = { claw_back: { at: [13, 11], pivot: [16, 12], rows: CL }, body: { at: P.body.at, rows: body }, jaw: P.jaw, head: { at: P.head.at, pivot: P.head.pivot, rows: ['..#####.#', '.########', '#e#######', '#########', '#########', '#OoOoO##.'] }, claw: P.claw };
  K.pose = function (a, u, t) { pose0(a, u, t); var cr = bump(u, 1.4, 1.9, 2.0), lg = bump(u, 1.99, 2.1, 2.65), sw = Math.sin(t * 1.8), tw = Math.sin(t * 0.9 + 2) > 0.93 ? Math.sin(t * 40) * 7 : 0, scr = Math.sin(t * 0.7) > 0.6 ? Math.sin(t * 11) * 6 : 0; a.p.head.r += tw; a.p.jaw.r += tw; a.p.claw.r += scr * (1 - cr) * (1 - lg); a.p.claw_back = { r: -sw * 5 - 40 * cr + 62 * lg }; a.sy = 1 + sw * 0.035 - 0.05 * cr; a.glare = cr; };
  var fx0 = K.fx; K.fx = function (f, a, t, C) { fx0(f, a, t, C); if (a.glare > 0.3) { var e = mApply(partM(a._sp, 'head', a._base, a.p.head.r), 2.5, 9.5); oset(f, Math.floor(e[0]), Math.floor(e[1]), [1, 1, 1], 1.6 * a.glare); oset(f, Math.floor(e[0]) - 1, Math.floor(e[1]), C.pale, 0.9 * a.glare); } if (a.smear >= 0) swipe(f, a.x, a.y - 11, 12, 13, -205, -135, clamp(a.smear * 0.8, 0, 1), C, 0.7); };
})();

// Bone Lord as a floating lich: long swept horns, spiked shoulders, open ribs on a bare spine, a belted
// skirt in strips, chains from the wrists.
(function () {
  var TOP = ['.....#............', '.....##...........', '......##..........', '......###........r', '.......###......rR', '........####...rrr', '.........#########', '..........########', '...........#######', '...........##eee##', '...........##eee##', '...........#######', '............####+#', '............#m#m#m', '.............#####', '...............###', '.#....#.......####', '.##..###....######', '####.####..#######', '##################', '##################', '.#########..mmmmmm', '..#######.....####', '...###......mmmmmo', '..............###O', '............mmmmmo', '..............####', '.............mmmm#', '...............###', '...............###', '...............###', '............ddrrRR'];
  var TAT = [3, 7, 1, 5, 8, 2, 6, 9, 4, 7, 2, 8, 5, 9, 3, 6, 9, 4, 7, 1, 8, 5, 9, 2, 6, 3, 8, 1, 5, 7, 2, 6, 4, 8, 3, 5];
  var K = THINGS.bone_lord, fx0 = K.fx, ARM = ['.........###', '.......####.', '.....####...', '....###.....', '...###......', '..###.......', '..##........', '.###........', '.##.........', 'm#m.........', '#.#.........'];
  K.size = [64, 58]; K.lights = [[0, -42, 34, 0.5], [-24, -26, 18, 0.5], [24, -26, 18, 0.5], [0, -54, 12, 0.5, 'alt']];
  K.parts = function () {
    var g = G(36, 24), x, y; for (y = 0; y < 24; y++) for (x = 0; x < 36; x++) { var hw = Math.min(11.5, 5.6 + y * 0.42); if (Math.abs(x - 17.5) <= hw && y < 14 + TAT[x] && !(y > 9 && x % 5 === 2)) g.set(x, y); }
    for (y = 1; y < 20; y++) { g.set(17, y, '+'); g.set(18, y, '+'); }
    return { arm_l: { at: [7, 21], pivot: [18, 22], rows: ARM }, arm_r: { at: [45, 21], pivot: [45, 22], rows: flipRows(ARM) }, body: { at: [14, 1], rows: TOP.map(sym).concat(g.rows()) } }; };
  K.fx = function (f, a, t, C) { var c = a.cast || 0, i, j, hl = mApply(partM(a._sp, 'arm_l', a._base, a.p.arm_l.r), 8.5, 32.5), hr = mApply(partM(a._sp, 'arm_r', a._base, a.p.arm_r.r), 55.5, 32.5), H = [[Math.floor(hl[0]), Math.floor(hl[1])], [Math.floor(hr[0]), Math.floor(hr[1])]];
    for (i = 0; i < 2; i++) { var bp = wAt(a, i ? 37 : 26, 32); for (j = 1; j < 12; j++) { var s = j / 12, cx = Math.round(lerp(H[i][0], bp[0], s)), cy = Math.round(lerp(H[i][1], bp[1], s) + Math.sin(s * Math.PI) * (5 - 4 * Math.min(1, c)) + Math.sin(t * 3 + j * 0.6 + i) * 0.6); if (j % 2) oset(f, cx, cy, C.dim, 0.4); }
      var pl = 0.75 + 0.25 * Math.sin(t * 4 + i * 2); odisc(f, H[i][0], H[i][1] + 2, 1.6 + 1.4 * Math.min(1, c), C.hot, 1.3 * pl + 0.6 * c); oset(f, H[i][0], H[i][1] + 2, [1, 1, 1], 1.2); if (c < 0.3) drool(f, H[i][0], H[i][1] + 4, t, C, 0.15 + i * 0.5, 5); }
    var m = wAt(a, 31, 16); if (c < 0.3) drool(f, m[0], m[1], t, C, 0.4, 3); if (c > 0.5) { var e1 = wAt(a, 27, 10), e2 = wAt(a, 34, 10); orect(f, e1[0], e1[1], 3, 2, [1, 1, 1], 1.5 * c); orect(f, e2[0], e2[1], 3, 2, [1, 1, 1], 1.5 * c); }
    for (i = 0; i < 9; i++) { var b = wAt(a, 20 + i * 3, 52 + (i * 5) % 4), yy = b[1] + Math.round(2 + 2 * Math.sin(t * 3 + i * 1.3)); if (Math.sin(t * 2.3 + i * 2.1) > -0.3) oset(f, b[0] + Math.round(Math.sin(t * 2 + i) * 1.5), yy, C.dim, 0.25); }
    if (a.spk >= 0) for (i = 0; i < 5; i++) { var t0 = i * 0.07, rise = clamp((a.spk - t0) / 0.07, 0, 1), fall = clamp((a.spk - 0.6 - t0) / 0.3, 0, 1), hg = Math.round((8 + (i % 2) * 5) * rise * (1 - fall)), sx = Math.round(a.x - 22 - i * 7); for (j = 0; j < hg; j++) { var hwd = j < hg * 0.4 ? 1 : 0; orect(f, sx - hwd, FLOOR - 1 - j, 2 * hwd + 1, 1, W_FILL, 0); oset(f, sx - hwd, FLOOR - 1 - j, C.pale, 0.9 * (1 - fall)); } if (hg > 1) { oset(f, sx, FLOOR - 1 - hg, C.hot, 1.8 * (1 - fall)); oset(f, sx, FLOOR - 2 - hg, C.pale, 1.0 * (1 - fall)); } }
    a._lamp = H[0]; a._lure = H[1]; };
})();

// Ogre: longer in the body and the leg.
(function () {
  var K = THINGS.ogre, R = K.parts.body.rows, mid = '.#########################', leg = '....#######....########...';
  K.parts.body.rows = R.slice(0, 6).concat([mid, mid, mid], R.slice(6, 16), [leg, leg, leg, leg], R.slice(16));
  K.size = [52, 45]; K.lights = [[-6, -34, 26, 0.45], [9, -37, 18, 0.35]];
  K.fx = function (f, a, t, C) { swipe(f, a.x - 3, a.y - 24, 24, 30, -105, -193, a.smear, C, 1.5); };
})();

