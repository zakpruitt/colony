# 167 — The camp in Deepglow

- **Status:** provisional
- **Milestone:** M10
- **Depends on:** 166
- **Pull request:** —

## Intent

When the party rests, `CampView` lays a campfire and two bedrolls on the floor and sits the heroes
round it. Spec 166 redraws the campfire and bedroll sheets in Deepglow; this spec makes the rest the
picture the world mock-up approved ("Camp": "the fire is ember coral and the pennant is gold: the one
warm place in the game, so going home looks like going home"): a dark tent behind the fire with a
gold pennant on its pole, the logs dark, the fire in ember, sparks drifting up, and the puffs of
setting up and packing in Deepglow colours.

## Requirements

- **R1. The tent.** While the party rests, a dark tent (the mock-up's, its rows in
  `specs/164-quest-props-in-deepglow/sheet/campfire.px`, part `tent`, as a new Deepglow sheet
  `assets/sprites/props/camp.px` with a `tent` part) stands past the sitting heroes on the side away from
  the room's nearer wall (centred over that side's bedroll: 11 pixels from the fire, as the mock-up
  has it, the black heroes sat in front of the black tent and it could not be seen), wholly inside
  the room's floor, drawn behind the fire and under the heroes, on the floor line. It goes up with the setting up (it is shown
  from the moment the bedrolls start to unroll, rising from the floor over the first half of
  `CAMP_SETUP`) and comes down with the packing. A rest seen whole at once shows it whole.
- **R2. The pennant.** A gold pennant waves at the top of the tent's pole: a one-pixel `fill` pole six
  pixels high and a flag seven pixels long in `gold` with a `gold_hot` edge, waving as the mock-up's
  does (each column of the flag offset by up to a pixel on a sine of time and its distance from the
  pole), drawn by code over the tent, under the darkness like the tent.
- **R3. The fire.** The camp's logs and flames are spec 166's campfire sheet (flames in `ember` and
  `ember_hot`); its light keeps its reach and leans to `ember`. While the fire burns, sparks rise from
  it now and then (about nine a second, as the mock-up's), each a pixel of `ember` going to
  `ember_hot`, drifting up and slightly aside for about a second, passing effects in `World.fx` and
  started only while the world is not catching up (a spark has no event to ask
  `World.may_animate` about); the sparks in flight are removed when it catches up.
- **R4. Deepglow puffs.** The setting up's dust and the packing's smoke are in Deepglow colours (the
  area's `_light_dim` for dust, `mid` and the area's `_light_dim` for smoke), not `Palette`'s.
- **R5. Nothing else about the camp changes.** Where heroes sit and face, the bedrolls' places and
  unrolling, the timings, a hero fielded in another's place, and test 102 are as on `dev`.
- **R6. It looks right.** The lane shoots a rest in each of the four areas, setting up, whole and
  packing, at both rooms, crops the camp 3x, and keeps the sheets under `.shots/167/`. The camp is the
  one warm place on the screen; the tent reads as a dark shape against the back wall; the heroes in
  front of it are not hidden by it.
- **R7.** `docs/wiki/camp.html` (or `loop.html`, wherever resting is described) says what a rest looks
  like; `docs/wiki/gallery.html` shows the tent, its copy in `docs/wiki/sprites/`.

## Interfaces

None new. What R2's test reads of the pennant is the lane's, and must cost nothing each frame it
is drawn (no container filled per pixel in `_draw`).

## Acceptance

In `tests/acceptance/test_167_the_camp_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_tent_goes_up_and_comes_down` | A rest heard as it starts: no tent, then a tent rising, then whole; packing: gone after `CAMP_PACK`; a rest seen late: whole at once; the tent stands behind the fire, on the floor line, on the side away from the nearer wall |
| R2 | `test_r2_a_gold_pennant` | While resting the camp's recorded drawing holds `gold` pixels at the pole's top, in different rows a moment later |
| R3 | `test_r3_ember_fire_and_sparks` | The fire's frames are the ember ones; sparks rise while it burns, none while catching up or when not allowed to animate; none after the fire is out |
| R4 | `test_r4_deepglow_puffs` | Every puff of setting up and packing is a Deepglow colour |
| R5 | none new | Test 102 passes unedited |
| R6 | none | The shots, in the lane's report |
| R7 | none | Zak reads the pages |

## Out of scope

- The camp window (the shop, the roster): it is part of the HUD and windows, a later round.
- The START chamber's campfire in the cave (spec 166), the bedrolls' and fire's sheets (spec 166).
- Anything in `sim/` or `data/`.

## Paths

- `assets/sprites/props/camp.*` (new)
- `game/world/camp_view.gd`
- `tests/acceptance/test_167_the_camp_in_deepglow.gd`, and its `.uid`
- `tests/acceptance/test_076_one_pool_for_effects.gd` (only if a new function that asks
  `World.catching_up()` must be listed in its `CLEARING`)
- `tests/support/` (a helper a second test already has, moved to its fixture)
- `docs/wiki/camp.html`, `docs/wiki/loop.html`, `docs/wiki/gallery.html`, `docs/wiki/sprites/`

## Open questions

None.
