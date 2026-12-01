# Deepglow monsters as .px sheets: notes for the port

Source of truth: `.shots/art_poc/world/base.js` (pass six: renderer, `THINGS`, `makeScene`), then
`pass7.js`, then `pass8.js`, loaded in that order (pass eight is the approved state; `world-2.html` is the
built page). Line numbers below are `base.js` unless `p7:` or `p8:` is written. A monster's entry is built
up over many passes: later lines replace or wrap earlier ones. `node px/where.js` prints which line each
effective `pose` / `fx` / `tick` / `parts` comes from; the per-monster sections cite only code that runs.

## Files here

| File | What |
|---|---|
| `extract.js` | `node px/extract.js` from `.shots/art_poc/world`: loads the three files, builds each monster's parts and palette exactly as `makeScene`'s init does (1607-1614: `wpal`, `makeSprite`, one sprite per frame) and draws each frame at rest with the mock-up's own `baseM` + `blitPart` (111-130). Writes `mock.json`. |
| `gen.py` | Writes the 17 `<monster_id>.px` from `mock.json`. Rows are pasted at their `at` offsets. `--face-right` writes mirrored copies into `right/`. |
| `verify.py` | Parses each file with `tools/art.py` (`parse_px`, `style_problems`, `render`, `encode_png`), checks every pivot against the mock-up, bakes `<id>_sheet_1x.png` / `<id>_sheet.png` (4x), composes each frame and diffs it against the mock-up's figure. `<id>_cmp.png`: one row per frame, ours / mock-up / diff (red = differs), 4x. `all_cmp.png`: all of them at 2x. `--face-right` checks `right/` against the mock-up mirrored. |
| `remap.py` | Prints every `r`/`R`/`d` pixel (gold or ember in the mock-up) per sheet and part: the list under "Gold and ember" below. |
| `where.js` | Prints where each monster's effective functions are written. |
| `mock_still_a/b/c.png` | `node render.js px/mock_still_a.png 2 0.5,1.7,2.05,2.3 m_... pass7.js pass8.js`: the real cards at rest, wound up, striking, after. For eyeballing only; the pixel diff uses the actor layer from `extract.js`. |
| `right/` | The same 17 sheets mirrored to face right, with their own `_cmp.png`. Same diff counts. |

## Result

All 17 parse and lint clean (`style_problems` empty). **No colour has to be added to `deepglow.txt`**:
the mock-up's palette (`wpal`, 1409-1412) is `fill` 0b0a14, `mid` 1a1a2e, the area's light, light mixed 0.7
toward white, light x 0.4, and those are exactly `<area>_light`, `<area>_light_hot`, `<area>_light_dim` in
the list (areas: `mossy_hollow`, `claypits`, `old_crypt`, `ember_deep`).

Symbols -> names: `#` fill, `+` mid, `o` `<area>_light`, `O` `<area>_light_hot`, `m` `<area>_light_dim`,
`e` `<area>_light` (an eye), and `r` / `R` / `d` -> `<area>_light` / `_hot` / `_dim` (see "Gold and ember").

Differing pixels against the mock-up's base figure, every one of these four kinds and no other:

- **eye**: `e` is the light x 0.996 in the mock-up (1411) so the blink can find it; the sheet uses the light
  itself, 1/255 off. `e` is kept as its own symbol, so the baked `.json` lists the pixels under `eyes`.
- **remap**: an `r`/`R`/`d` pixel, gold or ember in the mock-up, the area's light here (decided).
- **rounding**: `claypits_light_hot` is fff2e4; the mock-up computes 241.5 for green, which lands on 241 in
  its float32 frame. Only Claypits `O` pixels. Not a real difference.

| Monster | Canvas | Frames | Differing (per frame) | eye | remap | rounding |
|---|---|---|---|---|---|---|
| slime | 24x24 | 1 | 4 | 4 | | |
| cave_bat | 36x22 | 3 | 2 / 2 / 2 | 2 | | |
| spider | 30x18 | 2 | 4 / 4 | 4 | | |
| goblin | 30x26 | 1 | 2 | 2 | | |
| slime_king | 48x46 | 1 | 51 | 16 | 35 | |
| mud_golem | 36x32 | 1 | 6 | 4 | | 2 |
| clay_hound | 30x24 | 3 | 10 / 10 / 10 | 8 | | 2 |
| ogre | 60x53 | 1 | 19 | 8 | | 11 |
| clay_colossus | 56x48 | 1 | 60 | | 60 | |
| skeleton | 32x38 | 1 | 8 | 8 | | |
| ghoul | 30x24 | 1 | 1 | 1 | | |
| wraith | 26x30 | 1 | 2 | 2 | | |
| bone_lord | 64x58 | 1 | 12 | 12 | | |
| fire_imp | 30x26 | 2 | 34 / 36 | 4 | 30 / 32 | |
| crystal_beetle | 38x18 | 1 | 1 | 1 | | |
| deep_horror | 36x36 | 1 | 0 | | | |
| deep_maw | 64x50 | 3 | 43 / 53 / 89 | 7 | 36 / 46 / 82 | |

