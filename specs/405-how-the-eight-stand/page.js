// How the eight stand, as the roster page draws them: its own code, to port from. It is never run here.
// The scene is 320x180 whole pixels, the floor's first row is FLOOR (140), t is seconds, a is the hero as posed: a.x its
// feet, a._base, a._hm, a._wm the transforms of its body, head and weapon; at(m, x, y) is where canvas pixel x, y stands.
// cset draws a pixel as part of the figure (id, colour), oset over everything (colour, how much it glows), bset behind
// the figures, uset over them and unlit; padd adds light. ACC, HOTS and DIMS are a hero's colour, hot and dim, ICE is
// bone, FILL the figure's black. bayer(x, y) is the 4x4 ordered dither, 0 to 1; vnoise(x, y) smooth value noise, 0 to 1;
// wrap(v, n) is v modulo n, never negative; seg(a, b, t) goes 0 to 1 from a to b. spawn/sp0 start a loose piece.

// ---- Druid and Lamplighter (abilities.js:12)
  function moth(f, x, y, flap, col, hot, g) { x = Math.round(x); y = Math.round(y); oset(f, x, y, hot, g); if (flap) { oset(f, x - 1, y - 1, col, g * 0.8); oset(f, x + 1, y - 1, col, g * 0.8); } else { oset(f, x - 1, y, col, g * 0.8); oset(f, x + 1, y, col, g * 0.8); } }
  var IDLE = {
    druid: {
      draw: function (f, w, a, t) { var tips = [[6, 0], [6, 1], [23, 0], [23, 1], [12, 3], [17, 3]]; for (var i = 0; i < 6; i++) { var q = Math.sin(t * 1.4 + i * 1.9); if (q > 0.55) { var p = at(a._hm, tips[i][0], tips[i][1]); oset(f, p[0], p[1], HOTS.druid, 1.1 * q); } } },
      tick: function (w, a, tp, dt) { var r = w.rng; if (r() < dt * 0.9) spawn(w, { kind: 'leaf', x: a.x - 9 + r() * 18, y: a.y - 31 + r() * 5, vx: -3 - r() * 4, vy: 8 + r() * 4, life: 2.4, col: ACC.druid, p: r() * 6.28 }); } },
    lamp: {
      draw: function (f, w, a, t) { var L = a._tip, i, q, g = 0.85 + 0.35 * vnoise(t * 7, 3); padd(f.emit, L[0], L[1], ACC.lamp, 5 * g); padd(f.emit, L[0], L[1] - 1, HOTS.lamp, 4 * g);
        for (i = 0; i < 3 && !a.nomoths; i++) { q = t * (1.5 + i * 0.35) + i * 2.1; moth(f, L[0] + Math.cos(q) * (7 + i * 1.5), L[1] - 1 + Math.sin(q * 1.3) * (5 + i), ((t * 14 + i * 3) | 0) % 2, ACC.lamp, HOTS.lamp, 0.9); }
        for (i = -13; i <= 13; i++) if (bayer(Math.round(L[0]) + i, FLOOR) < (1 - Math.abs(i) / 14) * g) oset(f, L[0] + i, FLOOR - 1, mul(ACC.lamp, 0.55), 0.3); },
      tick: function (w, a, tp, dt) { var r = w.rng; if (r() < dt * 2) spawn(w, { kind: 'mote', x: tp[0] - 1 + r() * 3, y: tp[1] - 4, vx: (r() - 0.5) * 5, vy: -10 - r() * 8, life: 0.8, col: ACC.lamp }); } },
  };

// ---- Shellback: the shell's spiral (abilities3.js:17)
  var COIL = [[6, 6], [5, 7], [4, 6], [4, 5], [5, 4], [6, 4], [7, 4], [8, 5], [8, 6], [8, 7], [7, 8], [6, 9], [5, 9], [4, 9], [3, 8], [2, 7], [2, 6], [2, 5], [2, 4], [3, 3], [4, 2], [5, 2], [6, 2], [7, 2], [8, 2], [9, 3], [10, 4], [10, 5], [10, 6], [10, 7], [10, 8], [9, 9], [8, 10]];

