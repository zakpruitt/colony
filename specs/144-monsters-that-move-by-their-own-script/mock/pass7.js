// ---- monsters, seventh pass --------------------------------------------------------------------------
// No figure is redrawn. Each one gets markings inside its outline, and the light that drools (fifth pass)
// is carried to every monster it suits: it hangs from fangs, blades, lamps and lips, runs down skin as a
// bead, and every strand lets a drop go that cools on the floor.

// Changes a thing's parts without touching its outline. fn(P, frame): P.ink writes only over body pixels,
// P.put writes anywhere inside the part, P.line inks a line. Coordinates are the sprite's, as dump.js prints.
function amend(id, fn) {
  var T = THINGS[id];
  function wrapped(src, fi) {
    return function () {
      var parts = typeof src === 'function' ? src() : src, out = {}, n;
      for (n in parts) out[n] = { at: parts[n].at, pivot: parts[n].pivot, rows: parts[n].rows.slice() };
      var P = {
        p: out,
        ink: function (name, x, y, s) { var pt = out[name], ly = y - pt.at[1]; if (pt.rows[ly] === undefined) return P; for (var i = 0; i < s.length; i++) { var lx = x - pt.at[0] + i; if (s[i] !== ' ' && pt.rows[ly][lx] === '#') pt.rows[ly] = pt.rows[ly].slice(0, lx) + s[i] + pt.rows[ly].slice(lx + 1); } return P; },
        put: function (name, x, y, s) { var pt = out[name], ly = y - pt.at[1]; if (pt.rows[ly] === undefined) return P; for (var i = 0; i < s.length; i++) { var lx = x - pt.at[0] + i; if (s[i] !== ' ' && lx >= 0 && lx < pt.rows[ly].length) pt.rows[ly] = pt.rows[ly].slice(0, lx) + s[i] + pt.rows[ly].slice(lx + 1); } return P; },
        line: function (name, x0, y0, x1, y1, ch) { var k = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1; for (var i = 0; i <= k; i++) P.ink(name, Math.round(x0 + (x1 - x0) * i / k), Math.round(y0 + (y1 - y0) * i / k), ch); return P; }
      };
      fn(P, fi); return out;
    };
  }
  if (T.frames) T.frames = T.frames.map(wrapped); else T.parts = wrapped(T.parts, 0);
}
function also(id, key, fn) { var T = THINGS[id], old = T[key]; T[key] = function () { if (old) old.apply(this, arguments); fn.apply(this, arguments); }; }
// A sprite pixel of a part, on screen, with the part's own swing applied.
function pAt(a, part, x, y) { var tr = a.p[part], m = tr ? partM(a._sp, part, a._base, tr.r || 0, tr.x || 0, tr.y || 0) : a._base, p = mApply(m, x + 0.5, y + 0.5); return [Math.floor(p[0]), Math.floor(p[1])]; }