(The Colossus has 65 `d` pixels and 60 differ: five lie under another part. The imp's wings likewise.)

## Gold and ember still in the mock-up

The decision: guardians and the fire imp get plain area light. Pass eight already did this for the Bone
Lord (p8:8 turns its `r`/`R`/`d` to `o`/`O`/`m`, p8:9 drops the `alt` light, p8:11 recolours its crown motes)
and for the ogre's buckle (p8:72). The mock-up still draws gold or ember on four monsters.

**In the sprite rows** (mapped in the sheets; the symbols `r`/`R`/`d` are kept so the pixels can be found).
Canvas coordinates, `y: x` spans, from `remap.py`:

```
slime_king (gold -> mossy_hollow_light): the floating crown, and three sunken coins in the body
  [crown] `R` x4: y11: 19,23,27; y12: 23
  [crown] `r` x17: y12: 19,22,24,27; y13: 19-20,22-24,26-27; y14: 19,21-22,24-25,27
  [crown] `d` x11: y14: 20,26; y15: 19-27
  [body] `d` x2: y42: 29; y43: 26
  [body] `r` x1: y44: 28
clay_colossus (ember -> claypits_light_dim): cracks, the maker's mark, kiln jambs, brick courses
  [arm_r] `d` x8: y31: 42; y32: 43,46; y33: 43; y34: 44; y35: 44; y36: 43; y37: 43
  [body] `d` x49: y12: 42; y13: 12,27,29,41; y14: 13,28,41; y15: 14,27,29,40; y16: 15; y17: 15; y18: 14; y19: 14; y22: 21,35; y24: 21,35; y26: 21,35; y36: 35; y37: 35; y38: 20,35; y39: 19,21-22,24,31,33-34,36; y40: 21,34; y41: 22; y42: 18-19,21-22,24-25,30-31,33-34,36-37
  [arm_l] `d` x8: y31: 9; y32: 10,13; y33: 10; y34: 11; y35: 11; y36: 10; y37: 10
fire_imp (ember -> ember_deep_light): the grin, the belly coal, horn rings, scowl, wing veins, claws
  [wing_back] `d` x7: y12: 4-5; y13: 6-8; y14: 9-10
  [wing_back_f1] `d` x8: y13: 9-10; y14: 5-8; y15: 3-4
  [wing] `d` x7: y12: 24-25; y13: 21-23; y14: 19-20
  [wing_f1] `d` x8: y13: 19-20; y14: 21-24; y15: 25-26
  [body] `d` x5: y15: 14-15; y16: 15; y21: 12,16
  [body] `r` x1: y16: 14
  [head] `d` x4: y6: 10,19; y9: 12,17
  [head] `r` x3: y12: 12,14,16
  [head] `R` x3: y12: 13,15,17
deep_maw (ember -> ember_deep_light): the throat behind the fangs
  [body] `d` x13: y24: 31; y25: 30-31; y26: 30-32; y27: 31-35; y28: 32,35
  [body] `r` x23: y25: 37-40; y26: 36-43; y27: 37-43; y28: 37-40
  [body_f1] `d` x29: y22: 31; y23: 30-31; y24: 30-32; y25: 30-32; y26: 30-32,35; y27: 30-35; y28: 31-35; y29: 31-33,35; y30: 32
  [body_f1] `r` x17: y25: 36,40-41; y26: 36,39-43; y27: 36,40-43; y28: 36,40-41
  [body_f2] `d` x58: y20: 31; y21: 30-31; y22: 30-32; y23: 30-32,36; y24: 30-32,35-36,40; y25: 30-32,35; y26: 30-35; y27: 30-35; y28: 30-35; y29: 30-36,40; y30: 30-35; y31: 31-33,35; y32: 31-32
  [body_f2] `r` x24: y25: 36-37,39-42; y26: 36-43; y27: 36,39-43; y28: 36,40-42
```

Seen in `deep_maw_cmp.png`: with the throat in the area's light it is the same colour as the fangs in
front of it (`o`), so the fangs no longer stand off the throat as they do against ember. Worth a look.

**In code** (`C.alt` / `C.altHot`, which a sheet cannot change; the porter maps them to `C.pale` / `C.hot`):

- slime_king: motes rising off the crown, 2/s, `col: C.alt` (1458, end of line).
- clay_colossus: the kiln's flames (1956), the molten run down the leg, its drops and the lip strand
  (p7:146-150), every spark and the stomp's flash (1487, 2058); and its first light: a boss with `alt`
  has light 0 in `C.alt` (1699).
- fire_imp: the flame between the horns and the charging fireball (2151), the fireball, its flash and the
  horn sparks (2152), the drool (p7:195), and its first light, flagged `'alt'` (2145).
- deep_maw: sparks from the throat, 4/s (1545, end of line), and its first light, at the lure, in `C.alt`
  by the same boss rule (1699): the orange rim on its brow in `mock_still_c.png`.
- Not monsters: the loot burst's coins and counter stay gold (`W_GOLD`, 1663, 1729, 1738).

## What every monster shares

- **Faces left.** Every monster looks and attacks toward -x (the heroes stand left). The sheets are the
  mock-up's pixels, so they face left; the game's present monster sheets face right and `Mirror` flips
  them. Use `right/` or flip in the rig, not both. In everything below, -x is forward.
- **The card.** `makeScene` (1604-1750), one monster per card: 120x84, floor at y 66, the monster's feet
  (its canvas pivot) at x 64 (66 for a boss), y = floor - `up` (1644, 1752). `up` is how high it floats and is
  not in a sheet: cave_bat 22, spider 16, fire_imp 10, wraith 5, deep_horror 4, bone_lord 3.
- **Time.** `u` = seconds into a 4 s cycle (`CYC`, 1606); every attack lands near u = 2.0 (`STRIKE`, 1427).
  `bump(u, a, b, c)` (1416) is 0 before a, eases out to 1 at b, eases in back to 0 at c: nearly every move
  is a sum of two bumps, a wind-up and a strike. `t` is free-running seconds (idle motion).
- **A pose** sets `a.x`, `a.y` (pixels), `a.sx`, `a.sy` (squash about the feet), `a.lean` (degrees about
  the feet: positive tips the top toward +x, backward), `a.frame`, and per part `a.p[name] = { r, x, y }`:
  shift by x, y then turn r degrees about the part's pivot + 0.5 (`partM`, 131; same sense as lean).
  `baseM` (126) turns and squashes about (pivot.x + 0.5, pivot.y + 1). A part with no pivot uses the canvas
  pivot (79); none of those is ever turned.
- **Area light tints them** only through the palette: `PALE` (1407) e2ffa8 / ffd2a6 / cfd4ff / aef2ff is
  `C.pale`, with `C.hot` = `O` and `C.dim` = `m` (1614). A monster's own lights (`T.lights`, rows of
  dx, dy from the feet, radius, strength) are `C.pale` x strength (1699). `composite` (298) then multiplies
  an actor by `max(1, ambient + light)` capped at 1.25 (`heroFloor: 1`, 1745): never darker than the sheet.
