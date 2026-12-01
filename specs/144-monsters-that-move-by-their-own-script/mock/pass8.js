// ---- seventh pass, revised ---------------------------------------------------------------------------
// Bone Lord: no arms. Two severed skeletal hands circle it, each holding light; they pass behind it and
// in front, rise and spin when it casts, and thrust down to call the spikes.
(function () {
  var K = THINGS.bone_lord, pose0 = K.pose, SPINE = [], y;
  for (y = 27; y <= 52; y++) SPINE.push([31, y]);
  var HAND = ['..#m#..', '.#####.', 'm#####m', '#######', 'm#####m', '#.#.#.#', '#.#.#.#', 'm.m.m.m'], HAND_UP = HAND.slice().reverse();
  amend('bone_lord', function (P) { delete P.p.arm_l; delete P.p.arm_r; P.p.body.rows = P.p.body.rows.map(function (r) { return r.replace(/r/g, 'o').replace(/R/g, 'O').replace(/d/g, 'm'); }); });
  K.lights = [[0, -42, 34, 0.5], [-24, -28, 16, 0.4], [24, -28, 16, 0.4], [0, -54, 12, 0.5]];
  K.pose = function (a, u, t) { pose0(a, u, t); a.up = bump(u, 1.0, 1.8, 1.95); a.dn = bump(u, 1.92, 2.05, 2.8); };
  var tick0 = K.tick; K.tick = function (w) { var n = w.parts.length; tick0.apply(this, arguments); for (var i = w.parts.length - 1; i >= n; i--) { if (w.parts[i].kind === 'halo') w.parts.splice(i, 1); else if (w.parts[i].col === arguments[5].alt) w.parts[i].col = arguments[5].pale; } };
  function px(f, x, y, col, glow, behind) { if (x < 0 || y < 0 || x >= W || y >= H) return; if (behind && f.aid[y * W + x]) return; oset(f, x, y, col, glow); }
  function hand(f, x, y, up, C, k, behind) {
    var rows = up ? HAND_UP : HAND, i, j;
    for (j = 0; j < rows.length; j++) for (i = 0; i < 7; i++) { var ch = rows[j][i]; if (ch === '#') px(f, x - 3 + i, y - 4 + j, W_FILL, 0, behind); else if (ch === 'm') px(f, x - 3 + i, y - 4 + j, C.pale, 0.35, behind); }
    var oy = up ? y : y - 1, r = 1.2 + 0.5 * Math.min(1, k), R = Math.ceil(r);
    for (j = -R; j <= R; j++) for (i = -R; i <= R; i++) if (i * i + j * j <= r * r + 0.3) px(f, x + i, oy + j, C.hot, 0.9 + 0.3 * k, behind);
    px(f, x, oy, [1, 1, 1], 1.0, behind);
  }
  K.fx = function (f, a, t, C, u, w) {
    var c = a.cast || 0, up = a.up || 0, dn = a.dn || 0, i, j, c0 = wAt(a, 31, 28), H2 = [];
    for (i = 0; i < 2; i++) {
      var th = t * 1.7 + i * Math.PI, sgn = i ? 1 : -1, behind = c < 0.2 && Math.sin(th) < 0;
      var x = Math.cos(th) * 26, y = Math.sin(th) * 6 + 2;
      x = lerp(x, sgn * 20 + Math.cos(t * 13 + i * Math.PI) * 5, up); y = lerp(y, -24 + Math.sin(t * 13 + i * Math.PI) * 5, up);
      x = lerp(x, sgn * 6 - 24, dn); y = lerp(y, 6 + sgn * 3, dn);
      x = Math.round(c0[0] + x); y = Math.round(c0[1] + y);
      if (c < 0.3) for (j = 1; j <= 5; j++) { var tb = th - j * 0.13; px(f, Math.round(c0[0] + Math.cos(tb) * 26), Math.round(c0[1] + Math.sin(tb) * 6 + 2), j < 3 ? C.pale : C.dim, 0.5 - j * 0.08, behind); }
      else if (up > 0.3 && dn < 0.3) for (j = 1; j <= 4; j++) { var ta = t * 13 + i * Math.PI - j * 0.5; px(f, Math.round(c0[0] + sgn * 20 + Math.cos(ta) * 5), Math.round(c0[1] - 24 + Math.sin(ta) * 5), C.pale, 0.7 - j * 0.12, false); }
      hand(f, x, y, up > 0.4 && dn < 0.5, C, c, behind);
      if (c < 0.3 && !behind) drool(f, x, y + 4, t, C, 0.15 + i * 0.5, 4);
      H2.push([x, y]);
    }
    var m = wAt(a, 31, 16); if (c < 0.3) drool(f, m[0], m[1], t, C, 0.4, 3);
    if (c > 0.5) { var e1 = wAt(a, 27, 10), e2 = wAt(a, 34, 10); orect(f, e1[0], e1[1], 3, 2, [1, 1, 1], 1.5 * c); orect(f, e2[0], e2[1], 3, 2, [1, 1, 1], 1.5 * c); }
    for (i = 0; i < 9; i++) { var b = wAt(a, 20 + i * 3, 52 + (i * 5) % 4), yy = b[1] + Math.round(2 + 2 * Math.sin(t * 3 + i * 1.3)); if (Math.sin(t * 2.3 + i * 2.1) > -0.3) oset(f, b[0] + Math.round(Math.sin(t * 2 + i) * 1.5), yy, C.dim, 0.25); }
    if (a.spk >= 0) for (i = 0; i < 5; i++) { var t0 = i * 0.07, rise = clamp((a.spk - t0) / 0.07, 0, 1), fall = clamp((a.spk - 0.6 - t0) / 0.3, 0, 1), hg = Math.round((8 + (i % 2) * 5) * rise * (1 - fall)), sx = Math.round(a.x - 22 - i * 7); for (j = 0; j < hg; j++) { var hwd = j < hg * 0.4 ? 1 : 0; orect(f, sx - hwd, FLOOR - 1 - j, 2 * hwd + 1, 1, W_FILL, 0); oset(f, sx - hwd, FLOOR - 1 - j, C.pale, 0.9 * (1 - fall)); } if (hg > 1) { oset(f, sx, FLOOR - 1 - hg, C.hot, 1.8 * (1 - fall)); oset(f, sx, FLOOR - 2 - hg, C.pale, 1.0 * (1 - fall)); } }
    a._lamp = H2[0]; a._lure = H2[1];
    seep(f, a, 'body', SPINE, t, C.pale, C.hot, 0.4, 0.0); var p = wAt(a, 31, 53); ooze(f, w, 'bl', p[0], p[1], C, { max: 3, rate: 0.4, seed: 0.0 });
  };
})();

