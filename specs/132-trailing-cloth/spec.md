# 132 — Trailing cloth on the heroes

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 131
- **Pull request:** [#131](https://github.com/zakpruitt/colony/pull/131)

## Intent

On the class sheet Zak approved, every hero trails a ribbon of its own colour: the Knight's long
streamer, the tail of the Mage's hat, the Rogue's scarf. It is what makes a standing figure look alive
and a running one look fast, and a sprite cannot hold it: it is a short chain that follows the hero
and lags behind. This spec draws it in the game.

## Requirements

- **R1.** Each of the eight heroes trails one ribbon from the place the table gives, measured on its
  32x32 canvas at rest, with the links and the link length it gives (tunable data, one table):

  | Class | Anchor | Links | Link length |
  |---|---|---|---|
  | knight | 11,14 | 12 | 2.1 |
  | mage | 18,0 | 7 | 1.7 |
  | rogue | 12,14 | 9 | 1.9 |
  | cleric | 9,17 | 6 | 1.6 |
  | ranger | 11,14 | 9 | 1.9 |
  | bard | 9,16 | 6 | 1.6 |
  | tinker | 8,12 | 5 | 1.6 |
  | witch_doctor | 9,11 | 7 | 1.8 |

  The anchor rides the body: it mirrors with the hero's facing, and leans, squashes, lifts and bobs
  with the head as the pose does. A class with no row trails nothing.
- **R2.** The ribbon trails behind the hero, away from the way it faces, and lags: each link eases
  toward a place one link length behind the one before it and a little lower, with a slow wave along
  it so a standing hero's ribbon is never still, and no link is ever further than one and a half link
  lengths from the one before. When the hero runs the ribbon streams out behind; when it turns the
  ribbon swings over to the other side within a second; a hero placed somewhere new (in one frame, more
  than 16 pixels and more than twice what its walk covers in that frame at the game's speed) has its
  ribbon laid out straight behind it, not stretched across the room; a hero running at 4x on a slow
  frame is not such a jump. Two heroes of one class do not wave in step.
- **R3.** It is drawn in whole pixels in the class's colours: from the hot colour at the anchor through
  the class colour (by three tenths of its length) to the class colour times 0.45 at its end, with a
  second row one pixel under it at 0.8 of that colour for the first three quarters of its length (the
  Mage's has no second row). It is drawn behind every hero's figure (its own and its neighbours': in the formation a
  ribbon passes behind the hero it reaches, never across a face), glows as they do (spec 123), stands
  above the darkness, and is hidden by an unseen room as the hero is.
- **R4.** It never draws below the floor the hero stands on, and it changes nothing a hero's size
  decides: its bounds, numbers, bubbles, marks, bars and the frame pictures are as they were.
- **R5.** It follows what the hero does: it flashes white with a hit, falls and lies with a fallen
  hero and rises with it, sits at camp, climbs a ladder, and is gone with a hero that leaves the party.
- **R6.** It is cheap and honest about time: one ribbon is at most 12 links, moved once a frame with no
  allocation; it is moved by the frame's time, capped at a tenth of a second, so a stall does not
  fling it; while `World.catching_up()` it is laid out straight and not simulated.
- **R7.** The wiki's heroes page says in a sentence that each class trails a ribbon of its colour.

## Interfaces

```gdscript
# game/entities/hero_cloth.gd
class_name HeroCloth
extends Node2D
const MAX_LINKS: int = 12
## Class id -> [anchor: Vector2i, links: int, link length: float].
const CLOTHS: Dictionary[StringName, Array] = { … }
## The ribbon's links, in the world, anchor first.
func links() -> PackedVector2Array
```

`CharacterSprite` is at its cap of 20 public methods: the cloth is its child and is told what it needs
by the sprite, with no new public method on the sprite.

## Acceptance

In `tests/acceptance/test_132_trailing_cloth.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_each_class_has_its_ribbon` | For each class: the link count; the anchor at the table's canvas pixel at rest, mirrored when facing left, moved with a lean; a monster and the `glow` figure have none |
| R2 | `test_r2_it_trails_and_lags` | Standing two seconds: links behind the hero, each within 1.5 link lengths, the last still moving. Run right a second: the end is further behind than standing. Turned: the end is on the other side within a second. Moved 100 pixels in a frame: no link further than its length times its index from the anchor |
| R3 | `test_r3_its_colours_and_layer` | The colour at the first, a middle and the last link; the second row and the Mage's lack of one; on the glow layer at `World.DEEPGLOW_Z` or above, under the veil |
| R4 | `test_r4_never_under_the_floor_never_in_the_bounds` | Through a death fall and a sit no drawn pixel is under the floor row; `SpriteBounds` answers and `HeroPortrait.of` are as on `dev` |
| R5 | `test_r5_it_does_what_the_hero_does` | A hit flashes it; a fallen hero's ribbon lies within 3 pixels of the floor; a hero taken out of the party leaves no cloth node |
| R6 | `test_r6_cheap_and_steady` | After a frame of 2 seconds no link moved more than a 0.1 s frame allows; catching up leaves it straight; the links array is the same object across frames |
| R7 | none | Zak reads the page |

For Zak's playtest: the lane shoots, as a sequence (`--count`), the four starting heroes standing,
walking, turning at a wall and in a fight, and all eight side by side; crops, enlarges 3x, looks, and
says what it saw: does it read as cloth; does it cover a face or a weapon; is the Knight's too long in
the formation.

## Out of scope

- The capes in the Rogue's and Ranger's sheets (they stay as drawn), the moving materials, eye blinks,
  idle sparks, the drone's bob: later lanes.
- Cloth on monsters, summons or the `glow` moment's figure.
- Wind, or cloth that touches walls or other heroes.
- Changing a sheet, a pose, the rim or the glow.

## Paths

- `game/entities/hero_cloth.gd`, and its `.uid`
- `game/entities/character_sprite.gd` (making the cloth for a hero and telling it its anchor, colours,
  flash and state)
- `game/entities/character_demo.gd`
- `tests/acceptance/test_132_trailing_cloth.gd`, and its `.uid`
- `tests/acceptance/test_076_one_pool_for_effects.gd` (only the cloth's row in its list of who may ask
  `World.catching_up()`)
- A test that counts a hero sprite's children or everything on the glow layer may follow (the lane lists
  each assert it changed and why)
- `docs/wiki/heroes.html`, `docs/architecture.md`, `docs/style-bible.md`

## Open questions

None.