- **Blink** (1693-1695): `e` pixels turn `fill` for 0.11 s every 3.1 s (3.7 or 4.3 for the second and
  third thing in a scene). Hit flash: the whole figure ICE e2ffff (`a.flash`, loot scene only).
- **Rim light** (1702-1717), on the composed figure, one actor id per monster. A pixel brighter than 0.5
  (`o`, `O`, `e`) gets no rim and feeds the bloom (weight 1, 0.5 for near-white). A pixel between 0.2 and
  0.5 (`m`) gets neither. A dark pixel (`#`, `+`): if any 4-neighbour is not the monster, at least
  `C.pale` x 0.15; if the pixel above is not the monster, at least area colour 4 x 0.8 (`<area>_4`); and for
  each light within 1.5 r whose side the pixel's free edge faces (dx or dy beyond 2 px), at least
  `light.col x min(1, (1 - d / 1.5r) x 1.6)`. Lights: the monster's own, the scene's (a torch `flora` x 0.7
  r 46 in the Claypits, two `flora` pools elsewhere, 1689), and flashes.
- **The halo and the glow.** Bloom: the emit layer blurred twice at radius 2 and added x 0.9, then a wide
  blur (9) x 1.0 (1745; `composite`, 298-335): everything lit has a soft glow about 10 px wide. Every
  overlay pixel carries its own glow weight (the last argument of `oset`). The "halo" particle (`wRing`,
  1419; drawn 1733) is a one-pixel ring growing from 5 to 16 px (big: 8 to 38) over 0.45 s (0.6), dashed
  after 60%.
- **Light that drools** (`drool` 2167, `droolDrop` 2168; `ooze` p7:38, `oozeTick` p7:32; `bead` p7:45; `seep`
  p7:53). A strand hangs from a point: length 1 + floor(k x max) with k = (t x rate + seed) mod 1, the last
  pixel hot, the rest pale; past k 0.7 an `ooze` strand thins to every other pixel. When k wraps a `goo`
  drop falls (g 220), sticks to the floor and cools to area colour 1 over its 1.5 s. A `bead` runs down a
  part's outline (leftmost or rightmost pixel of each row), hot with a dim pixel behind it, and drips off
  the end; a `seep` runs along a listed path of sprite pixels. All follow the part's turn (`pAt`, p7:27).
- **Particles** (spawned in `tick`, drawn 1719-1736): `goo` (a pixel that falls, sticks, cools), `mote`
  (ICE then pale, rises), `spark` (hot, colour, half colour; gravity), `shard` (2x2 then 1x1 black debris,
  bounces), `ray`, `line` (a streak, ICE then colour), `arc` (a growing 90 degree arc: a screech ring),
  `wave` (a line racing both ways along the floor, 20 or 40 px), `halo`, `wisp`, `fire` (a fireball with a
  dotted tail), `smoke` (a dim pixel that wanders), `glint`. `flashLight` (294) is a light that shrinks and
  fades; `w.shake` shakes the screen by that many pixels, decaying 14/s. `swipe` (1776) is a blade's
  trail: an arc band between two radii, swept between two angles (degrees, negative = up-left) while
  `a.smear` runs 0 to 1, hot on its outer half.
- **Hurt and death.** No monster has a hurt or death move of its own. The only ones in the mock-up are in
  the loot scene, on a slime (below).

## Frames, and how the sheets hold them

The `.px` format has parts, not frames. Five monsters have drawn frames (`T.frames`, each a full set of
parts; `a.frame` picks one). In the sheets a part that differs in frame k is `<part>_f<k>`, written straight
after the part it replaces; a part that is the same in every frame is written once. File order is then the
mock-up's draw order for every frame: show `<part>_f<k>` instead of `<part>` where it exists.

| Monster | Frames | Varies | Shared |
|---|---|---|---|
| cave_bat | 0 wings up, 1 level, 2 down | `wing_back`, `wing` | `body` |
| spider | 0 legs out, 1 legs tucked | `body` | |
| clay_hound | 0 sit, 1 bow, 2 leap | `tail`, `body`, `head` (each with its own pivot) | |
| fire_imp | 0 wings up, 1 down | `wing_back`, `wing` | `body`, `head` |
| deep_maw | 0 jaws nearly shut, 1 open, 2 wide | `body` | `tail`, `fin`, `eye` |

## Per monster

Parts are in file order = draw order. A pivot in brackets is the part's own; "-" means none given (canvas
pivot). Lights are dx, dy from the feet, radius, strength.

### Mossy Hollow

**slime** (1782-1786; p7:57-61). 24x24, pivot 12,23. Parts: `body` -.
Light 3,-5 r22 x0.45.
- Idle (1784): breathes, `sx = 1 - 0.07 sin 5t`, `sy = 1 + 0.08 sin 5t`. Three dim bubbles rise inside
  (1785): bubble i at sprite (4 + 3i, +5 for the third; 12 - 7k), k = (0.5t + 0.37i) mod 1, hidden past 0.85.
  Two beads slide down its skin (p7:59-60): right side rows 11-23 at 0.42/s, left rows 13-23 at 0.31/s.
  A goo drop falls from x +-8, y -4 about 0.8 times a second (1786).
- Attack, a hop (1784): crouch `cr = bump(1.35, 1.75, 1.85)`: sx +0.22, sy -0.28. Hop `h = bump(1.75, 2.0,
  2.3)`: sx -0.12, sy +0.2; y up `11 sin(pi seg(1.75, 2.1))`; x forward `8 bump(1.75, 2.1, 2.8)`. Landing
  `bump(2.1, 2.16, 2.5)`: sx +0.2, sy -0.22. At 2.1 (1786): a small floor wave and 7 goo drops thrown up.
- Hurt/death (loot scene only: 1645, 1657-1667): ICE flash for 0.08 s, then not drawn from 2.0 to 3.3
  with shake 3, a flash light r60, a halo, 14 goo, the number; it dithers back in over 0.6 s.

