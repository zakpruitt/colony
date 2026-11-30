# 122 — Deepglow colours the game can ask for

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 121
- **Pull request:** [#124](https://github.com/zakpruitt/colony/pull/124)

## Intent

Spec 121 put the Deepglow colours in `assets/style/deepglow.txt` for the art tool. The game cannot read
them yet, and its class colours live in two code tables that disagree (`TallyWindow.CLASS_BARS`,
`PathColours.COLOURS`). This spec gives the game one place to ask "what is the Knight's colour" and "what
is Mossy Hollow's light", answered from that file, so the light, the heroes, the monsters and the windows
that follow all take the same colours. Nothing on screen changes.

## Requirements

- **R1.** Nothing the game does or shows changes: no file under `game/` other than the new one is edited.
- **R2.** `Deepglow.colour(name)` gives the colour of that name in `deepglow.txt`. An unknown name is an
  error that names it and returns magenta, as `Palette.color` does.
- **R3.** `Deepglow.of_class(class_id)` gives that class's three colours: its own (`<id>`), its hot
  (`<id>_hot`) and its dim (`<id>_dim`). Every hero class in `data/heroes/` has all three in the file.
- **R4.** `Deepglow.of_area(area_id)` gives that area's light the same way (`<id>_light`,
  `<id>_light_hot`, `<id>_light_dim`), and `Deepglow.ramp(area_id)` its eight cave colours from darkest
  (`<id>_0`) to lightest (`<id>_7`), each no darker than the one before. `Deepglow.flora(area_id)` gives
  its two glow colours (`<id>_flora`, `<id>_flora_2`). Every area in `data/areas/` has all of them.
- **R5.** A class or area with no colours in the file is an error that names the first missing line, and
  the answer is all magenta, so a new class without colours shows on screen at once.
- **R6.** The file is read once, however many times the game asks.
- **R7.** `docs/style-bible.md` says that a new class or area adds its lines to `deepglow.txt`, and
  `docs/standards.md` lists it under what to extend when adding either.

## Interfaces

```gdscript
# game/art/deepglow.gd
class_name Deepglow
extends RefCounted
const PATH: String = "res://assets/style/deepglow.txt"
const RAMP_STEPS: int = 8

static func colour(colour_name: StringName) -> Color
static func of_class(class_id: StringName) -> DeepglowTone
static func of_area(area_id: StringName) -> DeepglowTone
static func ramp(area_id: StringName) -> PackedColorArray
static func flora(area_id: StringName) -> PackedColorArray

# game/art/deepglow_tone.gd
class_name DeepglowTone
extends RefCounted
var colour: Color
var hot: Color
var dim: Color
```

## Acceptance

In `tests/acceptance/test_122_deepglow_colours.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | none | The pull request's diff under `game/` is the two new scripts and their `.uid` files |
| R2 | `test_r2_a_colour_by_name` | `knight` is `ff7a2c` and `fill` is `0b0a14`; an unknown name gives magenta and one error naming it |
| R3 | `test_r3_every_class_has_its_three_colours` | For each id of `Content.hero_class_ids()`: three colours, none magenta, the hot lighter and the dim darker than the colour |
| R4 | `test_r4_every_area_has_its_light_ramp_and_flora` | For each id of `Content.area_ids()`: a tone, eight ramp colours rising in brightness, two flora colours, none magenta |
| R5 | `test_r5_a_class_without_colours_is_loud` | `of_class(&"nobody")` gives three magentas and an error naming `nobody` |
| R6 | `test_r6_the_file_is_read_once` | After a first ask, `Deepglow.loads` is 1 and stays 1 over a hundred asks |
| R7 | none | Zak reads the two pages |

## Out of scope

- Using the colours anywhere: `TallyWindow.CLASS_BARS`, `PathColours`, `AmbienceMood`'s hues and every
  `Palette.color` call stay as they are. Each later lane switches what it redraws.
- Colour fields on `HeroClassDef` or `AreaDef`: the file's names carry the link.
- Changing `deepglow.txt` or `Palette`.

## Paths

- `game/art/deepglow.gd`, `game/art/deepglow_tone.gd`, and their `.uid` files
- `tests/acceptance/test_122_deepglow_colours.gd`, and its `.uid`
- `docs/style-bible.md`
- `docs/standards.md`

## Open questions

None.
