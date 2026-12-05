# 164 — The quest props in Deepglow

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 142, 144
- **Pull request:** [#163](https://github.com/zakpruitt/colony/pull/163)

## Intent

Every fighter and every cave is a Deepglow figure now, but the five quests a party stops for (the
locked chest, the stuck door, the rune stone, the tripwire, the hurt wanderer) and the little things
lying round them are still master-palette sprites: brown wood and grey stone, outlined, lit like a
daylight game. They are the brightest, busiest things in a dark room, and they should be the
opposite. The world mock-up's rule is "props are pale like monsters; anything you can gain from
carries gold": a black shape, picked out in the area's light, with gold only where there is
something to gain. This spec redraws the quest props and their dressing that way. The mock-up has
approved designs for the chest and the wanderer, and its rune seal gives the rune stone its look;
the door, the tripwire and the dressing have no design, and the lane draws them in the same style
(Zak reworks them after his playtest).

## Requirements

- **R1. Deepglow sheets.** `assets/sprites/props/chest.px`, `door.px`, `stone.px`, `wire.px`,
  `wanderer.px` and `quest_dressing.px` are Deepglow sheets (`palette = deepglow`): `fill` and `mid`
  for the body, an area's `_light`, `_light_hot` and `_light_dim` for what the light catches, and
  `gold`, `gold_hot` and `gold_dim` only where something can be gained (the chest's seam and lock,
  the wanderer's lamp, coins and a key in the dressing). No outline, no other colour. Each keeps its
  parts' names (every look, every state, the stone's `rune_1` to `rune_4` overlays, the wanderer's
  walk frames), so `QuestLooks.LOOKS`, `WAITING` and `DONE` are unchanged.
- **R2. The approved designs.** The first look of the chest (`plain`) is the mock-up's chest, its
  lid shut for `locked` and raised on its hinge for `open`, the gold seam under the lid brighter when
  open. The first look of the wanderer (`hooded`) is the mock-up's wanderer by its gold lamp, sitting
  for `hurt`; the lane draws it standing and walking in the same shape. The first look of the stone
  (`tall`) takes the mock-up's rune seal: a dark stone on a short base with a ring cut near its edge,
  its runes lit in the light's hot shade one by one in the overlays and all at once in `lit`. The
  mock-up's sheets are in this folder (`sheet/`); their rows are used as they are, sizes may grow to
  fit (a part's pivot stays at its feet).
- **R3. The other looks.** The second and third looks of each quest are drawn by the lane as
  variations of the first in the same size and style (a banded chest and a round-lidded coffer; a
  miner and a pilgrim; a squat and a cracked stone), so a level still shows each quest a few ways. The
  door's three looks and the tripwire's three are the lane's design: a dark door in a frame of dark
  stone with the light along its edges; a thin wire in the light's hot shade between two dark posts,
  with bells, or to a dark dart box. The dressing's fifteen pieces are small dark things with a pixel
  or two of light (gold for coins and the key).
- **R4. In the area's light.** A prop and its dressing show in the light of the area they stand in:
  the sheets are drawn in Mossy Hollow's light names and `QuestLooks.material()` swaps those to the
  area's own (the existing swap shader, keyed by area). Mossy Hollow needs no swap. The wood tints
  (`WOOD_TINTS` and the stone's and wanderer's tints) go: a quest's look and mirroring still vary
  by room as before, and `tint` is removed or always 0.
- **R5. Nothing else about quests changes.** Where a prop stands, its states, the runes lit by
  quarters, the wanderer walking off, the glint out of the light (`PropGlints`), the bar, the
  workers' poses, the dressing's places and the area map are as on `dev`. The glint takes the
  prop's gold if it has any, else the area's light hot shade.
- **R6. They look right.** The lane shoots a room holding each quest, waiting and done, in each of
  the four areas, at both rooms, crops each prop 3x, and keeps the sheets under `.shots/164/`. A
  prop reads as a dark shape against the back wall (not lost in it: the back wall is lighter than
  the rock); its light pixels are few and thin; gold shows only on the chest, the wanderer's lamp
  and the coin and key pieces.
- **R7.** `docs/style-bible.md` says how a prop is drawn in Deepglow (a line or two, with the gold
  rule), and `docs/wiki/levels.html` (where quests are described) and `docs/wiki/gallery.html`
  show the new props, their copies baked into `docs/wiki/sprites/`.

## Interfaces

None new. `QuestLooks.material()` keeps its name and returns the area's swap (or null in Mossy
Hollow). `QuestLooks.choose` keeps its signature.

## Acceptance

In `tests/acceptance/test_164_quest_props_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_deepglow_sheets_with_the_same_parts` | Each of the six sheets parses as Deepglow; its parts are exactly the names `QuestLooks` and `QuestProps` ask for (every look's waiting and done part, the runes, the walk frames, every dressing piece); its colours are only the allowed names, and gold appears only in the chest's, the wanderer's and the coin and key pieces |
| R2 | `test_r2_the_approved_designs` | The chest's `plain_locked` holds the mock-up's body and lid rows (read from `sheet/chest.px`); `plain_open`'s lid is higher; the wanderer's `hooded_hurt` holds the mock-up's rows; the stone's rune overlays light more pixels one after the other |
| R4 | `test_r4_in_the_areas_light` | A prop shown in each of the four areas: in Mossy Hollow no material; in the others a material whose swaps take each Mossy Hollow light name to that area's; a dressing piece the same; two rooms still differ in look or mirroring |
| R5 | none new | Tests 028, 101 and 106 pass; asserts that pinned a wood tint follow R4 (each listed in the pull request) |
| R3, R6 | none | The shots, in the lane's report |
| R7 | none | Zak reads the pages |

Run `python tools/art.py lint` and `python tools/dev.py check --only=art` after baking; run tests
028, 101, 106 and 058 one at a time.

## Out of scope

- The side paths' gates, caches and doorway (`locked_gate`, `rubble`, `rune_seal`, `hidden_crack`,
  `cache`, `doorway`): spec 165.
- The cave's ambience sheets, the camp, loot, coins flying to the purse.
- A pool of light under a prop, light pouring from an opened chest, a ring passing over a mended
  wanderer, sparks: the props' moving extras in the mock-up are a later spec.
- `QuestProps`' placing, states and timing; anything in `sim/` or `data/`.

## Paths

- `assets/sprites/props/chest.*`, `door.*`, `stone.*`, `wire.*`, `wanderer.*`, `quest_dressing.*`
  (the `.px` and what `art.py bake` makes from it)
- `game/world/quest_looks.gd`, `game/world/quest_props.gd` (only where a tint or a colour is read),
  `game/world/prop_glints.gd` (the glint's colour)
- `game/ambience/ambience_clearings.gd` (only if it reads a tint)
- `tests/acceptance/test_164_quest_props_in_deepglow.gd`, and its `.uid`
- `tests/acceptance/test_106_the_quest_stage.gd`, `tests/acceptance/test_028_seeing_side_quests.gd`,
  `tests/acceptance/test_101_what_stands_in_a_cave.gd`: only asserts on a tint or a sheet colour,
  each listed in the pull request
- `docs/style-bible.md`, `docs/wiki/levels.html`, `docs/wiki/gallery.html`, `docs/wiki/sprites/`

## Open questions

None.