**cave_bat** (1788-1797; p7:64-69). 36x22, pivot 18,21, up 22. Parts: `wing_back` -, `wing` -, `body` -;
three frames. Light 0,-10 r18 x0.3.
- Wings (1795): `fl = sin(t (13 + 8 sw))`; frame 0 when fl > 0.35, 2 when fl < -0.35, else 1: up, level,
  down, level, about two beats a second, faster in the swoop; held up (frame 0) while sw > 0.75. It drops
  1 px on frame 2.
- Idle: hovers `y + 3 sin 3.1t`, `x + 4 sin 1.3t`. A strand hangs from one fang, sprite (16,13), max 3,
  rate 0.5, while it is not attacking (p7:69).
- Attack, a swoop: wind-up `wd = bump(1.2, 1.55, 1.7)`: up 5, back 5, lean +8. Swoop `sw = bump(1.55, 2.0,
  2.7)`: down 15, forward 16, lean -22. At 2.0 (1796): three screech arcs from (x-8, y-8) flying forward at
  70, 84, 98 px/s, and a dim streak behind it.

**spider** (1799-1813; p7:72-77). 30x18, pivot 15,17, up 16. Parts: `body` -; two frames.
Light 0,-8 r16 x0.35.
- Hangs on a thread (1811): a dim line from the ceiling down to its back (a.y - 16), with a pale bead
  every 7 px. In code the beads move up the thread at 20 px/s (`(y + floor(20t)) mod 7`); the card's
  words say down. Bobs `2 sin 2.2t`, sways `lean = 6 sin 1.7t`. Tucks its legs
  (frame 1) for a moment when `sin(2.2t + 1) > 0.93`. Venom strand at sprite (14,15), max 3, rate 0.45 (p7:77).
- Attack, a drop and a spit (1810): `wd = bump(1.2, 1.55, 1.65)` pulls it up 4 and tucks the legs; `d =
  bump(1.55, 2.0, 2.9)` drops it 16 (to the floor), sway off. Legs tucked again from 2.25 to 2.9. Bite 2.0
  to 2.25: two hot pixels under the fangs at sprite (14,16) and (16,16). At 2.0 (1812): three web lines
  fanning forward to x - 26 and 5 motes.

**goblin** (1815-1820; p7:80-85). 30x26, pivot 15,25. Parts: `body` -, `head` [15,15], `arm` [12,19] (the
arm and its jagged blade are one part). Light -9,-10 r18 x0.45.
- Idle (1819): hops `y - 1.5 |sin 5t|`, head up 1 px when `|sin 5t| > 0.6`, head turns `5 sin 2.5t`, arm
  `6 sin 3t`. The blade drips from arm pixel (5,18), max 4, rate 0.55 (p7:85).
- Attack, a stab: `wd = bump(1.45, 1.9, 2.0)`, `st = bump(1.95, 2.04, 2.5)`. Arm `+26 wd - 14 st` degrees
  and shifted `3 wd - 7 st` px; head `+8 wd - 10 st`; body x `+4 wd - 10 st`, lean `7 wd - 12 st`, sy
  `1 - 0.08 wd`. At 2.0 (1820): a wide streak from (x-12, y-10) to (x-32, y-9), 6 motes, one arc.

**slime_king** (parts 1920-1923, p7:89-95; pose 1457; tick 1458; fx 1925, p7:96-101). 48x46, pivot 24,45.
Parts: `body` -, `crown` [23,17]. Lights 6,-12 r40 x0.5 (the core); 0,-34 r18 x0.5 (the crown). Both pale.
- Idle: breathes `sx = 1 - 0.04 sin 3.4t`, `sy = 1 + 0.05 sin 3.4t`. Crown bobs `round(1.5 sin 2.2t)` px and
  rocks `4 sin 1.4t` degrees. Five dim bubbles rise (1925: sprite (8 + 6i, 42 - k (12 + 4 (i mod 3)))).
  Three dim motes circle the core, centre sprite (33,35), 8 x 6, 1.3 rad/s (p7:97). Three beads down the
  flanks (p7:98-100): right rows 19-45 at 0.26/s, right rows 24-45 at 0.19/s, left rows 20-45 at 0.22/s.
  Goo drips 1.6/s along its width; motes rise off the crown 2/s (gold in the mock-up).
- Attack, a jump: crouch `bump(1.3, 1.7, 1.8)`: sx +0.14, sy -0.2. Jump `h = sin(pi seg(1.7, 2.15))`: up 14,
  sx -0.08, sy +0.12, crown 1 px higher. Forward `5 bump(1.7, 2.15, 3.0)`. At 2.15: a full floor wave,
  shake 4, 12 goo, a flash light r60.
- The crown stays in the sheet as a shape, now in the area's light (gold in the mock-up). The card says
  it "lags behind when it jumps": in code it only lifts 1 px.

### Claypits

**mud_golem** (1834-1841; p7:106-114). 36x32, pivot 18,31. Parts: `body` -, `head` [14,8], `arm` [7,10].
Light -3,-18 r24 x0.45.
- Idle (1839): `br = sin 1.6t`: arm `3 br` degrees, head down 1 px when br > 0.5, sy `1 + 0.02 br`. The
  chest glows (1840): a hot disc at sprite (17,15), radius 0.8 to 1.85, pulsing `0.5 + 0.5 sin 2.2t`. A
  bead runs down the chest crack (p7:112: (15,12) (16,13) (17,14) (18,15) (17,16) (17,17) (16,18) (17,19)
  (18,20) (19,21) (18,22)), 0.5/s, white head; a strand hangs between the legs from (18,23), max 6.
  Bits fall off it 1.6/s (1841).
- Attack, an overhead slam: `up = bump(1.2, 1.85, 2.0)`, `dn = bump(1.95, 2.05, 2.8)`. Arm `+125 up - 22 dn`;
  head `6 up - 10 dn`; lean `6 up - 11 dn`; x `+2 up - 4 dn`; sy `-0.06 dn`; the chest glow adds up + dn.
  At 2.0: a small wave at x - 14, 11 shards, shake 3, a flash light r34.