// The drop at the end of every strand. A strand is drawn each frame and remembers where it ends; the
// scene's tick lets a drop go when the strand's cycle wraps, if the strand was drawn just now.
function oozeMark(w, key, x, y, rate, seed, col) { (w.oz || (w.oz = {}))[key] = { x: x, y: y, rate: rate, seed: seed, col: col, at: w.time }; }
function oozeTick(w, dt) {
  var o = w.oz, k; if (!o) return;
  for (k in o) { var e = o[k]; if (w.time - e.at > 0.12) continue; var now = (w.time * e.rate + e.seed) % 1, was = ((w.time - dt) * e.rate + e.seed) % 1; if (was > now && e.y < FLOOR) spawn(w, { kind: 'goo', x: e.x, y: e.y, vx: 0, vy: 10, g: 220, floor: 'stick', life: 1.6, col: e.col }); }
}
Object.keys(STYLES).forEach(function (k) { var S = STYLES[k]; if (S.name !== 'scene' || S.oozes) return; var tick0 = S.tick; S.oozes = true; S.tick = function (w, P, dt) { tick0(w, P, dt); oozeTick(w, dt); }; });
// A strand of light hanging from (x, y): it stretches, thins, and lets go.
function ooze(f, w, key, x, y, C, o) {
  o = o || {}; var rate = o.rate || 0.6, seed = o.seed || 0, max = o.max || 4, col = o.col || C.pale, hot = o.hot || C.hot, k = (w.time * rate + seed) % 1, len = 1 + Math.floor(k * max), j;
  for (j = 0; j < len && y + j < FLOOR; j++) { if (k > 0.7 && j > 0 && j < len - 2 && (j % 2)) continue; oset(f, x, y + j, j === len - 1 ? hot : col, j === len - 1 ? 1.3 : 0.6); }
  oozeMark(w, key, x, y + len, rate, seed, col);
}
// A bead of light that runs down the outline of a part, from row y0 to row y1, and drips off the end.
function skinRows(sp, part) { var c = sp.skin || (sp.skin = {}); if (c[part]) return c[part]; var px = sp.parts[part].px, out = [], x, y; for (y = 0; y < sp.h; y++) { var l = -1, r = -1; for (x = 0; x < sp.w; x++) if (px[y * sp.w + x] >= 0) { if (l < 0) l = x; r = x; } if (l >= 0) out.push([y, l, r]); } return (c[part] = out); }
function bead(f, w, a, key, part, side, C, o) {
  var rows = skinRows(a._sp, part), i0 = 0, i1 = rows.length - 1, i;
  while (i0 < i1 && rows[i0][0] < o.y0) i0++; while (i1 > i0 && rows[i1][0] > o.y1) i1--;
  var k = (w.time * o.rate + o.seed) % 1, n = i1 - i0 + 1, at = i0 + Math.min(n - 1, Math.floor(k * n));
  for (i = Math.max(i0, at - 1); i <= at; i++) { var r = rows[i], p = pAt(a, part, side < 0 ? r[1] : r[2], r[0]); oset(f, p[0], p[1], i === at ? C.hot : C.dim, i === at ? 1.1 : 0.3); }
  var e = rows[i1], q = pAt(a, part, side < 0 ? e[1] : e[2], e[0]); oozeMark(w, key, q[0], q[1], o.rate, o.seed, C.pale);
}
// A bead that runs along a path of sprite pixels (a crack, a spine), leaving a short tail.
function seep(f, a, part, path, t, col, hot, rate, seed) { var k = (t * rate + seed) % 1, at = Math.min(path.length - 1, Math.floor(k * path.length)); for (var i = Math.max(0, at - 1); i <= at; i++) { var p = pAt(a, part, path[i][0], path[i][1]); oset(f, p[0], p[1], i === at ? hot : col, i === at ? 1.2 : 0.6); } }

// ---- Mossy Hollow ------------------------------------------------------------------------------------
// Slime: a small mouth, bubbles in the jelly, and beads of its own light sliding down its skin.
amend('slime', function (P) { P.ink('body', 8, 12, 'm').ink('body', 8, 19, 'mm').ink('body', 14, 13, '+').ink('body', 17, 15, '+').ink('body', 12, 22, '+'); });
also('slime', 'fx', function (f, a, t, C, u, w) {
  bead(f, w, a, 'slR', 'body', 1, C, { y0: 11, y1: 23, rate: 0.42, seed: 0.1 });
  bead(f, w, a, 'slL', 'body', -1, C, { y0: 13, y1: 23, rate: 0.31, seed: 0.62 });
});

