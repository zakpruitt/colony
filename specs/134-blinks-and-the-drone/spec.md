# 134 — Blinking eyes, the Tinker's drone and its lamp

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 133
- **Pull request:** [#133](https://github.com/zakpruitt/colony/pull/133)

## Intent

Three small signs of life from the approved class sheet that a still sprite cannot hold: every hero
with eyes blinks now and then; the Tinker's drone hovers on its own beside it, its blades spinning,
instead of being glued to its body; and the lamp on the Tinker's pack blinks. They are the cheap half
of the sheet's idle extras; each class's sparks, stars and notes are the lane after.

## Requirements

- **R1.** The art tool records where a Deepglow sheet's eyes are. In a Deepglow `.px`, the symbols `e`
  and `E` are eyes (the eight hero sheets already use them so); baking writes each part's eye pixels
  into the sheet's `.json` as `"eyes": { "<part>": [[x, y], …] }`, in canvas pixels, leaving the key
  out for a sheet with none. The `.px` files and the `.png` files do not change; the eight hero
  `.json` files are baked again. `PixelSheet` gives the game the list.
- **R2.** A hero with eyes blinks: its eye pixels show the Deepglow `fill` for 0.11 s, then its eyes
  again, once every 3.1, 3.7 or 4.3 seconds (fixed for a hero, by its place among the sprites made),
  each hero starting at its own moment so the party does not blink together. The blink rides the part
  it is on through every pose and mirror. The Tinker, whose sheet has no eyes, never blinks.
- **R3.** A hero does not blink while it is flashing white from a hit or lying fallen, and its eyes
  are open when either ends.
- **R4.** The Tinker's drone hovers on its own: it stays at its place beside the Tinker (the sheet's,
  mirrored with the facing), rises and sinks by a whole pixel or two (`round(2 sin(3.2 t))`), and does
  not lean, squash or lift with the body. It still flashes white with a hit, takes a status's tint,
  hides when the hero is hidden, and falls and lies with a fallen Tinker.
- **R5.** The drone's blades spin: one row of pixels above the drone, in the Tinker's colour, shows
  all seven pixels (canvas x 1 to 7) on one frame and four (x 2, 3, 5, 6) on the next, changing 22
  times a second, and bobs with the drone.
- **R6.** The Tinker's pack lamp blinks: the lit pixel at canvas 7,14 of its body shows `tinker_dim`
  for 1.0 s of every 1.3 s and its own colour for the other 0.3 s. It rides the body through every pose.
- **R7.** None of it changes a hero's bounds, its picture (`HeroPortrait`), the lift of spec 130 or the
  ribbon, and none of it works while `World.catching_up()` or costs an allocation a frame; a redraw is
  asked for only on a frame where something drawn changed (a blink starting or ending, the blades'
  step, the lamp's switch, the drone's bob moving a pixel).
- **R8.** The wiki's heroes page says so in a sentence each.

## Interfaces

```gdscript
# game/art/pixel_sheet.gd
## The eye pixels of [param part], in canvas pixels; empty for a part with none.
func eyes(part: StringName) -> Array[Vector2i]

# game/entities/hero_life.gd
class_name HeroLife
extends Node2D
const BLINK: float = 0.11
const BLINK_EVERY: Array[float] = [3.1, 3.7, 4.3]
const DRONE_BOB: float = 2.0
const BLADES_PER_SECOND: float = 22.0
const LAMP: Vector2i = Vector2i(7, 14)
## True while the eyes are shut.
func blinking() -> bool
```

`CharacterSprite` is at its cap of 20 public methods: it gains none.

## Acceptance

`tools/tests/test_134_eyes.py` for the tool; `tests/acceptance/test_134_blinks_and_the_drone.gd` for
the game.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_eyes_are_baked` (tools) | A made-up Deepglow sheet with `e` and `E` in two parts bakes its eye pixels by part; one with none has no key; a master-palette sheet using `e` as an ordinary symbol has no key; the eight hero `.px` and `.png` are unchanged and seven `.json` have eyes |
| R1 | `test_r1_the_game_reads_them` | `PixelSheet.eyes(&"head")` for the knight equals the `e`/`E` pixels of its `.px`; the Tinker's is empty |
| R2 | `test_r2_a_hero_blinks` | Over 20 s a knight's eyes are shut between 4 and 7 times, each time 0.11 s; two knights do not start together; a turned, mirrored head's blink is at its eye pixels; a Tinker never blinks |
| R3 | `test_r3_not_while_hit_or_fallen` | A blink due during a flash or a fall does not happen; the eyes are open after |
| R4 | `test_r4_the_drone_hovers_alone` | Through a heavy swing the drone keeps its place (within its bob) while the body leans and lifts; mirrored with the facing; it holds the flash and the tint; a fallen Tinker's drone lies within 3 pixels of the floor |
| R5 | `test_r5_the_blades_spin` | Over a second the blade row changes 22 times between seven and four pixels, one row above the drone's top, moving with its bob |
| R6 | `test_r6_the_lamp_blinks` | Over 13 s the lamp is lit 3.0 s within a frame's time; it is at the body's 7,14 through a walk |
| R7 | `test_r7_cheap_and_out_of_the_way` | `SpriteBounds` answers and `HeroPortrait.of` as on `dev`; no redraw over frames where nothing changed; nothing advances while catching up |
| R8 | none | Zak reads the page |

For Zak's playtest: the lane shoots a sequence (`--count`, a tenth of a second apart, long enough to
hold a blink) of the eight side by side and of a Tinker in a fight, enlarges 6x, looks, and says what it
saw: is a blink visible at game size; does the drone read as flying beside the Tinker; do the blades
flicker or strobe.

## Out of scope

- Each class's idle sparks, stars, motes, notes, spirits, fireflies and glints: the next lane.
- Sparing the eyes from the material of spec 133; the Ranger's pet moving; a head bob.
- Blinks, drones or lamps on monsters or summons.
- Changing a sheet's pixels.

## Paths

- `tools/art.py`, `tools/tests/test_134_eyes.py`
- `assets/sprites/heroes/*.json` (baked again), `docs/wiki/sprites/` copies if the wiki keeps the `.json`
- `game/art/pixel_sheet.gd`
- `game/entities/hero_life.gd`, and its `.uid`
- `game/entities/character_sprite.gd`, `game/entities/character_demo.gd`
- `tests/acceptance/test_134_blinks_and_the_drone.gd`, and its `.uid`
- `tests/acceptance/test_076_one_pool_for_effects.gd` (only this spec's row in its list of who may ask
  `World.catching_up()`)
- `tests/colony_test.gd` (one helper that finds a sprite's part by name, for the three tests that each
  wrote it)
- A test that pins a baked hero `.json` whole, the Tinker's `drone` riding the body (`test_130`'s R3), or
  a hero sprite's children may follow (the lane lists each assert it changed and why)
- `docs/wiki/heroes.html`, `docs/architecture.md`, `docs/style-bible.md`

## Open questions

None.