// Ogre: the same height, two heads and club on a leaner frame: wide shoulders, a narrow waist, thinner legs.
amend('ogre', function (P) {
  function span(l, r) { return new Array(l + 1).join('.') + new Array(r - l + 2).join('#') + new Array(26 - r).join('.'); }
  function two(a, b, c, d) { var s = span(a, b).split(''); for (var x = c; x <= d; x++) s[x] = '#'; return s.join(''); }
  var T = [[4, 24], [2, 24], [1, 24], [1, 24], [2, 23], [3, 23], [4, 22], [5, 21], [5, 21], [5, 20], [5, 20], [5, 20], [5, 20], [5, 20]], rows = T.map(function (s) { return span(s[0], s[1]); }), i;
  rows.push('.....mmmmmmmrRrmmmmmm.....', span(5, 20), span(5, 20));
  for (i = 0; i < 8; i++) rows.push(two(5, 10, 15, 20));
  rows.push(two(4, 10, 14, 20), two(3, 10, 13, 20));
  P.p.body.rows = rows;
  for (var x = 25; x <= 45; x += 2) P.ink('body', x, x > 29 && x < 41 ? 21 : 20, 'm');
  P.ink('body', 35, 22, 'o').ink('body', 35, 27, 'm').line('body', 38, 24, 40, 26, 'm').ink('body', 25, 44, 'm m m m').ink('body', 35, 44, 'm m m m');
});

