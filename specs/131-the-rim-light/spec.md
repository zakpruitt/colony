# 131 — The rim light on a Deepglow hero

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 130
- **Pull request:** [#130](https://github.com/zakpruitt/colony/pull/130)

## Intent

Spec 130 put the eight black figures in the game. Side by side they read; in formation the four merge
into one dark shape, and a head in a hero frame is a few coloured pixels in a dark box. The mock-up
Zak approved solves this with a rim light: the outline of each figure is lifted a little, in its own
class's colour, and its top edges catch the cave's light. This spec brings that rim, worked out once
per class and area, so it costs nothing while the game runs.

## Requirements

- **R1.** A hero on a Deepglow sheet is drawn with a rim. Take the figure composed at rest (every part
  at its place). A dark pixel of it (its brightest channel 0.5 or less: `fill`, `mid`, a `_dim`) that
  has an empty pixel beside it (left, right, above or below, in the composed figure, the canvas edge
  counting as empty) is drawn at least as bright, channel by channel, as its class's colour times
  `EDGE` (0.3, tunable). If the pixel above it is empty it is also at least as bright as the area's
  fifth cave colour (`Deepglow.ramp(area)[4]`) times `TOP` (0.8, tunable). A lit pixel (brightest
  channel above 0.5) and a pixel inside the figure are as the sheet has them.
- **R2.** Two heroes that overlap in the formation can be told apart: where the Knight stands in front
  of the Rogue, the Knight's outline pixels differ from the Rogue's pixels behind them.
- **R3.** The rim is on the parts as they move: it turns, leans, mirrors, flashes white and takes a
  status's tint with the part it is on. Nothing is worked out per frame or per event: a class's rimmed
  parts are made once for an area and kept, and made again only when the area changes.
- **R4.** The shape is untouched: no pixel becomes opaque or empty, so a hero's bounds, its feet on the
  floor, the lift of spec 130 and every pose are as they were.
- **R5.** A class's picture (`HeroPortrait.of`) is cut from the rimmed figure, with the edge rim only
  (no area's top light), so a head shows its outline in the frame's box, the hero window, the roster
  card, the Heroes tab and the tally.
- **R6.** A sheet that is not a hero's (the made-up figure of the `glow` moment, every monster, every
  summon) gets no rim in this spec, and a master-palette sheet never does.
- **R7.** The wiki's technical page says in two or three plain sentences what the rim is and why.

## Interfaces

```gdscript
# game/art/deepglow_rim.gd
class_name DeepglowRim
extends RefCounted
const EDGE: float = 0.3
const TOP: float = 0.8
## The parts of [param sheet] with the rim drawn in, by part name. [param top] is the light its top
## edges catch; black for none. Made once for each sheet and pair of colours, then kept.
static func parts(sheet: PixelSheet, edge: Color, top: Color) -> Dictionary[StringName, Texture2D]
```

How a hero's sprite learns its area is the lane's to choose, with as few lines in `game/world/world.gd`
as it takes (the file has little room).

## Acceptance

In `tests/acceptance/test_131_the_rim_light.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_outline_is_lifted` | For each of the eight classes in Mossy Hollow: every dark outline pixel of the composed figure is at least the class colour times `EDGE`; one with nothing above it at least the cave colour times `TOP`; lit pixels and inside pixels equal the sheet's |
| R2 | `test_r2_two_heroes_can_be_told_apart` | In a `Main`, where the Knight's outline overlaps the Rogue, the colours differ |
| R3 | `test_r3_made_once_and_rides_the_part` | A second ask gives the same textures; a fight of ten seconds makes none; another area gives others; a turned arm draws its rimmed texture; a hit still flashes |
| R4 | `test_r4_the_shape_is_untouched` | For each class and part: the alpha of the rimmed texture equals the sheet's; `SpriteBounds` answers as on `dev` |
| R5 | `test_r5_the_picture_has_its_outline` | `HeroPortrait.of(&"knight")` has outline pixels at the class colour times `EDGE` and none of an area's top light |
| R6 | `test_r6_others_get_none` | A slime's, a summon's and the `glow` moment's figure draw their sheet's own textures |
| R7 | none | Zak reads the page |

For Zak's playtest: the lane shoots the four starting heroes standing in formation and all eight side
by side, in Mossy Hollow and one other area, at both rooms, and the hero frames; crops, enlarges 3x,
looks, and says what it saw: can the four be told apart; does a head read in its frame; does the rim
look like light or like an outline drawn on.

## Out of scope

- Light from lamps, weapon tips or effects on the rim (the mock-up's third rule), darker caves, the
  trailing cloth, the moving materials, idle extras: later lanes.
- Monsters and summons: their lanes give them a rim with their own colours through the same function.
- Changing a sheet, a pose, the lift, the glow's strengths or a frame's box.
- A shader that finds edges while the game runs.

## Paths

- `game/art/deepglow_rim.gd`, and its `.uid`
- `game/entities/character_sprite.gd`, `game/ui/hero_portrait.gd`
- `game/world/world.gd` (only what tells a hero's sprite its area)
- `tests/acceptance/test_131_the_rim_light.gd`, and its `.uid`
- Tests that compare a hero's part texture or picture with the sheet's own may follow:
  `test_130_the_eight_heroes_in_deepglow.gd`, `test_123_deepglow_glow.gd`, `test_007`, and any test the
  lane finds failing for that one reason (it lists each assert it changed and why)
- `docs/wiki/technical.html`, `docs/architecture.md`, `docs/style-bible.md`

## Open questions

None.
