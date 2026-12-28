// The eight ordinary attacks, as the roster page draws them: its own code, to port from. It is never run here.
// Read with specs/405-how-the-eight-stand/page.js, whose head says what the names mean. In each scene the hero stands at
// a.x and its target T at T.x; tt is the scene's own time in seconds, ev(t) is true in the frame that passes t, and hitT
// is the blow landing. `node look.js` in .shots/roster_page draws them: style card_<short id>, times 0 to 3.2.

// ---- moves/charm.js:34
    { dur: 3.2,  // the ordinary attack: the snake, like a spring
      pose: function (a, tt, T) { var wu = hold(tt, 1.15, 1.42, 1.5, 1.57), hit = hold(tt, 1.52, 1.6, 1.74, 2.1); a.asp = [-7 * wu + 49 * hit, 1 * wu + 19 * hit]; a.bite = tt > 1.46 && tt < 1.8; a.arm = lerp(a.arm, 52, hold(tt, 1.45, 1.58, 1.75, 2.1)); a.x += 5 * hit - 2 * wu; a.lean = -5 * wu + 7 * hit; kb(T, tt, 1.6, 8); },
      tick: function (w, a, T, tt, dt, ev) { if (ev(1.6)) { hitT(w, T, 9); w.shake = 1.4; } if (ev(1.3)) word(w, a.x + 14, FLOOR - 42, 'SS', { life: 0.35 }); },
      draw: null }
  ];

// ---- moves/shell.js:33
    { dur: 3.2,  // the ordinary attack: the shell goes out on a string of slime and comes back
      pose: function (a, tt, T) { var wu = hold(tt, 0.95, 1.22, 1.24, 1.34), th = hold(tt, 1.26, 1.34, 1.95, 2.2), c = hold(tt, 2.02, 2.08, 2.12, 2.4); a.arm = lerp(a.arm, 34, wu); a.arm = lerp(a.arm, -24, th); a.lean = -8 * wu + 8 * th * (1 - 0.6 * seg(1.6, 1.95, tt)) - 5 * c; a.x += -2 * wu + 3 * th - 2 * c; a.perk = Math.max(wu, th); if (tt >= 1.3 && tt < 2.05) { a.alt = 'shellbare'; a.noshine = true; } kb(T, tt, 1.6, 7); },
      tick: function (w, a, T, tt, dt, ev) { var r = w.rng; if (ev(1.6)) { hitT(w, T, 11); w.shake = 1.6; } if (tt > 1.3 && tt < 2.05 && r() < dt * 26) drip(w, lerp(HX + 14, w.yo || HX + 14, r()), FLOOR - 13 + r() * 3, 0, 0, 'shell'); if (ev(2.05)) for (var i = 0; i < 4; i++) drip(w, HX + 12, FLOOR - 12, 20 - r() * 60, -20 - r() * 30, 'shell'); },
      body: function (f, w, P, tt) { if (tt < 1.3 || tt >= 2.05) return; var u = tt < 1.6 ? easeOut(seg(1.3, 1.6, tt)) : 1 - easeIn(seg(1.66, 2.05, tt)), x = lerp(HX + 9, T0() - 9, u), y = FLOOR - 11 - 2 * Math.sin(u * PI); w.yo = x; w.yoy = y; shellDisc(f, x, y, 6.2, tt * (tt < 1.63 ? 26 : -22)); },
      draw: function (f, w, a, T, tt) { if (tt < 1.3 || tt >= 2.05) return; slime(f, a.x + 8, FLOOR - 15, w.yo - 6, w.yoy, tt < 1.6 ? 1 : 3.5 * (1 - seg(1.66, 1.9, tt)) + 1, tt); } }
  ];