**clay_hound** (2172-2193; p7:117-121; the tick at 2161 is dead, replaced by 2178). 30x24, pivot 15,23.
Parts per frame: `tail`, `body`, `head`. Pivots: sit tail [23,17] head [11,13]; bow tail [24,15] head
[9,19]; leap tail [26,14] head [9,15]. Light -7,-14 r20 x0.5.
- The cycle (2184-2189): sits (frame 0) to 1.3; bows (1) 1.3-1.92, shivering `0.7 sin 32t` px and creeping
  back 2; leaps (2) 1.92-2.3, forward 17 (ease out), up `9 sin`, lean -14 to +12; lands (1) 2.3-2.55, sy
  -0.1 recovering; trots back (0) 2.55-3.05 in three 3 px hops; happy (0) 3.05-3.7, bouncing 1.5 px at
  13 rad/s.
- Tail wags `22 sin 16t` degrees (26t in the bow) while bowing, happy, or `sin 0.9t > 0.55`. Head (frame
  0): tilts 10 degrees while `sin(0.6t + 1) > 0.8`, shakes `5 sin 13t` when happy, drops 1 px when
  `sin 6t > 0.6` (panting); -12 degrees in the leap. Sitting breath sy `1 + 0.025 sin 6t`.
- Mouth (2190) = head canvas pixel (head.at + (4,8)), through the head's turn. Sitting: it drools from
  there, max 3. Bite 2.02-2.3: a 5x2 hot bar. At 2.04 (2192): two streaks closing like jaws, 5 motes, a
  flash light r20. Dust (5 shards) at take-off 1.92 and landing 2.3.

**ogre** (parts 2196-2200, 2298-2300, p7:125-131, p8:44-54, p8:59-79; pose 2201 + p8:81; fx p8:82-90, which
replaces 2302 and p7:132; tick 2203 + p8:91). 60x53, pivot 34,52 (given: p8:62). Parts: `body` -, `head_r`
[47,26] (one eye, looks +x), `head_l` [34,26] (the slack one), `club` [31,29], `arm_r` [54,29] (the
staff and its fist). Lights -6,-34 r26 x0.45; 9,-37 r18 x0.35; 23,-41 r14 x0.4 (the staff's crystal).
- Idle: the heads look opposite ways, `head_l 6 sin 0.7t`, `head_r -7 sin 0.7t` degrees; head_r nods 1 px
  when `sin 1.6t > 0.6`; club sways `3 sin 1.6t`; staff `1.5 sin 1.3t`. The crystal (p8:86): a hot disc at
  arm_r pixel (57,10), radius 1.2, pulsing `0.8 + 0.2 sin 5t`, two white pixels. A bead runs down the pole,
  x 57, y 14-27, 0.5/s (p8:87). The slack head drools from head_l pixel (33,26), max 5, rate 0.4 (p8:84).
- Attack, the club: `up = bump(1.15, 1.85, 2.0)`, `dn = bump(1.95, 2.08, 2.8)`. Club `+48 up - 88 dn`;
  head_l `+8 up - 6 dn`, head_r `+10 up - 8 dn`; lean `5 up - 9 dn`; x `+3 up - 6 dn`; sy `+0.03 up - 0.05
  dn`; staff `-5 up + 3 dn` degrees and lifted `round(3 up)` px. On the wind-up the crystal swells (radius
  +1.2 up) and its light streams to the club (p8:88): 16 dots along an arc 8 px high from the crystal to
  club pixel (12,5), 1.6 passes a second; the club's nine studs (p8:60: (11,1) (15,2) (7,3) (12,4) (17,5)
  (9,6) (14,7) (18,9) (12,9)) turn white one after another (p8:89). Trail (p8:83): `swipe` about (x-3,
  y-24), radii 30-40, from -105 to -193 degrees, 1.95-2.25. At 2.08: a full wave at x - 28, 12 shards,
  shake 4.5, a flash light r40; and a hot flash r60 at (x-34, y-4) with 12 motes.
- After, 2.3-3.1: the slack head laughs, bobbing 2 px at 14 rad/s.

**clay_colossus** (parts 1949-1954, 2051-2056, p7:136-142; pose 2057; fx 1956-1957, p7:143-151; tick 1487,
2058). 56x48, pivot 28,47. Parts: `arm_r` [45,15], `body` -, `head` [28,10], `arm_l` [11,15] (arm_r is
drawn first, behind the body). Lights 0,-22 r30 x0.5 (the kiln: ember in the mock-up); 0,-42 r14 x0.4.
- Idle: stands still (2048). The kiln burns (1956): eleven flames standing on sprite (23..33, 28), each 2
  to 5 px tall, reshuffled 8 times a second (`wFlame`, 1424). One eye slides along the slit (1957): a 3x1
  white bar at head pixel x 24..31 (`24 + round(3.5 + 3.5 sin 0.9t)`), y 6. The kiln runs over (p7:146-150):
  a dashed trickle on sprite x 22, y 29-47 (two pixels in three, shifting 6 px/s), two beads running
  down it 0.45/s, drops at the foot; a strand from the
  other lip at (34,29), max 5. Sparks rise from the kiln 5/s and from the shoulders 3/s.
- Attack, a stomp: `up = bump(1.0, 1.8, 1.95)`, `dn = bump(1.92, 2.05, 2.9)`. Both arms go overhead:
  `arm_l +150 up - 14 dn`, `arm_r` the mirror; body up `round(3 up)`, head up `round(2 up)` then down 1
  while dn > 0.5; sy `1 - 0.05 dn`; the flames grow `round(2 (up + dn))` px. At 2.05 (1487): a full wave,
  16 shards, shake 5, a flash light r70 at the kiln, 16 sparks.

### Old Crypt