// Cave bat: finger bones in the wings, lit ears, and a strand from one fang while it hovers.
amend('cave_bat', function (P, fi) {
  var B = [[[23, 9, 30, 4], [24, 9, 33, 7]], [[23, 8, 33, 7], [24, 9, 31, 10]], [[23, 9, 33, 12], [23, 8, 29, 8]]][fi];
  B.forEach(function (b) { P.line('wing', b[0], b[1], b[2], b[3], 'm'); P.line('wing_back', 35 - b[0], b[1], 35 - b[2], b[3], 'm'); });
  P.ink('body', 15, 6, 'm').ink('body', 20, 6, 'm').ink('body', 17, 12, 'mm');
});
also('cave_bat', 'fx', function (f, a, t, C, u, w) { if (bump(u, 1.2, 2.0, 2.7) < 0.15) { var p = wAt(a, 16, 13); ooze(f, w, 'bat', p[0], p[1], C, { max: 3, rate: 0.5, seed: 0.2 }); } });

// Spider: lit knees so the legs read, two more eyes, chevrons on the abdomen, venom from the fangs.
amend('spider', function (P, fi) {
  var K = fi ? [[8, 7], [7, 10]] : [[6, 4], [4, 8]];
  K.forEach(function (k) { P.put('body', k[0], k[1], 'o'); P.put('body', 29 - k[0], k[1], 'o'); });
  P.put('body', 14, 10, 'e').put('body', 15, 10, 'e').ink('body', 11, 7, 'm').ink('body', 18, 7, 'm').ink('body', 12, 2, '+').ink('body', 17, 2, '+');
});
also('spider', 'fx', function (f, a, t, C, u, w) { if (bump(u, 1.2, 2.0, 2.9) < 0.15) { var p = wAt(a, 14, 15); ooze(f, w, 'spi', p[0], p[1], C, { max: 3, rate: 0.45, seed: 0.5 }); } });

// Goblin: a tooth necklace, a lit buckle, ankle wraps, a back to the blade, and the blade drips.
amend('goblin', function (P) {
  P.ink('body', 14, 17, 'm m m').put('body', 16, 20, 'o').ink('body', 13, 24, 'm').ink('body', 18, 24, 'm');
  P.ink('head', 10, 9, 'm').ink('head', 19, 9, 'm');
  P.put('arm', 5, 15, 'm').put('arm', 6, 16, 'm');
});
also('goblin', 'fx', function (f, a, t, C, u, w) { if (bump(u, 1.45, 1.95, 2.5) < 0.15) { var p = pAt(a, 'arm', 5, 18); ooze(f, w, 'gob', p[0], p[1], C, { max: 4, rate: 0.55, seed: 0.3 }); } });

// Slime King: what it has swallowed, sunk and dim (a skull, a sword, coins); jewels in the crown; motes
// that circle the core; beads down both flanks.
amend('slime_king', function (P) {
  P.ink('body', 11, 35, 'mmm').ink('body', 10, 36, 'm+++m').ink('body', 10, 37, '+#+#+').ink('body', 10, 38, '+++++').ink('body', 11, 39, '+ +');
  P.line('body', 16, 43, 24, 39, '+').ink('body', 17, 41, '+').ink('body', 19, 43, '+');
  P.ink('body', 26, 43, 'd').ink('body', 29, 42, 'd').ink('body', 28, 44, 'r');
  P.ink('body', 15, 21, 'm').ink('body', 14, 22, 'm').ink('body', 37, 22, '+').ink('body', 40, 27, '+').ink('body', 24, 27, '+');
  P.put('crown', 23, 14, 'O').put('crown', 20, 14, 'd').put('crown', 26, 14, 'd');
});
also('slime_king', 'fx', function (f, a, t, C, u, w) {
  for (var i = 0; i < 3; i++) { var an = t * 1.3 + i * 2.094, p = wAt(a, Math.round(33 + Math.cos(an) * 8), Math.round(35 + Math.sin(an) * 6)); oset(f, p[0], p[1], C.dim, 0.5); }
  bead(f, w, a, 'skR', 'body', 1, C, { y0: 19, y1: 45, rate: 0.26, seed: 0.0 });
  bead(f, w, a, 'skR2', 'body', 1, C, { y0: 24, y1: 45, rate: 0.19, seed: 0.55 });
  bead(f, w, a, 'skL', 'body', -1, C, { y0: 20, y1: 45, rate: 0.22, seed: 0.35 });
});