// ---- moves/reap.js:31
    { dur: 3.2,  // the ordinary attack: gone, and there again beside its target
      pose: function (a, tt, T) { var out = hold(tt, 0.8, 1.05, 1.2, 1.42), back = hold(tt, 1.98, 2.22, 2.32, 2.6); a.gone = Math.max(out, back); a.nofog = a.gone > 0.5; if (tt >= 1.12 && tt < 2.27) a.x = T0() - CHOPX; a.stare = tt > 1.05 && tt < 1.4; blow(a, tt, 1.6, 4, -62, 84); kb(T, tt, 1.6, 6); },
      tick: function (w, a, T, tt, dt, ev) { if (ev(1.6)) { hitT(w, T, 14); w.shake = 1.6; } },
      draw: function (f, w, a, T, tt) { var u = seg(0.85, 1.35, tt), v = seg(2.0, 2.5, tt), x; if (u > 0 && u < 1) mistBank(f, lerp(HX, T0() - CHOPX, sstep(0, 1, u)), 18, 13, tt * 2, 1.25 * Math.sin(u * PI), uset); if (v > 0 && v < 1) mistBank(f, lerp(T0() - CHOPX, HX, sstep(0, 1, v)), 18, 13, tt * 2, 1.25 * Math.sin(v * PI), uset); smear2(f, a, 25, ACC.reap, HOTS.reap, -56, 100); } }
  ];

// ---- moves/enf.js:64
    { dur: 3.2,  // the ordinary attack: a flick of the wrists. The puck knows its way home
      pose: function (a, tt, T, w) { var wu = hold(tt, 1.2, 1.42, 1.48, 1.55), g = hold(tt, 1.53, 1.58, 1.74, 2.0); a.busy = tt > 1.1 && tt < 2.45; a.nopuck = a.busy; a.weapon = 34 * wu - 40 * g; a.lean = -4 * wu + 8 * g; a.x += -2 * wu + 4 * g; w.path = [[1.55, HX + 12, FLOOR - 1], [1.68, T0() - 5, FLOOR - 9], [1.92, T0() - 22, FLOOR - 1, 9], [2.4, HX + 12, FLOOR - 1]]; kb(T, tt, 1.68, 5); },
      tick: function (w, a, T, tt, dt, ev) { if (ev(1.55)) chips(w, a.x + 12, FLOOR - 1, 6, 1); if (ev(1.68)) { hitT(w, T, 9); w.shake = 1.3; } if (ev(1.92)) chips(w, T0() - 22, FLOOR - 1, 3, 0); },
      draw: function (f, w, a, T, tt) { mirror(f, HX + 10, T0() + 8, 0.8 * hold(tt, 1.2, 1.4, 2.3, 2.6), tt); if (tt > 1.1 && tt < 2.45) { if (tt < 1.55) puck(f, a.x + 12, FLOOR - 1); else shot(f, w.path, tt); } } }
  ];

// ---- abilities.js:105
    { dur: 3.2,  // the ordinary attack: a little flame hops out of the lantern
      pose: function (a, tt, T) { a.arm = lerp(a.arm, 30, hold(tt, 1.15, 1.3, 1.5, 1.9)) - 26 * hold(tt, 0.85, 1.12, 1.15, 1.25); a.pray = hold(tt, 0.85, 1.2, 1.4, 1.8); a.lean = 5 * hold(tt, 1.15, 1.3, 1.5, 1.9); kb(T, tt, 1.6, 4); },
      tick: function (w, a, T, tt, dt, ev) { if (ev(1.6)) hitT(w, T, 6); },
      draw: function (f, w, a, T, tt) { var u = seg(1.28, 1.6, tt), i, L = a._tip; if (u <= 0 || u >= 1) return; for (i = 0; i < 5; i++) { var v = u - i * 0.05; if (v < 0) break; var x = lerp(HX + 14, T0(), v), y = lerp(FLOOR - 20, FLOOR - 8, v) - 12 * Math.sin(v * PI); if (!i) { odisc(f, x, y, 1.6, ACC.lamp, 1.5); oset(f, x, y, ICE, 2); } else oset(f, x, y - i * 0.5, mul(ACC.lamp, 1 - i * 0.17), 0.9 - i * 0.15); } } }
  ];