// ---- Shellback: its eyes (abilities3.js:18)
  function onShield(a, x, y) { return at(partM(sp.shell, 'arm', a._base, a.arm || 0, 0, a.head || 0), 15 + x, 14 + y); }
  // an eye on its stalk, from (x0, y0) to (x1, y1), out by k. The bright spot in it is where it looks: left (-1) or right (1)
  function eyeball(f, x, y, id, look, shade) { for (var i = 0; i < 4; i++) cset(f, x + (i & 1), y + (i >> 1), id, shade(i === (look > 0 ? 3 : 2) ? HOTS.shell : ACC.shell)); }
  function stalkEye(f, x0, y0, x1, y1, k, id, look, shade) { var i, v, X, Y; if (k < 0.08) return; for (i = 0; i <= 8; i++) { v = i / 8 * k; X = (1 - v) * (1 - v) * x0 + 2 * v * (1 - v) * x1 + v * v * x1; Y = (1 - v) * (1 - v) * y0 + 2 * v * (1 - v) * (y0 - 1) + v * v * y1; cset(f, X, Y, id, shade(FILL)); } if (k > 0.34) eyeball(f, Math.round(X) - (x1 < x0 ? 1 : 0), Math.round(Y) - 2, id, look, shade); }
  function shut(t, every, at0) { var u = (t + at0) % every; return u < 0.5 ? 1 - 0.8 * Math.sin(u / 0.5 * PI) : 1; }

// ---- Shellback: what moves of itself (abilities3.js:23)
  LAYER.shell = function (f, w, a, t, sp, shade) {
    var e = a.eyes === undefined ? 1 : a.eyes, m = a._hm, id = IDS.shell, i, p, b, q, up = a.perk || 0;
    [[15, 6, 13.4, 1.6, 0, 4.7, 0.6], [20, 6, 21.6, 2.8, 2.2, 5.9, 3.1]].forEach(function (s) { var sx = 1.1 * Math.sin(t * 1.35 + s[4]) + 0.6 * Math.sin(t * 2.7 + s[4] * 3), sy = 0.9 * Math.sin(t * 1.8 + s[4] * 1.7) - 2 * up; b = at(m, s[0], s[1]); q = at(m, s[2] + sx * (1 - 0.7 * up), s[3] + sy); stalkEye(f, b[0], b[1], q[0], q[1], e * shut(t, s[5], s[6]), id, up ? 1 : Math.sin(t * 0.8 + s[4] * 2.3), shade); });
    for (i = 0; i <= 24; i++) { p = at(a._base, i, 30); if (p[1] < FLOOR && f.aid[p[1] * W + p[0]] === id) cset(f, p[0], p[1], id, shade(wrap(i - t * 7, 6) < 1.6 ? ACC.shell : DIMS.shell)); }
  };

// ---- Shellback: its back (abilities3.js:28)
  var BACKLINE = [[14, 7], [13, 8], [13, 9], [14, 12], [13, 13], [13, 15], [12, 17], [12, 19], [11, 22], [10, 24], [9, 26], [7, 27], [5, 28], [3, 29]];

// ---- Shellback: lights and slime (abilities3.js:29)
  IDLE.shell = {
    draw: function (f, w, a, t) { var u = (t % 3.6) / 1.5, i, p, v; if (u < 1 && !a.noshine && a.alt !== 'shellbare') for (i = 0; i < 4; i++) { v = Math.floor((1 - u) * COIL.length) + i; if (v < 0 || v >= COIL.length) continue; p = onShield(a, COIL[v][0], COIL[v][1]); oset(f, p[0], p[1], i ? HOTS.shell : ICE, 1.3 - i * 0.3); }
      u = ((t + 1.9) % 4.1) / 1.1; if (u < 1) for (i = 0; i < 3; i++) { v = Math.floor(u * (BACKLINE.length + 2)) - i; if (v < 0 || v >= BACKLINE.length) continue; p = at(v < 5 ? a._hm : a._base, BACKLINE[v][0], BACKLINE[v][1]); oset(f, p[0], p[1], i ? ACC.shell : HOTS.shell, 0.7 - i * 0.2); }
      if (a.notrail) return; for (i = 0; i < 13; i++) { v = Math.round(a.x) - 15 - i; if (bayer(v, 1) < i / 13) continue; bset(f, v, FLOOR - 1, wrap(v - t * 5, 9) < 1.2 ? HOTS.shell : mul(ACC.shell, 0.6 - 0.03 * i), 0.3); } },
    tick: function (w, a, tp, dt) { var r = w.rng; if (r() < dt * 0.55) sp0(w, { kind: 'goo', x: a.x + 4 + r() * 8, y: a.y - 5, vx: 0, vy: 0, g: 120, floor: 'stick', life: 1.6, col: ACC.shell }); } };