**skeleton** (rows 2209-2212, placed 2259-2263, p7:156; pose 2264; fx 2265, p7:157-159; tick 2266,
p7:160). 32x38, pivot 16,37. Parts: `body` -, `jaw` -, `head` [19,16], `blade` [15,18] (the greatsword
held upright, with both hands). Light -10,-22 r20 x0.5.
- Idle: `rat = sin 2.2t`: blade `1.5 rat`, head `3 rat` degrees. From 0.4 to 1.0 its head chatters up 1 px
  at 12 Hz. The runes drip (2265): strands from sprite (5,19) max 4 and (11,19) max 3. A white glint on
  the sword's tip, sprite (8,1), for 0.6 s every 3 s. A rag streams from its neck (p7:158): ten 2 px
  tall black segments from sprite (22,17) trailing toward +x, waving `sin(5t - 0.8i) i/3`, dim at the
  end, drawn over the figure. Its eyes smoke, 5/s from (x+1.5 or x+4.5, y-28) (p7:160).
- Attack, a cut: `up = bump(1.3, 1.85, 1.97)`, `dn = bump(1.95, 2.05, 2.7)`. Blade `+28 up - 96 dn` and
  lifted `round(2 up)`; head `8 up - 9 dn`; jaw drops 1 px while dn > 0.4; x `+3 up - 7 dn`; lean `5 up -
  9 dn`; sy `+0.03 up - 0.04 dn`. Trail: `swipe` about (x-1, y-19), radii 13-18, -80 to -178 degrees,
  1.94-2.2. At 2.05: a small wave at x - 17, a flash light r34, five rays, 8 motes.

**ghoul** (parts 2219-2223, 2270-2272, p7:163; pose 2224 + 2273; fx 2225 + 2274, p7:164; tick 2226). 30x24,
pivot 15,23. Parts: `claw_back` [16,12], `body` -, `jaw` [8,13], `head` [9,10], `claw` [12,12].
Light -11,-9 r20 x0.55.
- Idle: `sw = sin 1.8t`: lean `1.5 sw`, sy `1 + 0.035 sw`, head and jaw `4 sw`, claw `5 sw`, claw_back `-5
  sw`. The jaw hangs `round(1.4 + 0.6 sw)` px open on a lit mouth (2225): a pale bar 5 wide and as tall as
  the gap at sprite (2,13), hot inside, with two strands below (max 4 and 3). The head twitches `7 sin 40t`
  while `sin(0.9t + 2) > 0.93`; the claw scratches `6 sin 11t` while `sin 0.7t > 0.6` (2273). Two dim chain
  links hang from the manacle, claw pixel (8,20) (p7:164).
- Attack, a lunge and a rake: `cr = bump(1.4, 1.9, 2.0)`, `lg = bump(1.95, 2.06, 2.6)`, `lg2 = bump(1.99,
  2.1, 2.65)`. x `+3 cr - 10 lg`; lean `5 cr - 9 lg`; sy `-0.05 cr`; head and jaw `8 cr - 10 lg`; jaw opens
  2 px more with cr and snaps shut over `bump(2.0, 2.05, 2.25)`; claw `-55 cr + 70 lg`; claw_back `-40 cr
  + 62 lg2`. Its eye glares white at head pixel (2,9) while cr > 0.3 (2274). Trails: three `swipe`s about
  (x-4, y-11) and (x, y-11), radii 12-16, about -215 to -140 degrees, 1.95-2.2. At 2.04: 7 motes, a flash
  light r24, 4 goo spat forward.

**wraith** (parts 1501-1502, 1888, p7:167-171; pose 1503; fx 1504, 1889, p7:172; tick 1505). 26x30, pivot
13,29, up 5. Parts: `body` -, `arm` [9,13]. Light -9,-14 r24 x0.55 (the lamp).
- The lamp is code (1504): at arm pixel (1,16), through the arm's turn: a hot disc of radius 1.5 one pixel
  below it and a pale pixel above. The sheet's only lit pixels are the two eyes.
- Idle (1503): floats `y + 2.5 sin 2.1t`, `x + 2 sin 1.1t`, lean `3 sin 1.1t`, arm `4 sin 2.1t`. Six dim
  tatters under the hem at sprite (10 + 2i, 25 + (3i mod 4)), bobbing 0-4 px. The lamp leaks: a strand
  from 3 px under it, max 5, rate 0.45 (p7:172). Smoke falls from the hem 4/s.
- Attack, the lamp flares: `ch = bump(1.3, 1.95, 2.3)`: arm `-18 ch` (lifts the lamp), lean `-5 ch`, the
  lamp's disc +1 radius, eyes hot at sprite (12,6) and (15,6) while ch > 0.4 (1889). x `-4 bump(1.95, 2.1,
  2.8)`. At 2.0: three wisps thrown forward from the lamp, a halo, a flash light r46.

**bone_lord** (parts 2280-2287, p7:176-181, p8:8; pose 2239 + p8:10; fx p8:20-40, which replaces 2288 and
p7:184; tick 2246-2250 + p8:11). 64x58, pivot 32,57, up 3. Parts: `body` - only: p8:8 deletes `arm_l` and
`arm_r`. Lights (p8:9) 0,-42 r34 x0.5; -24,-28 r16 x0.4; 24,-28 r16 x0.4; 0,-54 r12 x0.5. The two side
lights stand still; they do not follow the hands.
- **The two hands are code, not sprite** (p8:7, 12-19, 22-33). `HAND`, 7x8, palm down:
  `..#m#..` `.#####.` `m#####m` `#######` `m#####m` `#.#.#.#` `#.#.#.#` `m.m.m.m`; `#` is fill, `m` is
  drawn `C.pale` at glow 0.35 (not the dim colour). Fingers up is the same rows upside down. Drawn into the
  overlay centred on (x, y): columns x-3..x+3, rows y-4..y+3. An orb in the palm: a hot disc of radius 1.2
  (1.7 casting) with a white centre, at (x, y-1) palm down, (x, y) fingers up.
  Orbit: centre `c0` = sprite (31,28), the heart. Hand i (0, 1): `th = 1.7t + i pi`; at `c0 + (26 cos th,
  6 sin th + 2)`: a flat ellipse 52 wide, one lap in 3.7 s, the hands opposite each other. While `sin th <
  0` and it is not casting, the hand is **behind**: its pixels are skipped wherever the body is drawn.
  Trail: five points 0.13 rad apart behind it on the orbit, pale then dim. Each hand in front drips
  (max 4).
  Cast, `up = bump(1.0, 1.8, 1.95)`: each hand moves to `c0 + (+-20, -24)` and spins in a 5 px circle at
  13 rad/s with a four-point trail; fingers up while up > 0.4 and dn < 0.5. Strike, `dn = bump(1.92, 2.05,
  2.8)`: both thrust to `c0 + (-18 or -30, 9 or 3)`, forward and down.
