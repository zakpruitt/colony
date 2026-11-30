# 130 — The eight heroes in Deepglow

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 121, 123
- **Pull request:** [#129](https://github.com/zakpruitt/colony/pull/129)

## Intent

The eight hero figures Zak approved on the class sheet (pass ten, the Knight without its shield) come
into the game as they were drawn: a black figure with a few pixels of its class's colour, glowing by
spec 123. Each class is drawn as itself for the first time (the Ranger, Bard, Tinker and Witch Doctor
have borrowed another class's sprite until now), and the four old hero sheets go. What the mock-up
draws in code (trailing cloth, the rim light, the moving materials, each class's idle extras) is the
lanes after this one.

## Requirements

- **R1.** `assets/sprites/heroes/<id>.px` for `knight`, `rogue`, `mage`, `cleric`, `ranger`, `bard`,
  `tinker` and `witch_doctor` is, byte for byte, `specs/130-the-eight-heroes-in-deepglow/sheets/<id>.px`,
  baked. Not a pixel is redrawn. The art lint passes.
- **R2.** Every class is drawn as itself in the world: no class in `data/heroes/` names another in
  `looks_like`, and `World` gives each hero its own sheet.
- **R3.** A sheet's parts are drawn in the order the file lists them (these list `weapon` before `arm`,
  so the hand is over the grip; today's list it after), and the weapon still turns with the arm about
  the grip. The parts the rig has not met (`cape` on the Rogue and Ranger, `pet` on the Ranger, `drone`
  on the Tinker) stand where the sheet puts them and move as the body does: they lean, squash, mirror,
  flash and fall with it, and never turn on their own.
- **R4.** Everything a hero's body does today it does on the new sheets with nothing coming apart: idle,
  walk, strike, each of the eleven `AbilityDef.MOVES`, hit, fall and rise, sit at camp, climb a ladder.
  The canvas pivot of the new sheets is 15,31 (today's is 16,31): the feet stand on the same floor
  pixel and hold the same spacing in the formation as today.
- **R5.** A hero's bounds, used for numbers, bubbles, marks and bars over its head, come from the new
  sheet: a chat bubble, a mark and a bar clear the Mage's hat, the tallest figure. A damage number
  starts where it does today (a share of the canvas height, which is still 32) and is not moved.
- **R6.** A class's picture in the hero frames, the hero window, the roster card, the Heroes tab and
  the tally is made from its hero sheet, not from the hand-cropped portraits of `hud_icons`: the
  sheet's parts composed at rest, and from that the 16x16 pixels centred on the head part's opaque
  pixels (kept inside the canvas, and moved as little as it takes to hold every coloured pixel of the
  head: the Mage's hat tip). It is made once a class and kept. Every one of the eight classes
  has one; the boxes and the layout stay as they are. `hud_icons` keeps its sheet and its `skull` and
  `coin`; its four portraits are no longer read.
- **R7.** A hero on a Deepglow sheet is in the glow and above the darkness (spec 123's rule, now true of
  real heroes), still flashes white when hit, and still takes a status's tint.
- **R8.** The wiki follows: the eight baked sheets are in `docs/wiki/sprites/`, `heroes.html`,
  `gallery.html` and `index.html` show them, and no page says a class "is drawn as" another.

## Interfaces

```gdscript
# game/ui/hero_portrait.gd
class_name HeroPortrait
extends RefCounted
const SIZE: int = 16
## The head of the class's figure at rest, cut from its hero sheet. Made once a class.
static func of(class_id: StringName) -> Texture2D
```

`HeroClassDef.looks_like` and `look()` stay (the field is empty for every class); removing
them is the round's last lane.

## Acceptance

In `tests/acceptance/test_130_the_eight_heroes_in_deepglow.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_sheets_are_the_approved_ones` | Each of the eight `.px` equals its copy in the spec folder; each `.json` names the Deepglow palette |
| R2 | `test_r2_every_class_is_drawn_as_itself` | For each id of `Content.hero_class_ids()`: `look()` is its own id and the sprite `World` makes uses `heroes/<id>.png` |
| R3 | `test_r3_parts_in_file_order_and_extras_ride_the_body` | The Knight's `arm` draws over its `weapon`; turned, the weapon's grip stays on the arm; the Tinker's `drone` and the Ranger's `pet` and `cape` keep their place on the body through a lean and a mirror and have no turn |
| R4 | `test_r4_every_move_on_every_class` | For each class, each state and each move played to its end: every part back at rest within a pixel, none left turned; the feet's floor pixel and the formation's spacing as on `dev` |
| R5 | `test_r5_bubbles_clear_the_tallest_hat` | The Mage's bounds top is its hat's top row; a bubble for it starts above that; a damage number's start is as on `dev` |
| R6 | `test_r6_pictures_come_from_the_hero_sheet` | For each of the eight classes `HeroPortrait.of` gives a 16x16 picture holding the head's coloured pixels, the same object on a second ask; the frame, the hero window, the roster card and the tally show it; a box's size is as on `dev` |
| R7 | `test_r7_they_glow_flash_and_tint` | A real knight in a `Main` is on the glow layer at `World.DEEPGLOW_Z`; a hit sets the flash; burning sets the tint |
| R8 | none | Zak reads the pages |

For Zak's playtest: the lane shoots the four starting heroes in a fight and all eight side by side (a
throwaway scene), at both rooms, enlarges them 3x, looks, and says what it saw: do they read against
today's brown caves; is any figure lost in a dark room.

## Out of scope

- Redrawing or tidying any figure, or adding the Knight's shield back.
- Trailing cloth, the rim light, darker caves, the moving materials, eye blinks, the drone's bob, the
  pet's own stance, weapon-tip lights, idle sparks and notes: later lanes. If a black figure is hard to
  see in a dark room, say so in the report; do not light it here.
- Monsters, summons (`placeholder` stays), effects, tiles, UI sprites.
- Removing `looks_like`, the master palette or the outline rule.
- The ability pictures and anything about paths or abilities.

## Paths

- `assets/sprites/heroes/` (four sheets replaced, four added, with `.png`, `.json`, `.png.import`)
- `data/heroes/ranger.tres`, `bard.tres`, `tinker.tres`, `witch_doctor.tres` (`looks_like` only)
- `game/entities/character_sprite.gd`, `game/entities/character_moves.gd`, `game/world/sprite_bounds.gd`
- `game/world/world.gd` (the one line that asks for a look)
- `game/ui/hero_portrait.gd`, and its `.uid`
- `game/ui/frame/hero_frame_view.gd`, `game/hud/hud.gd`, `game/ui/windows/hero_window.gd`,
  `game/ui/windows/roster_card.gd`, `game/ui/windows/tally_window.gd` (only where one shows a class's
  picture or reads `look()`; spec 127's lane is in `hero_window.gd` too, so touch only those lines)
- `game/art/gallery.gd`, `game/entities/character_demo.gd`
- `tests/acceptance/test_130_the_eight_heroes_in_deepglow.gd`, and its `.uid`
- Tests that pin a hero sheet's parts, pivots, pixels or colours, or a class's borrowed look, may follow
  the new sheets: `test_002`, `test_007`, `test_013`,
  `test_026`, `test_034`, `test_045`, `test_060`, `test_061` (only the assert that compares a class's
  picture with `hud_icons`' part, which now expects `HeroPortrait.of`),
  `test_123` (its "a master-palette character does not glow" asserts move from the knight to a monster), `test_020`, `test_028`, `test_100`, `test_112`,
  `test_113`, `test_114`, `test_117_the_ranger`, `test_118_the_bard`, `test_119_the_tinker`,
  `test_120_the_witch_doctor`, `tests/unit/lively_moves_test_base.gd`, `tests/colony_test.gd`,
  `tools/tests/test_art.py`, `tools/tests/test_007_part_pivots.py` (the lane lists each assert it changed
  and why; an assert about how a body moves is kept and re-pinned, not dropped)
- `docs/wiki/sprites/`, `docs/wiki/heroes.html`, `docs/wiki/gallery.html`, `docs/wiki/index.html`,
  `docs/style-bible.md`

## Open questions

None.