// ---- Reaper: the blade, and the colour of mist (abilities3.js:55)
  var BLADE = [[4, 7], [4, 6], [5, 5], [5, 4], [6, 3], [7, 3], [9, 2], [11, 2], [13, 2], [15, 2], [17, 2]], MIST = mix(ACC.reap, [0.62, 0.74, 1], 0.4);

// ---- Reaper: mist (abilities3.js:57)
  function shines(f, x, y) { if (x < 0 || x >= W || y < 0) return false; var i = y * W + x; return f.aid[i] && Math.max(f.acol[i * 3], f.acol[i * 3 + 1], f.acol[i * 3 + 2]) > 0.7; }
  // a bank of mist on the ground, R to each side of x and h high; g is how thick
  function mistBank(f, x, R, h, t, g, set) { for (var X = Math.round(x - R); X <= x + R; X++) { var e = 1 - Math.pow(Math.abs(X - x) / R, 2.4), y, n, v, q = h * (0.42 + 0.75 * vnoise(X * 0.07 - t * 0.5, 31 + t * 0.2)); for (y = 0; y < q; y++) { n = vnoise(X * 0.09 - t * 0.6, y * 0.26 + t * 0.14) * 0.8 + vnoise(X * 0.23 + t * 0.35, y * 0.42 + 9) * 0.4; v = n * e * g * (1 - y / q); if (v < 0.12 + bayer(X, y) * 0.34 || shines(f, X, FLOOR - 1 - y)) continue; set(f, X, FLOOR - 1 - y, mul(MIST, 0.16 + 0.62 * v), 0.05); } } }
  // takes the figure under id apart: k of it is gone, unevenly, as smoke goes
  function unravel(f, id, k, t) { if (k <= 0) return; for (var i = 0; i < W * H; i++) if (f.aid[i] === id) { var x = i % W, y = (i / W) | 0; if (vnoise(x * 0.3 + t * 1.2, y * 0.24 - t * 2.2) * 0.7 + bayer(x, y) * 0.3 < k * 1.02) f.aid[i] = 0; } }

// ---- Reaper: its hem, and the mist behind it (abilities3.js:62)
  LAYER.reap = function (f, w, a, t, sp, shade) {
    var id = IDS.reap, x, y, u, i, p, x0 = Math.round(a.x) - 20, fy = Math.min(FLOOR, Math.round(a.y)); if (a.alt) return;
    for (y = fy - 10; y < fy; y++) for (x = Math.max(0, x0); x < Math.min(W, x0 + 40); x++) { i = y * W + x; if (f.aid[i] !== id) continue; u = (y - fy + 11) / 11; if (vnoise(x * 0.4 + t * 0.8, y * 0.3 - t * 1.3) < u * u * 1.05) f.aid[i] = 0; }
    if (a.gone) { unravel(f, id, a.gone, t); if (a.gone < 0.98 || a.stare) for (i = 0; i < 2; i++) { p = at(a._hm, 14 + i * 3, 11); cset(f, p[0], p[1], id, ICE); } }
  };
  BACK.reap = function (f, w, a, t) { if (a.nofog) return; mistBank(f, a.x - 1, 22, 12, t, 1.05 * (1 - (a.gone || 0)), bset); };

// ---- Reaper: its scarf frays (abilities3.js:69)
  var FRAY = { reap: 1 };
  function rline(f, h, k, a, x0, y0, x1, y1, c, g) { if (!FRAY[h]) { oline(f, x0, y0, x1, y1, c, g); return; } var n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) || 1, i, X, Y; for (i = 0; i <= n; i++) { X = Math.round(lerp(x0, x1, i / n)); Y = Math.round(lerp(y0, y1, i / n)) + (k > 0.5 ? Math.round((hash2(X, 3) - 0.5) * 3 * k) : 0); if (vnoise(X * 0.5 + tFray * 2, Y * 0.5) * 0.6 + bayer(X, Y) * 0.4 < Math.max((k - 0.2) * 0.9, a.gone || 0)) continue; oset(f, X, Y, c, g); } }
  var tFray = 0;