- Idle: floats `round(1.6 sin 1.5t)` px. Drools from the mouth, sprite (31,16), max 3. A bead runs down
  the spine, x 31, y 27-52, 0.4/s, and a strand hangs from the hem at (31,53), max 3. Nine dim wisps
  under the hem at sprite (20 + 3i, 52 + (5i mod 4)). Smoke falls from the hem 4/s; a mote rises off the
  crown 2/s (pale since p8:11).
- Attack: lean `-2 dn`; eyes flare to 3x2 white bars at sprite (27,10) and (34,10) while up + dn > 0.5;
  motes stream off the hands 14/s. From 2.0 five bone spikes come up out of the floor (p8:37) at x - 22 -
  7i, 70 ms apart, 8 or 13 px tall, black with a pale edge and a hot tip, standing 0.6 s and sinking over
  0.3. At 2.0 (2247): shake 5, a flash light r70 at (x-30, floor-6), a full wave; each spike throws 3
  shards and 3 motes.

### Ember Deep

**fire_imp** (2143-2153; p7:189-195). 30x26, pivot 15,25, up 10. Parts: `wing_back` -, `wing` -, `body` -,
`head` [15,13]; two frames. Lights 0,-24 r16 x0.5 (ember in the mock-up); 0,-22 r20 x0.45.
- Wings (2150): frame 0 while `sin 15t > 0`, else 1: 2.4 beats a second. The head rides 1 px higher on
  frame 0, the body 1 px lower on frame 1.
- Idle: hovers `y + 2.5 sin 3.4t`, `x + 2 sin 1.9t`; head turns `5 sin 2.3t`. One flame between the horns
  (2151): `wFlame` 5 px tall on head pixel (15,7), a second 3 px one at (16,7), following the head. It
  drools from the grin, head pixel (13,14), max 4, rate 0.5 (p7:195). Sparks rise from the flame 5/s.
- Attack, a fireball: `wd = bump(1.35, 1.9, 2.0)`, `sp = bump(1.95, 2.05, 2.5)`. Up `3 wd`; x `+4 wd - 6
  sp`; lean `6 wd - 10 sp`; head `8 wd - 10 sp`; the flame grows `round(3 wd)`. The ball gathers at sprite
  (7,19): a disc of radius `2.6 wd` with a white core. At 2.0 (2152): a `fire` particle from (x-9, y-7) at
  95 px/s forward, 14 down, 0.55 s, and a flash light r36.
- All of that light is ember in the mock-up; see "Gold and ember".

**crystal_beetle** (parts 2158, p7:199-205; pose 2113; fx 2159, p7:206-209; tick 2115). 38x18, pivot
19,17. Parts: `body` -. Lights -12,-11 r24 x0.55 (the horn); 4,-20 r22 x0.7 (from above, on the shell).
- Idle: scuttles in place, `step = sin 5t > 0`: x +0.6, y -0.6. The horn's tip, sprite (5,5), twinkles
  white for 0.6 s every 2.7 s, with a pale pixel above and left (2159). Four back shards, sprite (16,7)
  (19,6) (22,5) (26,6), twinkle white in turn, a third of a second each, a third apart, one lap in 2 s (p7:207-208). It does not drool.
- Attack, a charge: `cr = bump(1.3, 1.9, 2.0)`, `lg = bump(1.95, 2.1, 2.8)`. x `+6 cr - 15 lg`; lean `5 cr -
  9 lg`; sy `1 - 0.06 cr`. While cr + lg > 0.4 every twinkle is on; past 0.6 the horn's edge, sprite
  (6+i, 6+i) for i 0-5, goes hot. Dust (5 shards) behind it at 1.95. At 2.05: four rays, a flash light
  r44, a halo at the horn.

**deep_horror** (1531-1536; p7:213-221). 36x36, pivot 18,35, up 4. Parts: `t1` [8,21], `t2` [14,23], `t3`
[20,23], `t4` [26,21], `body` - (the tentacles are drawn first, behind the body). Light 0,-22 r30 x0.45.
- The eyes are code (1535); the sheet has no lit pixel. The big eye: a pale disc of radius 3.3 at sprite
  (15,12), a black pupil of radius 1.4 that looks left and right (`round(1.2 sin 0.8t)`), a white glint.
  Six small eyes at sprite (10,8) (21,7) (24,13) (9,15) (19,17) (14,6): a hot pixel and a pale one to its
  right, each open while `sin(1.3t + 3 phase) >= 0.1` (phases 0.3, 1.9, 3.1, 4.4, 5.2, 2.5).
- Idle (1534): tentacle i (1-4) `16 sin(2.2t + 1.1i) + 6 (i - 2.5)` degrees; floats `y + 2.5 sin 1.6t`;
  breathes sx `1 + 0.03 sin 1.6t`, sy the opposite. It drools from under the mouth, sprite (17,25), max 5;
  two tentacles drip, t1 pixel (8,34) and t4 pixel (26,34), max 2 (p7:218-220). Goo falls 1.5/s.
- Attack, every eye opens: `op = bump(1.3, 1.9, 2.6)`: up 3; sx +0.08, sy +0.06; the tentacles close in,
  `-8 (i - 2.5) op` degrees; the big eye's glow +op; all small eyes open while op >= 0.5; the mouth stops
  drooling. At 2.0: a big halo, a flash light r60, six rays fanning forward.

