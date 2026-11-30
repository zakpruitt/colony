# The eight materials, as the approved mock-up computes them

Copied from the notes taken when the class sheet's figures were extracted. `x`, `y` are pixels, `t` is
seconds. `hash2(x, y)` is a hash of a whole pixel to 0..1; `vnoise(x, y)` is value noise over it
(smoothly blended between whole points); `wrap(v, n)` is `v` modulo `n`, never negative; `frac` is the
fractional part.

Applied per pixel in **screen** coordinates (the pattern stays put as the hero moves) to pixels owned by the
class whose brightest channel is above 0.5 (actors) or 0.2 (overlay: cloth, idle effects, the class's
particles), skipping near-white (`min > 0.86 max`: this skips `cleric_hot` fff6de, white, bone) and, on
actors, the eyes (except the tinker's, which has none). `tone(c, to, k)` = lerp c toward `to x max(c)` by k,
so brightness is kept and a dim tail stays dim. `vnoise` is value noise over `hash2` (442; core.js 15).

- **knight, molten**: `n = vnoise(0.45x, 0.28(y + 16t)) + 0.16 sin(11t + 1.3x)`; n > 0.8 tone (1,.97,.72) .85,
  > 0.56 tone (1,.8,.22) .75, < 0.32 tone (.95,.2,.08) .8. Tongues of heat rise at 16 px/s.
- **mage, starlight**: `s = hash2(x,y)`; s < 0.17 and `sin(t(2 + 28s) + 90s) > 0.7` -> tone white .9 (a
  twinkling star). Else `n = vnoise(0.17(x + 2t), 0.17(y - 1.2t))`: > 0.58 cyan (.42,.95,1) .75, < 0.42 violet
  (.56,.4,1) .8.
- **rogue, blood**: heartbeat, period 1.3 s, two pulses at 0.08 (width .045) and 0.27 (width .055, x0.7) of
  the cycle; drops `d = wrap(y - 13t + 31 hash2(x,17), 11)`: d < 1.2 tone (1,.5,.56) .85, d >= 4.5 tone
  (.6,.03,.15) .6; then mix toward (1,.62,.66) by 0.55 x beat. Drops run down at 13 px/s.
- **cleric, gilt**: `s = wrap(x + 0.6y - 34t, 64)`: s < 2 tone white .95, s < 5 tone (1,.98,.84) .6 (a
  diagonal shine every 64 px at 34 px/s); else `vnoise(0.3x, 0.3y + 0.4t) < 0.4` tone amber (1,.62,.2) .7.
- **ranger, leaf**: `n = vnoise(0.34(x - 3t), 0.34(y + sin(0.8t + 0.2x)))`: > 0.6 lime (.9,1,.3) .8, < 0.4 green
  (.1,.72,.36) .75. Drifts sideways at 3 px/s.
- **bard, sound**: `w = sin(0.8x - 0.9 floor(9t) + sin(0.5y))` (steps 9 times a second): > 0.7 peach
  (1,.82,.62) .8, < -0.75 violet (.7,.36,1) .8; then mix white by `0.3 (1 - frac(2.2t))^3` (2.2 beats/s).
- **tinker, data** (`dataOn`, 25-30): 4x6 cells of 1s and 0s scroll up at 9 px/s (the mock-up samples `y + 9t`), each column offset by
  `40 hash2(cx,91)` and wobbled by `round(sin(0.35y + 2.2t))`; digit = `hash2(cx,cy) < 0.5 ? 1 : 0`. Lit digit
  pixel -> mix white .45; every other lit pixel -> x0.62 (so the tinker's colour is mostly darker than its sheet).
- **witch_doctor, spirit smoke**: `n = sin(0.55y + 1.6t + 1.8 sin(0.5x + 0.7t)) + 0.5(vnoise(0.3x, 0.3(y + 5t)) - 0.5)`:
  > 0.62 pale (.93,.86,1) .8, < -0.68 deep (.4,.16,.86) .75. Curls rise slowly.
