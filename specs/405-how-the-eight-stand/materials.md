# The eight materials, as the roster page computes them

Read with `specs/133-moving-materials/materials.md`, which says how a material is laid on a figure and what `x`, `y`, `t`,
`hash2`, `vnoise`, `wrap` and `tone(c, to, k)` are. The same rules hold: whole world pixels, lit pixels only, near-white
left alone. The eyes take it.

- **shellback, horn**: `s = wrap(0.8x + 0.5y - 6t, 19)`: s < 1.8 tone (1,1,.86) .85, s < 5 tone (1,.86,.4) .6, s > 13 tone
  (1,.4,.06) .6. Broad bands of light turn round the shell.
- **charmer, scales** (the page left its colour still; this is new): rows two pixels high, every other one shifted by two:
  `e = wrap(x + 2 (floor(y / 2) mod 2), 4) < 1`; `s = wrap(0.6x + y - 9t, 23)`: s < 2 tone (1,1,.78) .8; else e tone
  (.42,.6,.04) .65. A slow shine slides over them.
- **reaper, moonlight**: `n = vnoise(0.09x + 0.35t, 0.16y + 7)`: n > 0.68 and the pixel's brightest channel above 0.66 tone
  (.95,.97,1) .85, n > 0.55 tone (.72,.78,1) .6, n < 0.34 tone (.3,.34,1) .7. Thin cloud goes slowly over it.
- **enforcer, ice**: `s = wrap(0.7x + y - 11t, 31)`, `n = vnoise(0.16x, 0.2y + 3)`: s < 2.2 tone white .95, s < 5 tone
  (.8,.95,1) .7, n < 0.36 tone (.42,.74,1) .6. A hard shine slides over it, blue in the depths. Its colour `dcf1ff` is near
  white itself (darkest channel 0.86 of the brightest): the near-white rule must let it through, for this kind alone.
- **lamplighter, wisp fire**: `g = 0.5 vnoise(7t, 3) + vnoise(0.3x + 9, 0.34y + 4.2t)`: g > 0.92 tone (.94,1,1) .85, g > 0.72
  as it is, g < 0.5 tone (.04,.5,.78) .75, else tone (.5,1,.84) .55. It gutters like a lamp in a draught.
- **clockmaker, clockwork**: `s = wrap(x + y - 4 floor(3t), 23)`: s < 2 tone white .9, s < 6 tone (1,.86,.94) .6, s > 16 tone
  (.98,.42,.74) .55. Its shine does not slide, it ticks, three times a second.
- **druid, leaf**: `n = vnoise(0.34(x - 3t), 0.34(y + sin(0.8t + 0.2x)))`: n > 0.6 tone (.9,1,.3) .8, n < 0.4 tone (.1,.72,.36)
  .75. Light through leaves, drifting sideways at 3 px/s.
- **shepherd, wool**: `n = vnoise(0.42x + 0.4 sin(0.8t), 0.42y + 0.22t)`: n > 0.7 tone (1,.98,1) .85, n > 0.52 tone (.9,.82,1) .6,
  n < 0.32 tone (.56,.4,1) .6. Soft curls that stir.