// ---- Reaper: what it sheds (abilities3.js:72)
  IDLE.reap = {
    draw: function (f, w, a, t) { var g = (t % 3.1) / 0.55, i, j, p, v, u, q; tFray = t; if (a.gone > 0.6) return;
      if (g < 1) for (i = 0; i < 2; i++) { v = Math.floor((1 - g) * BLADE.length) + i; if (v >= BLADE.length) continue; p = at(a._wm, BLADE[v][0], BLADE[v][1]); oset(f, p[0], p[1], i ? HOTS.reap : [1, 1, 1], 1.9 - i); }
      // cold air rolls off the blade
      for (i = 0; i < 5; i++) { u = (t * 0.42 + i * 0.2) % 1; q = BLADE[(i * 2 + 1) % BLADE.length]; p = at(a._wm, q[0], q[1] + 1); for (j = 0; j < 3; j++) { var X = p[0] - 5 * u - j + Math.sin(u * 7 + i) * 1.2, Y = p[1] + 10 * u + j * 0.4; if (bayer(Math.round(X), Math.round(Y)) < u * 1.1 - 0.05) continue; bset(f, X, Y, mul(MIST, 0.5 * (1 - u)), 0.06); } }
      // and mist goes up off its shoulders
      for (i = 0; i < 5; i++) { u = (t * 0.33 + i * 0.2) % 1; for (j = 0; j < 7; j++) { q = u - j * 0.035; if (q < 0) break; X = a.x - 5 + (i % 3) * 5 - 15 * q + 2.6 * Math.sin(q * 8 + i * 2.1); Y = a.y - 13 - (i % 3) * 3 - 12 * q; if (bayer(Math.round(X), Math.round(Y)) < q * 0.9 + j * 0.05) continue; bset(f, X, Y, mul(MIST, 0.62 * (1 - q)), 0.08); } }
      if (!a.nofog) mistBank(f, a.x + 1, 17, 6, t * 1.3 + 40, 0.85 * (1 - (a.gone || 0)), uset); },
    tick: function (w, a, tp, dt) { var r = w.rng; if (!a.gone && r() < dt * 1.3) mote(w, a.x + (r() - 0.5) * 22, a.y - r() * 16, -7 - r() * 6, -5 - r() * 5, 1.4, ACC.reap); } };

// ---- Clockmaker (abilities3.js:96)
  function hand(f, cx, cy, turn, L, g, set) { var q = turn * 6.2832; for (var i = 0; i <= L; i++) set(f, cx + Math.sin(q) * i, cy - Math.cos(q) * i, i > L - 2 ? ICE : HOTS.clock, 0.9 * g); }
  IDLE.clock = {

    draw: function (f, w, a, t) { var p, i, q, s = a.turns === undefined ? Math.floor(t * 2) / 12 : a.turns; if (a.nowatch) return; p = at(a._wm, 23, 12); for (i = 0; i < 4; i++) { q = s * 6.2832; oset(f, p[0] + Math.round(Math.sin(q) * i * 0.9), p[1] - Math.round(Math.cos(q) * i * 0.9), i > 2 ? ICE : HOTS.clock, 0.7); } p = at(a._hm, 17, 9); q = (t + 1.2) % 4.4; if (q < 0.3) { oset(f, p[0], p[1], ICE, 2); oset(f, p[0] - 1, p[1], HOTS.clock, 1); oset(f, p[0] + 1, p[1], HOTS.clock, 1); oset(f, p[0], p[1] - 1, HOTS.clock, 1); oset(f, p[0], p[1] + 1, HOTS.clock, 1); } }, tick: null };

