# 166 — The caves' things in Deepglow

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 142, 145, 165
- **Pull request:** [#168](https://github.com/zakpruitt/colony/pull/168)

## Intent

The caves' rock is in its area's colours and soft light (specs 142, 145), but what grows and stands
in them is still drawn in the master palette: brown stalagmites, orange torch flames, red mushrooms,
a red crate, yellow eyes in the dark. They are the warm daylight colours Deepglow takes out of the
game. The 22 ambience sheets have no approved design: Zak ruled (2026-12-04) that the lanes design
them in Deepglow themselves, as the monsters and caves are drawn, and he reworks them after his
playtest. This spec redraws them so a whole cave reads as one picture: black shapes, the area's
light catching their edges, and thin bright accents only where something glows.

## Requirements

The rule for every sheet: `palette = deepglow`; bodies in `fill` and `mid` (or the area's earth,
`<area>_0` to `<area>_3`, for what is part of the rock); what the light catches in the area's
`_light_dim`, `_light` and `_light_hot`, a pixel wide, on the side toward the room; what glows on its
own in the area's `_flora` or `_flora_2`; `gold` only on gold (coins, the vault's chest, the sparkle).
No outline. A sheet used in every area is drawn in Mossy Hollow's names and shown in each area's own
(by spec 165's swap, or baked per area: the lane's choice, said in the pull request); a sheet used in
one area only (roots, urn, crypt) is drawn in that area's names.

- **R1. Every sheet is Deepglow, with the same parts.** All 22 sheets under `assets/sprites/ambience/`
  (bedroll, bones, buried, campfire, chest, coins, column, crate, critters, crypt, crystal, eyes,
  mushroom, nest, puddle, roots, sparkle, stalactite, stalagmite, torch, urn, web) follow the rule
  above and keep every part's name and canvas size, so nothing that places them changes.
- **R2. Rock.** Stalactites, stalagmites and columns are dark shapes of the area's earth with the
  light along their lit edge and a dim tip; no brown. `buried`'s things are dark shapes a step lighter
  than the earth round them, a pixel of `_light_dim` on each.
- **R3. Growing things.** Mushrooms: dark stems; the caps that glow on their own glow in the area's
  flora colours, the others are dark with a light rim. Crystals glow in `_flora_2`. Roots are dark
  strands with the light on their tips. Webs are single `_light_dim` threads.
- **R4. Fire.** A torch is a dark bracket with its flame frames in the area's light (`_light` body,
  `_light_hot` core, a pixel of `white` at its heart); the deep stratum's teal frames become the same
  in Ember Deep's light. The torch's light (`AmbienceLight`) keeps its area tint. The cave's campfire
  (the START chamber's) burns in `ember` and `ember_hot`, the one warm thing in a cave, as the camp's
  fire does in the mock-up; its light leans to `ember` instead of `orange`.
- **R5. Things left behind.** Bedroll, bones, crate, nest, urn, the Old Crypt's pillars: dark shapes
  with the light on an edge (bones and eggs pale in `_light_dim`, not white). The vault's chest and
  coins carry `gold`; the vault's gleam (`AmbienceLight` "gleam") is `gold` instead of the master
  palette's yellow. A glowing prop's light takes its flora colour instead of a master-palette tint.
- **R6. In the dark.** `eyes` (a monster waiting unseen) are two pixels each of the area's
  `_light_hot`, not yellow; `sparkle` is `gold_hot` with a `white` centre; critters are black with
  one pixel of light (a beetle's back, a moth's wing edge).
- **R7. No master-palette colour is left in the caves' things.** No code under `game/ambience/` asks
  `Palette.color` for a colour: the lights' colours come from `Deepglow` (the party's light `white`,
  the camp's `ember`), and so do the motes' (`AmbienceMoteDraw`: dust in the area's `_light_dim`,
  drips in its `_light`, a fire's embers in `ember` and `ember_hot`). Today there are eleven such
  calls in five files.
- **R8. They look right.** The lane shoots a level of each of the four areas (one with the START
  chamber, one with a vault, one with a den, one deep enough for the teal stratum) at both rooms,
  crops the props 3x, and keeps the sheets under `.shots/166/`. A cave reads as one picture: nothing
  brighter than the heroes but flames, glowing caps and crystals, and gold.
- **R9.** `docs/style-bible.md` says how a cave's thing is drawn (the rule above, in a few lines), and
  `docs/wiki/levels.html` and `docs/wiki/gallery.html` show the new sheets, their copies baked into
  `docs/wiki/sprites/`. `docs/deepglow-roadmap.md` lists the 22 sheets as the lane's design, for Zak
  to rework.

## Interfaces

None new.

## Acceptance

In `tests/acceptance/test_166_the_caves_things_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_every_sheet_is_deepglow_with_the_same_parts` | Each of the 22 sheets parses as Deepglow; its parts and canvas size are those of `dev` (listed in the test); no colour outside the rule's names |
| R4 | `test_r4_fire` | A torch's flame frames hold only the area's light names and white; the START chamber's campfire's flames hold `ember` names; each torch's light is its area's tint |
| R5 | `test_r5_gold_and_glow` | Gold appears only in chest, coins and sparkle; the vault's gleam is `gold`; a glowing prop's light is its flora colour |
| R6 | `test_r6_eyes_in_the_dark` | The eyes' lit pixels are the area's `_light_hot` in each area |
| R7 | `test_r7_no_master_palette_in_the_caves` | Reads `game/ambience/`'s source: no `Palette.color(` call |
| R2, R3, R8 | none | The shots, in the lane's report |
| R9 | none | Zak reads the pages |

Tests that pin a cave thing's colour may follow (`test_101`, `test_097`, `test_099`, `test_123`, `test_145`
and any `test_0*` the lane finds): each changed assert listed in the pull request with why. Run
`python tools/art.py lint`, `check --only=art`, and the tests one at a time.

## Out of scope

- The quest props, the side paths' props and the doorway (specs 164, 165); the camp screen; loot.
- Where things are placed, how often, their lights' reach and flicker; the cave's rock tiles.
- Anything in `sim/` or `data/`.

## Paths

- `assets/sprites/ambience/*` (the `.px` and what `art.py bake` makes from it)
- `game/ambience/*.gd` (only colours, lights' tints, the teal frames' names and the swap)
- `game/world/unseen_eyes.gd` (only giving the eyes the shown area's swap, `PropLight.material`)
- `game/world/camp_view.gd` (only giving the rest camp's campfire and bedrolls the shown area's swap)
- `tests/acceptance/test_166_the_caves_things_in_deepglow.gd`, and its `.uid`
- Tests that pin a cave thing's colour, each changed assert listed in the pull request
- `docs/style-bible.md`, `docs/wiki/levels.html`, `docs/wiki/gallery.html`, `docs/wiki/sprites/`,
  `docs/deepglow-roadmap.md` (the list of lane-designed sheets only)

## Open questions

None.