// Ogre: one fist grips a huge studded club on a long handle, the other a staff planted beside it. The
// staff's crystal drips down the pole; on the wind-up its light streams across into the club's studs.
// The canvas grows by DX, DY to the left and up to make room for the handle; the feet stay where they were.
(function () {
  var K = THINGS.ogre, pose0 = K.pose, DX = 8, DY = 8, STUD = [[11, 1], [15, 2], [7, 3], [12, 4], [17, 5], [9, 6], [14, 7], [18, 9], [12, 9]], POLE = [], y;
  for (y = 6; y <= 19; y++) POLE.push([49 + DX, y + DY]);
  K.size = [52 + DX, 45 + DY]; K.pivot = [26 + DX, 44 + DY];
  amend('ogre', function (P) {
    var g = [], x, yy, row, n;
    for (n in P.p) { P.p[n].at = [P.p[n].at[0] + DX, P.p[n].at[1] + DY]; if (P.p[n].pivot) P.p[n].pivot = [P.p[n].pivot[0] + DX, P.p[n].pivot[1] + DY]; }
    for (yy = 0; yy < 30; yy++) { row = [];
      for (x = 0; x < 32; x++) { var on = false;
        if (yy <= 22) { var cx = 24.5 - (22 - yy) * 0.6, hw = (yy < 12 ? Math.min(7.5, 1.5 + (12 - yy) * 0.75) : 1.5) - (yy < 3 ? (3 - yy) * 1.4 : 0); on = Math.abs(x - cx) <= hw; }
        else { var x0 = 22 + (yy - 23) * 1.2; on = x >= x0 && x < x0 + 5; }
        row.push(on ? (yy === 12 || yy === 14 || yy === 20 || yy === 26 ? 'm' : '#') : '.'); }
      g.push(row.join('')); }
    P.p.body.rows = P.p.body.rows.map(function (r) { return r.replace(/r/g, 'o').replace(/R/g, 'O'); });
    g[23] = g[23].replace(/#####/, 'o#o#o');
    P.p.club = { at: [0, 0], pivot: [23 + DX, 21 + DY], rows: g };
    STUD.forEach(function (c) { P.ink('club', c[0], c[1], 'o'); });
    var st = ['...#..#.', '..#....#', '..#....#', '..#....#', '...#..#.', '....##..'];
    for (yy = 6; yy < 45; yy++) st.push(yy === 9 || yy === 30 ? '...mmmm.' : yy === 19 ? '.##.##..' : yy === 20 ? '######..' : yy === 21 ? '###o#o#.' : yy === 22 ? '.#####..' : '....##..');
    P.p.arm_r = { at: [44 + DX, DY], pivot: [46 + DX, 21 + DY], rows: st };
  });
  K.lights = K.lights.concat([[23, -41, 14, 0.4]]);
  K.pose = function (a, u, t) { pose0(a, u, t); a.up = bump(u, 1.15, 1.85, 2.0); a.dn = bump(u, 1.95, 2.08, 2.8); a.p.arm_r = { r: Math.sin(t * 1.3) * 1.5 - 5 * a.up + 3 * a.dn, y: Math.round(-3 * a.up) }; };
  K.fx = function (f, a, t, C, u, w) {
    swipe(f, a.x - 3, a.y - 24, 30, 40, -105, -193, a.smear, C, 1.5);
    if (bump(u, 1.9, 2.08, 2.8) < 0.2) { var hd = pAt(a, 'head_l', 25 + DX, 18 + DY); ooze(f, w, 'ogr', hd[0], hd[1], C, { max: 5, rate: 0.4, seed: 0.1 }); }
    var up = a.up || 0, dn = a.dn || 0, o = pAt(a, 'arm_r', 49 + DX, 2 + DY), b = pAt(a, 'club', 12, 5), i, pl = 0.8 + 0.2 * Math.sin(t * 5);
    odisc(f, o[0], o[1], 1.2 + 1.2 * up, C.hot, (1.1 + 0.8 * up) * pl); oset(f, o[0], o[1], [1, 1, 1], 1.3); oset(f, o[0] + 1, o[1], [1, 1, 1], 1.3);
    if (up < 0.2 && dn < 0.2) seep(f, a, 'arm_r', POLE, t, C.pale, C.hot, 0.5, 0.3);
    if (up > 0.1 && dn < 0.2) for (i = 0; i < 16; i++) { var s = ((i / 16 + t * 1.6) % 1); if (s > up * 1.2) continue; oset(f, Math.round(lerp(o[0], b[0], s)), Math.round(lerp(o[1], b[1], s) - Math.sin(s * Math.PI) * 8), i % 3 ? C.pale : C.hot, 0.9); }
    var lit = Math.max(up, dn); if (lit > 0.15) STUD.forEach(function (c, j) { if (j / STUD.length > lit * 1.3) return; var p = pAt(a, 'club', c[0], c[1]); oset(f, p[0], p[1], [1, 1, 1], 1.6 * lit); });
  };
  also('ogre', 'tick', function (w, a, dt, u, pu, C) { if (pu < 2.08 && u >= 2.08) { flashLight(w, a.x - 34, a.y - 4, 60, C.hot, 0.35); wMotes(w, a.x - 34, a.y - 5, 12, C.pale, 16, 40); } });
})();