// ---- The Claypits ------------------------------------------------------------------------------------
// Mud golem: a cracked grin, cracks in the limbs, pebbles on the shoulder. Light runs down the chest
// crack and hangs between its legs before it falls.
amend('mud_golem', function (P) {
  P.ink('head', 11, 7, 'mmm').line('arm', 6, 11, 7, 15, 'm');
  P.ink('body', 13, 25, 'm').ink('body', 14, 26, 'm').ink('body', 22, 24, 'm').ink('body', 21, 26, 'm');
  P.ink('body', 24, 9, 'm').ink('body', 27, 10, 'm').ink('body', 29, 13, 'm').ink('body', 30, 16, 'm').ink('body', 28, 24, 'm').ink('body', 30, 25, 'm');
});
(function () {
  var CRACK = [[15, 12], [16, 13], [17, 14], [18, 15], [17, 16], [17, 17], [16, 18], [17, 19], [18, 20], [19, 21], [18, 22]];
  also('mud_golem', 'fx', function (f, a, t, C, u, w) { seep(f, a, 'body', CRACK, t, C.pale, [1, 1, 1], 0.5, 0.5); var p = wAt(a, 18, 23); ooze(f, w, 'mud', p[0], p[1], C, { max: 6, rate: 0.5, seed: 0.0 }); });
})();

// Clay hound: ears, a collar with a tag, toes and flank marks. It already drools.
amend('clay_hound', function (P, fi) {
  var h = P.p.head.at, b = P.p.body.at;
  P.ink('head', h[0] + 2, h[1] + 1, 'm').ink('head', h[0] + 9, h[1] + 1, 'm').ink('head', h[0] + 6, h[1] + 9, 'mmmmmm').put('head', h[0] + 7, h[1] + 9, 'o');
  if (fi === 0) P.ink('body', b[0] + 1, b[1] + 9, 'm m').ink('body', b[0] + 12, b[1] + 6, 'm').ink('body', b[0] + 13, b[1] + 8, 'm');
});

// Ogre: a bone necklace, a navel and a scar, toenails, a brow and a grin on the one-eyed head, teeth in
// the other, bands on the club. The slack head drools down its chest.
amend('ogre', function (P) {
  for (var x = 25; x <= 45; x += 2) P.ink('body', x, x > 29 && x < 41 ? 21 : 20, 'm');
  P.ink('body', 35, 22, 'o').ink('body', 35, 27, 'm').line('body', 40, 24, 43, 27, 'm').ink('body', 24, 44, 'm m m').ink('body', 35, 44, 'm m m');
  P.ink('head_r', 37, 11, 'mmmm').ink('head_r', 36, 16, 'm m m m');
  P.put('head_l', 24, 15, 'O').put('head_l', 28, 15, 'O');
  P.ink('club', 14, 16, 'mmmmm').ink('club', 16, 18, 'mmmmm').ink('club', 9, 3, 'o').ink('club', 12, 5, 'o').ink('club', 9, 7, 'o');
});
also('ogre', 'fx', function (f, a, t, C, u, w) { if (bump(u, 1.9, 2.08, 2.8) < 0.2) { var p = pAt(a, 'head_l', 25, 18); ooze(f, w, 'ogr', p[0], p[1], C, { max: 5, rate: 0.4, seed: 0.1 }); } });