// ---- Shepherd: wool, and when the lamb hops (abilities3.js:107)
  function tuft(w, x, y, n, v) { var r = w.rng; for (var i = 0; i < n; i++) sp0(w, { kind: 'leaf', x: x + (r() - 0.5) * 12, y: y + (r() - 0.5) * 10, vx: (r() - 0.5) * (v || 40), vy: -8 - r() * 22, g: 26, life: 0.8 + r() * 0.8, col: r() < 0.4 ? HOTS.shep : ACC.shep, p: r() * 6.28 }); }
  IDLE.shep = { draw: null, tick: function (w, a, tp, dt) { var t = w.time % 5, r = w.rng; if (a.petFree) return; a.petY = t > 3 && t < 3.7 ? -4 * 5 * ((t - 3) / 0.35 % 1) * (1 - (t - 3) / 0.35 % 1) : 0; if (r() < dt * 0.7) tuft(w, a.x - 12, a.y - 8, 1, 8); } };

// ---- Enforcer: ice, chips and breath (abilities4.js:4)
  var ICEBLUE = mix(ACC.mind, [0.25, 0.55, 0.95], 0.55);
  // what stands on the ice from x0 to x1, upside down in it: half as tall, and it shivers. k is how good the ice is
  function mirror(f, x0, x1, k, t, all) { x0 = Math.max(0, Math.round(x0)); x1 = Math.min(W - 1, Math.round(x1)); var deep = Math.min(H - FLOOR, 15), x, y, i, j, c, g, sx, m;
    for (y = 0; y < deep; y++) for (x = x0; x <= x1; x++) { var e = Math.min(1, (x - x0 + 1) / 6, (x1 - x + 1) / 6) * k * (1 - y / deep); if (bayer(x, y) > e * 1.5) continue; sx = clamp(x + Math.round(Math.sin(y * 1.3 + t * 2.4) * 0.35 * Math.min(3, y)), 0, W - 1); g = null; for (j = 0; j < 2 && !g; j++) { i = (FLOOR - 1 - y * 2 - j) * W + sx; if (i < 0) break; if (f.oa[i]) c = [f.over[i * 3], f.over[i * 3 + 1], f.over[i * 3 + 2]]; else if (f.aid[i]) c = [f.acol[i * 3], f.acol[i * 3 + 1], f.acol[i * 3 + 2]]; else c = null; if (c && (j || Math.max(c[0], c[1], c[2]) > 0.3)) g = c; }
      m = y === 0 ? 0.85 : 0.2 + 0.14 * vnoise(x * 0.12 + 3, y * 0.6); c = mul(ICEBLUE, m * (0.55 + 0.45 * e)); if (g) c = [c[0] * 0.45 + g[0] * 0.6, c[1] * 0.45 + g[1] * 0.6, c[2] * 0.45 + g[2] * 0.6]; if (y === 0 && wrap(x - t * 9, 37) < 2) c = ICE; oset(f, x, FLOOR + y, c, y ? 0.02 : 0.12 * e); } }
  function chips(w, x, y, n, dir) { var r = w.rng; for (var i = 0; i < n; i++) sp0(w, { kind: 'spark', x: x + (r() - 0.5) * 4, y: y, vx: (dir || 0) * (30 + r() * 70) + (r() - 0.5) * 50, vy: -25 - r() * 70, g: 260, life: 0.35 + r() * 0.35, col: ACC.mind, hot: ICE }); }
  function breath(w, a) { var r = w.rng, p = a._hm ? at(a._hm, 20, 11) : [a.x + 6, a.y - 20]; for (var i = 0; i < 5; i++) sp0(w, { kind: 'smoke', x: p[0] + r() * 2, y: p[1] - r() * 2, vx: 7 + r() * 9, vy: -3 - r() * 5, life: 0.7 + r() * 0.6, col: ACC.mind, p: r() * 6.28 }); }

// ---- Enforcer: the puck under its stick (abilities4.js:19)
  function puck(f, x, y, k) { x = Math.round(x); y = Math.round(y); for (var i = -1; i <= 1; i++) { oset(f, x + i, y - 1, ICE, 0.35 * (k || 1)); oset(f, x + i, y, mul(ACC.enf, 0.5), 0.1); } }
  function dangle(t) { return 24 + Math.round(4.5 * Math.sin(t * 5.2) * (0.6 + 0.4 * Math.sin(t * 1.1))); }
  IDLE.enf = {
    draw: function (f, w, a, t) { if (a.noice) return; mirror(f, a.x - 15, a.x + 19, 0.95, t); if (!a.nopuck) puck(f, a.x + dangle(t) - 12, FLOOR - 1); },
    tick: function (w, a, tp, dt) { var t = w.time % 4.1, u = t - dt; if (u < 1 && t >= 1) breath(w, a); if (!a.busy && w.rng() < dt * 5) chips(w, a.x + dangle(w.time) - 12, FLOOR - 1, 1, 0); } };
  BOB.enf = function (t, a) { if (!a.busy) a.weapon = (a.weapon || 0) - 2.6 * Math.sin(t * 5.2); return 0; };