**deep_maw** (frames 2015-2021, p7:225-232; pose 1543; fx 1544, p7:233-243; tick 1545). 64x50, pivot
32,49. Parts: `tail` [53,26], `fin` -, `body` -, `eye` -; three frames of `body` (the mouth's slope 0.26,
0.42, 0.6). Lights -22,-40 r30 x0.7 (at the lure: ember in the mock-up); -8,-18 r30 x0.5.
- It stands 3 px into the floor: `a.y += 3 + 1.5 sin 1.3t` (1543).
- Jaws: `open = 0.5 + 0.25 sin 1.6t + wd - 2 snap`; frame 2 above 0.95, 1 above 0.2, else 0. Idle it
  breathes between frames 1 and 0. Tail `10 sin 2.4t` degrees.
- The lure is code (1544): a black stalk of 15 pixels from sprite (34,7) arcing 9 px up and over to a tip
  24 px in front and 5 below, swaying `3 sin 1.9t` and `2 sin 2.7t`; a hot disc of radius 2.2 two pixels
  under the tip, pulsing, white centre. Motes fall from it 5/s; it drips, max 4 (p7:240).
- Strands between the teeth (p7:235-239), frames 1 and 2: at sprite x 22, 28, 34 a dim dotted line from
  the upper fangs to the lower, with a pale bead running down it. The lower lip drips from the body's
  leftmost pixel in rows 31-45, max 5 (p7:241-242). Sparks drift from the throat 4/s.
- Attack, a snap: `wd = bump(1.2, 1.85, 1.95)` opens wide, x +3, lean -3, the lure brightens; `snap =
  bump(1.92, 2.02, 2.4)` shuts the jaws, x -9, lean +5. At 2.02: shake 5, a full wave at x - 18, a flash
  light r70, 14 sparks thrown forward.
- The eye's `O` pixels are in the `eye` part with its `e` rim; only `e` blinks.

## What does not fit the sheet format or today's monster rig

1. **Facing.** Left, where the game's sheets face right (above). `right/` holds mirrored copies.
2. **Frames.** `CharacterSprite` shows every part of a sheet and has no drawn frames
   (`character_moves.gd`, line 4). The `_f<k>` parts need a frame switch; the hound's three frames also
   move every pivot.
3. **Part names.** The rig moves `body`, `head`, `arm`, `weapon` and hides `eyes`. These sheets have
   `crown`, `club`, `blade`, `jaw`, `claw`, `claw_back`, `tail`, `fin`, `eye`, `t1`-`t4`, `wing`,
   `wing_back`, `head_l`, `head_r`, `arm_l`, `arm_r`, and no `weapon`: the goblin's blade is in its `arm`,
   the skeleton's hands are in its `blade`, the ogre's `arm_r` is a staff. Nothing rides another part.
4. **Eyes** are `e` pixels inside `body` or `head` (listed in the baked `.json`), not an `eyes` part. The
   wraith's and the Bone Lord's flare, the ghoul's glare and all of the horror's eyes are code.
5. **Sizes and pivots.** Every canvas is the mock-up's own (18 to 64 px), not 24 / 32 / 64, and the ogre's
   pivot is not bottom centre. `category` follows `MonsterDef.size` and means nothing more here. The
   hover heights (`up`) and the Maw's 3 px sink are not in a sheet.
6. **Figures that are incomplete without code**: the Bone Lord's hands; the wraith's lamp; the deep
   horror's eyes; the Maw's lure; the Colossus's kiln fire and eye; the imp's flame; the spider's thread;
   the skeleton's rag; the ogre's crystal. The sheets hold none of these.
7. **Moves per monster**, not per body plan: seventeen poses, most with a wind-up and a strike on named
   parts; squash and lean are about the feet as in the rig, but the angles here are degrees.
8. **Things leave the canvas**: hands orbit 26 px either side of the heart, spikes and waves run along
   the floor, the lure hangs 24 px in front, the hound leaps 17 px, the bat swoops 16.
9. **Overlap.** A few pixels of one part lie under another (the Colossus's arm under its body). They are
   kept: they show when the part turns.

## Props, resource icons and the loot burst (not extracted)

Props, each a card `p_<id>` (1753), defined in the first `THINGS` table:

- `chest` (1548): 22x18, parts `body`, `lid`; a gold (`alt`) light.
- `locked_gate` (1554): 34x44, `body`; a gold light.
- `rune_seal` (1559): 30x32, `body`; a pale light.
- `rubble` (1564): 34x20, `body`; a pale light.
- `wanderer` (1569), "Hurt wanderer": 24x22, `body`, `lamp`; a gold light.
- `campfire` (1575), "Camp": 46x30, `tent`, `logs`; an ember light.

Resource icons, 16x16, one `body` part each, on a plain card (`plain: true`, 1754):

- `i_gold` (1583), gold. `i_glowcap` (1586), Mossy Hollow's light. `i_clay` (1589), the Claypits'.
  `i_bone` (1592), "Old bone", the Old Crypt's. `i_ember` (1595), ember on Ember Deep's light.

The loot burst, card `loot` (1755; code 1645, 1657-1667, 1738): a slime in Mossy Hollow is hit by a blue
streak at 1.72, flashes at 1.92, dies at 2.0 (the number "24", shake, a flash light, a halo, 14 goo), and
throws 6 gold coins and one glowcap that bounce, then fly to a gold counter at the top right, each landing
with a small flash; the slime dithers back in from 3.3.

## Unsure

- **The Slime King's crown.** "No gold crown" is read as "not gold": the crown is still there, in Mossy
  Hollow's light. If it was meant to go, delete the `[crown]` part and the three coin pixels' `r`/`d`.
- **The Maw's throat** in the area's light merges with its fangs (see `deep_maw_cmp.png`). `mid` or the
  dim light for `r` would keep the fangs apart; that is a redraw, so it is left as decided.
- **`_f<k>` names and one sheet per monster** are this folder's choice; a sheet per frame would work too.
- **Categories** (`monster_small` / `monster_large` / `boss`) are taken from `data/monsters/*.tres`.