// Clay Colossus: a maker's mark over the kiln, jambs on its mouth, brick courses on the legs, rivets by
// the eye slit. The kiln runs over: molten light trickles down one leg and hangs from the other lip.
amend('clay_colossus', function (P) {
  var y;
  P.ink('body', 27, 13, 'd d').ink('body', 28, 14, 'd').ink('body', 27, 15, 'd d');
  for (y = 22; y <= 27; y += 2) P.ink('body', 21, y, 'd').ink('body', 35, y, 'd');
  P.ink('body', 18, 42, 'dd dd dd').ink('body', 30, 42, 'dd dd dd').ink('body', 19, 39, 'd dd d').ink('body', 31, 39, 'd dd d');
  P.ink('head', 21, 6, 'm').ink('head', 34, 6, 'm');
});
(function () {
  var RUN = []; for (var y = 29; y <= 47; y++) RUN.push([22, y]);
  also('clay_colossus', 'fx', function (f, a, t, C, u, w) {
    var dim = mul(C.alt, 0.7), i, p;
    for (i = 0; i < RUN.length; i++) if ((i + ((t * 6) | 0)) % 3) { p = wAt(a, RUN[i][0], RUN[i][1]); oset(f, p[0], p[1], dim, 0.4); }
    seep(f, a, 'body', RUN, t, C.alt, C.altHot, 0.45, 0.0); seep(f, a, 'body', RUN, t, C.alt, C.altHot, 0.45, 0.5);
    p = wAt(a, 22, 47); oozeMark(w, 'colA', p[0] - 1, p[1], 0.45, 0.0, C.alt); oozeMark(w, 'colB', p[0] + 1, p[1], 0.45, 0.5, C.alt);
    p = wAt(a, 34, 29); ooze(f, w, 'colC', p[0], p[1], C, { max: 5, rate: 0.35, seed: 0.3, col: C.alt, hot: C.altHot });
  });
})();

// ---- Old Crypt ---------------------------------------------------------------------------------------
// Skeleton: a cracked skull, a rag at its neck that streams behind it, and eyes that smoke.
amend('skeleton', function (P) { P.ink('head', 20, 9, 'm').ink('head', 21, 10, 'm').ink('body', 19, 27, 'm'); });
also('skeleton', 'fx', function (f, a, t, C) {
  for (var i = 0; i < 10; i++) { var p = wAt(a, 22 + i, Math.round(17 + i * 0.35 + Math.sin(t * 5 - i * 0.8) * (i / 3))); oset(f, p[0], p[1], W_FILL, 0); oset(f, p[0], p[1] + 1, W_FILL, 0); if (i < 4) oset(f, p[0], p[1] + 2, W_FILL, 0); if (i === 9) { oset(f, p[0], p[1] - 1, C.dim, 0.15); oset(f, p[0], p[1] + 2, C.dim, 0.15); } }
});
also('skeleton', 'tick', function (w, a, dt, u, pu, C) { if (w.rng() < dt * 5) spawn(w, { kind: 'smoke', x: a.x + (w.rng() < 0.5 ? 1.5 : 4.5), y: a.y - 28, vx: 3, vy: -9 - w.rng() * 5, life: 0.6, col: C.pale, p: w.rng() * 6.28 }); });

// Ghoul: a manacle on the long arm with a few links of chain, a rag at the waist, scars on the hump.
amend('ghoul', function (P) { P.ink('claw', 9, 19, 'mm').ink('body', 15, 17, 'm m m').ink('body', 21, 7, 'm').ink('body', 22, 8, 'm').ink('body', 24, 10, 'm'); });
also('ghoul', 'fx', function (f, a, t, C) { for (var j = 0; j < 4; j++) { var p = pAt(a, 'claw', 8, 20); if (j % 2 === 0) oset(f, p[0] + Math.round(Math.sin(t * 3.2 + j * 0.5) * j * 0.5), p[1] + j, C.dim, 0.3); } });

// Wraith: folds in the robe, a cord at the waist. The lamp leaks.
amend('wraith', function (P) {
  var y;
  for (y = 12; y <= 20; y++) { if (y % 4) P.ink('body', 12, y, '+'); if (y % 4 !== 2) P.ink('body', 16, y + 1, '+'); }
  P.ink('body', 10, 14, 'm m m m m').ink('body', 17, 15, 'm').ink('body', 17, 16, 'm');
});
also('wraith', 'fx', function (f, a, t, C, u, w) { var p = a._lamp, g = a.glow || 0; if (p && g < 0.5) ooze(f, w, 'wra', p[0], p[1] + 3, C, { max: 5, rate: 0.45, seed: 0.2 }); });