// ---- Charmer: its living scarf (abilities5.js:40)
  function scales(t, k) { return function (s, q, L) { var b = wrap(s - t * 7, 7); return s < 1 ? FILL : b < 2.2 ? (Math.abs(q) > 0.8 && k > 1.2 ? DIMS.charm : ACC.charm) : b < 3 ? DIMS.charm : FILL; }; }
  var ASP = ['.####.', '##E###', '######', '.####.'];
  function aspHead(f, x, y, id, flip, open, t, big) { x = Math.round(x); y = Math.round(y); var i, j, m = flip ? -1 : 1; for (j = 0; j < 4; j++) for (i = 0; i < 6; i++) if (ASP[j][i] !== '.') cset(f, x + m * (i - 2), y - 2 + j + (open && j === 3 ? 1 : 0) - (open && j < 2 ? 1 : 0), id, ASP[j][i] === 'E' ? ICE : FILL); if (open) { cset(f, x + m * 3, y - 1, id, BONE); cset(f, x + m * 3, y + 1, id, BONE); } else { cset(f, x + m * 3, y, id, ACC.charm); cset(f, x + m * 2, y, id, DIMS.charm); } if (!open && t % 2.6 < 0.32) { var k = t % 0.16 < 0.08 ? 1 : 0; uset(f, x + m * 4, y, HOTS.charm, 0.8); uset(f, x + m * 5, y - k, HOTS.charm, 0.8); uset(f, x + m * 5, y + 1 - k, ACC.charm, 0.5); } }
  // from its head at (hx, hy) back over the hood of whoever wears it, down behind it and out into the wind
  function neckline(w, a, hx, hy) { var n = ribbon(w, 'charm'), q = function (x, y) { return mApply(a._base, x, y + (a.head || 0)); }; return [[hx, hy], [hx - 3, hy - 1.6], q(13, 0.5), q(9, 3), q(6, 8), q(5, 13)].concat(n); }
  function aspAt(a, t) { var p = mApply(a._base, 21, 2.5); return [p[0] + 1.3 * Math.sin(t * 1.2) + (a.asp ? a.asp[0] : 0), p[1] + 1.2 * Math.sin(t * 1.9 + 1) + (a.asp ? a.asp[1] : 0)]; }
  LAYER.charm = function (f, w, a, t, sp, shade) { if (a.noasp) return; var h = aspAt(a, t), P = neckline(w, a, h[0], h[1]), sk = scales(t, 1.6); tube(f, P, 1.6, 0.3, IDS.charm, function (s, q, L) { return shade(sk(s, q, L)); }); aspHead(f, h[0], h[1], IDS.charm, a.aspFlip || (!a.asp && t % 7 > 4.6 && t % 7 < 6), a.bite, t); };

// ---- a tube along a line of points (engine.js:2600)
  function tube(f, P, r0, r1, id, skin, len) { var L = len || lengthOf(P), s, q, p, r; for (s = L; s >= 0; s -= 0.5) { p = pointAt(P, s); r = lerp(r0, r1, s / L); for (q = -r; q <= r + 0.01; q += 0.5) { var c = skin(s, q / (r || 1), L); if (c) cset(f, p[0] - p[3] * q, p[1] + p[2] * q, id, c); } } }

// ---- how a chain follows its hero: own chains by fall and sway (engine.js:3418)
var tx = n[i - 1][0] - R.step * (R.dir || 1) * (a0.flip ? -1 : 1), ty = n[i - 1][1] + (R.fall === undefined ? 0.5 : R.fall) + (R.arch || 0) * i / R.n + Math.sin(w.time * 5 - i * 0.8 + R.n) * (0.5 + i * 0.12) * (R.sway || 1), f = 1 - Math.pow(0.0000001, dt * (1 - i * 0.03));

