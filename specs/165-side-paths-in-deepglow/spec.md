# 165 — The side paths' gates, caches and doorways in Deepglow

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 164
- **Pull request:** [#166](https://github.com/zakpruitt/colony/pull/166)

## Intent

Spec 164 redraws the quest props as dark shapes in the area's light. The other props a party meets
are the side paths' gates (a locked gate, a fall of rubble, a rune seal, a hidden crack), the cache
at a side path's end, and the doorway to the next stage. They are master-palette sprites too. This
spec redraws them by the same rule ("props are pale like monsters; anything you can gain from
carries gold"). The world mock-up has approved designs for the locked gate (dark bars, a lock that is
the only gold in the room), the rubble (a dark heap with glowcaps on it, so you can find it in the
dark) and the rune seal (a round stone with six runes); the hidden crack, the cache and the doorway
are the lane's design (Zak reworks them after his playtest).

## Requirements

- **R1. Deepglow sheets.** `assets/sprites/props/locked_gate.px`, `rubble.px`, `rune_seal.px`,
  `hidden_crack.px`, `cache.px` and `doorway.px` are Deepglow sheets drawn by spec 164's rule (`fill`
  and `mid`, Mossy Hollow's light names for what the light catches, gold only where something can be
  gained). Each keeps its parts' names (`closed` and `open`; the doorway's `doorway`).
- **R2. The approved designs.** The locked gate's `closed` is the mock-up's gate (its rows in
  `specs/164-quest-props-in-deepglow/sheet/locked_gate.px`), its lock gold; `open` is the same gate
  ajar. The rubble's `closed` is the mock-up's heap with its glowcaps; `open` the stones cleared to
  the sides, the caps still on them. The rune seal's `closed` is the mock-up's round stone with its six
  runes lit faintly in the light (drawn into the sheet: the mock-up draws them in code); `open` the
  stone split and dark. A sheet may change size to fit the design (its pivot stays at its feet); the
  lane checks the gate still closes its passage as it does on `dev`.
- **R3. The lane's designs.** The hidden crack: a dark seam in the rock with the light catching its
  edges, widened to a way through when open. The cache: a dark strongbox with a gold seam under its
  lid and a gold lock while full; open, the lid back and no gold. The doorway: a dark opening framed
  by stones whose edges catch the light.
- **R4. In the area's light.** Each shows in the light of the area it stands in, by the same swap
  spec 164 gives the quest props (used, not copied: if it has to move out of `QuestLooks` to be shared,
  it moves into a small class of its own and both callers use it). Mossy Hollow needs no swap.
- **R5. Nothing else about side paths changes.** Where a gate, a cache and a doorway stand, when a
  gate is closed or open, the draughty crack's motes, the glint on a full cache out of the light, the
  gate's tip under the mouse and the worker beside the gate are as on `dev`. The cache's glint takes
  its gold.
- **R6. They look right.** The lane shoots a level with each gate kind, a full and an empty cache and
  a doorway, in each of the four areas, at both rooms, crops each 3x, and keeps the sheets under
  `.shots/165/`. A gate reads as a dark shape against the back wall; gold shows only on the locked
  gate's lock and a full cache.
- **R7.** `docs/wiki/levels.html` (side paths) and `docs/wiki/gallery.html` show the new sheets,
  their copies baked into `docs/wiki/sprites/`.

## Interfaces

None new beyond R4's move, if it is needed: the class's name and its one function are the lane's,
listed in the pull request.

## Acceptance

In `tests/acceptance/test_165_side_paths_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_deepglow_sheets_with_the_same_parts` | Each of the six sheets parses as Deepglow with exactly its parts; only the allowed colour names; gold only in the locked gate's and the cache's `closed` |
| R2 | `test_r2_the_approved_designs` | The locked gate's `closed` holds the mock-up's rows; the rubble's `closed` the mock-up's heap; the rune seal's `closed` holds six groups of light pixels round its middle and `open` none lit |
| R4 | `test_r4_in_the_areas_light` | A gate, a cache and a doorway shown in each of the four areas: no material in Mossy Hollow, the area's swap in the others, the same object the quest props use for that area |
| R5 | none new | Tests 094, 095, 096, 097, 099, 101 and 123 pass unedited, but for an assert on a sheet's size or colour, each listed in the pull request |
| R3, R6 | none | The shots, in the lane's report |
| R7 | none | Zak reads the pages |

Run `python tools/art.py lint` and `python tools/dev.py check --only=art` after baking, and the tests
above one at a time.

## Out of scope

- The quest props (spec 164), the cave's ambience sheets, the camp, loot.
- The mock-up's moving extras: the gate rattling and throwing sparks when tried, the rubble shaking
  and shedding stones, the seal's runes lighting in order and its stone turning, a pool of light
  under a prop. A later spec.
- `SideProps`' placing and states, `LabyrinthView`'s doorway places; anything in `sim/` or `data/`.

## Paths

- `assets/sprites/props/locked_gate.*`, `rubble.*`, `rune_seal.*`, `hidden_crack.*`, `cache.*`,
  `doorway.*`
- `game/world/side_props.gd`, `game/world/labyrinth_view.gd` (only where a doorway's or a gate's
  sprite is given its material), `game/world/prop_glints.gd` (the cache's glint colour),
  `game/world/quest_looks.gd` and a new small class beside it, with its `.uid` (only R4's move)
- `tests/acceptance/test_165_side_paths_in_deepglow.gd`, and its `.uid`
- `tests/acceptance/test_094_*.gd`, `test_095_*.gd`, `test_096_*.gd`, `test_097_*.gd`,
  `test_099_*.gd`, `test_101_*.gd`, `test_123_*.gd`, `tests/support/side_path_fixture.gd`: only an
  assert on a sheet's size or colour, each listed in the pull request
- `docs/wiki/levels.html`, `docs/wiki/gallery.html`, `docs/wiki/sprites/`

## Open questions

None.