// Bone Lord: ridges on the horns, studs on the pauldrons, two reliquaries on the belt, runes down the
// robe. Light leaks from the heart, runs down the spine and drips off the hem.
amend('bone_lord', function (P) {
  [[21, 4], [23, 6]].forEach(function (h) { P.ink('body', h[0], h[1], 'm').ink('body', 63 - h[0], h[1], 'm'); });
  [16, 19, 22].forEach(function (x) { P.ink('body', x, 20, 'm').ink('body', 63 - x, 20, 'm'); });
  [26, 36].forEach(function (x) { P.ink('body', x, 34, 'mm').ink('body', x, 35, 'mm'); });
  [[25, 39], [24, 43], [38, 40], [39, 44], [28, 47], [35, 46]].forEach(function (p) { P.ink('body', p[0], p[1], 'm'); });
});
(function () {
  var SPINE = []; for (var y = 27; y <= 52; y++) SPINE.push([31, y]);
  also('bone_lord', 'fx', function (f, a, t, C, u, w) { seep(f, a, 'body', SPINE, t, C.pale, C.hot, 0.4, 0.0); var p = wAt(a, 31, 53); ooze(f, w, 'bl', p[0], p[1], C, { max: 3, rate: 0.4, seed: 0.0 }); });
})();

// ---- Ember Deep --------------------------------------------------------------------------------------
// Fire imp: rings on the horns, a scowl, a coal in its belly, veins in the wings, claws. It drools embers.
amend('fire_imp', function (P, fi) {
  P.ink('head', 10, 6, 'd').ink('head', 19, 6, 'd').ink('head', 12, 9, 'd').ink('head', 17, 9, 'd');
  P.ink('body', 14, 15, 'dd').ink('body', 14, 16, 'rd').ink('body', 12, 21, 'd').ink('body', 16, 21, 'd');
  var v = fi ? [19, 13, 26, 15] : [19, 14, 25, 12];
  P.line('wing', v[0], v[1], v[2], v[3], 'd').line('wing_back', 29 - v[0], v[1], 29 - v[2], v[3], 'd');
});
also('fire_imp', 'fx', function (f, a, t, C, u, w) { if ((a.puff || 0) < 0.3) { var p = pAt(a, 'head', 13, 14); ooze(f, w, 'imp', p[0], p[1], C, { max: 4, rate: 0.5, seed: 0.4, col: C.alt, hot: C.altHot }); } });

// Crystal beetle: shards along its back that twinkle in turn, a rim and seams on the shell, lit knees,
// two light spots low on the flank, a mandible.
amend('crystal_beetle', function (P) {
  P.ink('body', 16, 8, 'o').put('body', 16, 7, 'O').put('body', 19, 6, 'O').put('body', 22, 6, 'O').put('body', 22, 5, 'O').ink('body', 25, 7, 'o').put('body', 26, 6, 'O');
  P.ink('body', 17, 8, 'm').ink('body', 20, 8, 'm').ink('body', 23, 8, 'm').ink('body', 28, 9, 'm').ink('body', 29, 10, 'm');
  P.line('body', 24, 10, 26, 15, 'm').ink('body', 14, 11, 'm').ink('body', 14, 12, 'm');
  [9, 12, 19, 22, 27, 30].forEach(function (x) { P.ink('body', x, 16, 'm'); });
  P.ink('body', 21, 13, 'o').ink('body', 28, 13, 'o').put('body', 6, 14, '#').put('body', 5, 15, '#');
});
also('crystal_beetle', 'fx', function (f, a, t, C) {
  var TIP = [[16, 7], [19, 6], [22, 5], [26, 6]];
  for (var i = 0; i < TIP.length; i++) { var q = ((t * 0.9 + i * 0.3) % 1.8) / 0.3, on = a.flare > 0.4; if (q < 1 || on) { var p = wAt(a, TIP[i][0], TIP[i][1]); oset(f, p[0], p[1], [1, 1, 1], 1.8 * (on ? 1 : Math.sin(q * Math.PI))); } }
});