// ---- moves/clock.js:38
    { dur: 3.2,  // the ordinary attack: the watch, on the end of its chain
      pose: function (a, tt, T) { var g = hold(tt, 0.95, 1.1, 1.75, 2.05); if (tt > 1.0 && tt < 2.0) { a.alt = 'clockbare'; a.nowatch = true; } a.arm = lerp(a.arm, -24, g) + 60 * hold(tt, 1.48, 1.58, 1.66, 1.95); a.lean = 6 * hold(tt, 1.5, 1.6, 1.7, 2.0); kb(T, tt, 1.6, 6); },
      tick: function (w, a, T, tt, dt, ev) { if (ev(1.6)) { hitT(w, T, 10); w.shake = 1.2; } },
      body: function (f, w, P, tt) { var a = P.clock, h, q, L, x, y; if (tt <= 1.0 || tt >= 2.0) return; h = at(a._wm, 21, 19); if (tt < 1.5) { q = -PI / 2 + (tt - 1.0) * 4 * PI; L = 10 + 4 * seg(1.0, 1.5, tt); x = h[0] + Math.cos(q) * L; y = h[1] - 2 + Math.sin(q) * L * 0.8; } else { q = tt < 1.6 ? easeIn(seg(1.5, 1.6, tt)) : 1 - easeOut(seg(1.62, 2.0, tt)); x = lerp(h[0] + 2, T0() - 4, q); y = lerp(h[1] - 8, FLOOR - 9, q); } watchOut(f, h[0], h[1], x, y); },
      draw: null }
  ];

// ---- moves/druid.js:45
    { dur: 3.8,  // the ordinary attack: one for the enemy, one for a friend
      pose: function (a, tt, T, w) { a.x = 46; T.x += 10; blow(a, tt, 1.0, 5, -120, 64); kb(T, tt, 1.0, 6); if (tt > 1.65 && tt < 3.0) { a.flip = true; var s = a.smear; blow(a, tt, 2.15, -4, -120, 60); a.lean = -(a.lean || 0); } },
      ally: { knight: function (p, tt) { p.x = 17; if (tt >= 2.15 && tt < 2.7) { var k = Math.sin(seg(2.15, 2.7, tt) * PI * 3) * (1 - seg(2.15, 2.7, tt)); p.sy = 1 - 0.22 * k; p.sx = 1 + 0.18 * k; } return p; } },
      tick: function (w, a, T, tt, dt, ev) { var i, r = w.rng; if (ev(1.0)) hitT(w, T, 4); if (ev(2.15)) { mend(w, 17, 6); burst(w, 19, FLOOR - 30, 8, 'druid', 60, 30); for (i = 0; i < 6; i++) leaf(w, 17 + (r() - 0.5) * 14, FLOOR - 31, (r() - 0.5) * 50, -18 - r() * 16); } },
      draw: function (f, w, a, T, tt) { if (!a.flip) smear2(f, a, 24, ACC.druid, HOTS.druid, -70, 100); else if (a.smear >= 0) arcPoints(Math.round(a._shoulder[0]), Math.round(a._shoulder[1]), 21, 24, -100 * clamp(a.smear * 2, 0, 1), 60 - 100 * clamp(a.smear * 1.3 - 0.3, 0, 1), function (X, Y, u, v) { oset(f, X, Y, v > 0.55 ? HOTS.druid : ACC.druid, 1.2); }); var k = w.poses.knight, i, p; wound(f, k, 1 - seg(2.15, 2.25, tt)); if (tt > 2.2 && tt < 3.6) for (i = -1; i <= 1; i++) { p = at(k._hm, 15 + i * 4, 3 + Math.abs(i)); flower(f, p[0], p[1], 6 + (i ? 0 : 3), easeOut(seg(2.2 + Math.abs(i) * 0.1, 2.5, tt)), 0.52 * backOut(seg(2.45, 2.65, tt)), tt + i, seg(3.2, 3.6, tt)); } } }
  ];

// ---- moves/shep.js:40
    { dur: 3.2,  // the ordinary attack: the lamb takes a run at it
      pose: function (a, tt, T) { var u = tt < 1.6 ? easeIn(seg(1.0, 1.6, tt)) : 1 - easeOut(seg(1.72, 2.6, tt)); a.petX = (T0() - 8 - (HX - 11)) * u; a.petY = u > 0 && u < 1 ? -Math.abs(Math.sin(tt * 15)) * 4 : 0; a.petFree = u > 0; a.arm = lerp(a.arm, 30, hold(tt, 0.85, 1.0, 1.4, 1.8)); kb(T, tt, 1.6, 9); },
      tick: function (w, a, T, tt, dt, ev) { if (ev(1.6)) { hitT(w, T, 9); w.shake = 1.4; } if (tt > 1.05 && tt < 1.6 && w.rng() < dt * 14) crumbs(w, a.x - 12 + a.petX, FLOOR - 1, 1, 40); },
      draw: null }
  ];