// Deep horror: suckers down the tentacles, veins around the eye. It drools from under the mouth and two
// tentacles drip.
amend('deep_horror', function (P) {
  ['t1', 't2', 't3', 't4'].forEach(function (n) { var at = P.p[n].at; [[1, 2], [0, 5], [1, 7], [2, 9], [1, 11]].forEach(function (s) { P.ink(n, at[0] + s[0], at[1] + s[1], 'm'); }); });
  P.line('body', 20, 12, 23, 10, '+').line('body', 16, 17, 18, 19, '+').line('body', 11, 15, 9, 17, '+').line('body', 22, 16, 25, 17, '+');
});
also('deep_horror', 'fx', function (f, a, t, C, u, w) {
  var p; if ((a.open || 0) < 0.4) { p = wAt(a, 17, 25); ooze(f, w, 'dhM', p[0], p[1], C, { max: 5, rate: 0.4, seed: 0.0 }); }
  p = pAt(a, 't1', 8, 34); ooze(f, w, 'dh1', p[0], p[1], C, { max: 2, rate: 0.7, seed: 0.3 });
  p = pAt(a, 't4', 26, 34); ooze(f, w, 'dh4', p[0], p[1], C, { max: 2, rate: 0.55, seed: 0.8 });
});

// Deep Maw: rays in the fins and tail, gill slits, a scar, a row of light spots along its flank. Strands
// of light hang between its teeth while the mouth is open; the lure and the lower lip drip.
amend('deep_maw', function (P) {
  var y;
  [36, 42, 48].forEach(function (x) { for (y = 1; y <= 4; y++) P.ink('fin', x, y, 'm'); });
  [47, 49, 51].forEach(function (x, i) { for (y = 19; y <= 23; y++) P.ink('body', x, y + i, 'm'); });
  [[46, 34], [50, 32], [53, 29], [55, 25]].forEach(function (p) { P.ink('body', p[0], p[1], 'o'); });
  [[38, 43], [43, 44], [48, 43]].forEach(function (p) { P.ink('body', p[0], p[1], 'm'); });
  P.line('body', 49, 11, 53, 15, 'm').line('tail', 54, 19, 60, 15, 'm').line('tail', 54, 21, 60, 25, 'm');
});
also('deep_maw', 'fx', function (f, a, t, C, u, w) {
  var sl = [0.26, 0.42, 0.6][a.frame | 0], i, y, p;
  if ((a.frame | 0) >= 1 && (a.snap || 0) < 0.1) for (i = 0; i < 3; i++) {
    var x = 22 + i * 6, open = (44 - x) * sl + 0.5, y0 = Math.round(27 - open + 4), y1 = Math.round(27 + open - 4); if (y1 - y0 < 4) continue;
    for (y = y0; y <= y1; y++) if ((y + i) % 2 === 0) { p = wAt(a, x, y); oset(f, p[0], p[1], C.dim, 0.3); }
    p = wAt(a, x, Math.round(lerp(y0, y1, (t * 0.5 + i * 0.37) % 1))); oset(f, p[0], p[1], C.pale, 0.9);
  }
  var L = a._lure; if (L) ooze(f, w, 'mawL', Math.round(L[0]), Math.round(L[1]) + 5, C, { max: 4, rate: 0.45, seed: 0.1 });
  var rows = skinRows(a._sp, 'body'), best = null; for (i = 0; i < rows.length; i++) if (rows[i][0] > 30 && rows[i][0] < 46 && (!best || rows[i][1] < best[1])) best = rows[i];
  if (best && (a.snap || 0) < 0.1) { p = wAt(a, best[1], best[0] + 1); ooze(f, w, 'mawJ', p[0], p[1], C, { max: 5, rate: 0.35, seed: 0.6 }); }
});
