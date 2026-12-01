# 135 — Each class's idle sparks

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 134
- **Pull request:** [#135](https://github.com/zakpruitt/colony/pull/135)

## Intent

On the approved class sheet no hero stands empty: a glint climbs the Knight's blade and sparks lift
off it, stars twinkle on the Mage's robe, notes drift up from the Bard, spirits wheel round the Witch
Doctor's staff. They are small, few and slow, and they are what tells the eight apart at a glance
when nothing is happening. This spec draws them.

## Requirements

- **R1.** Each class shows its own extras while it stands, walks and fights, as
  `specs/135-idle-sparks/extras.md` gives them (places, rates, sizes, lives and colours; all tunable,
  in one table):

  | Class | What shows |
  |---|---|
  | knight | a white glint climbing the blade every 2.6 s; sparks rising off the blade |
  | mage | seven stars twinkling at fixed points of the hat and robe; two motes circling the orb; now and then a falling star above the hat |
  | rogue | a white glint running up the blade every 3.1 s; a blood drop falling from the blade's tip and staying on the floor a moment; dark shards drifting back at the feet |
  | cleric | four sparks wheeling round the sun on the staff; motes rising from it; small glints opening on the robe |
  | ranger | three fireflies circling at chest height; a leaf falling now and then |
  | bard | a note every 0.55 s drifting up and away |
  | tinker | a burst of falling sparks from the pack now and then |
  | witch_doctor | three spirits circling the skull on the staff, each with a short tail; smoke rising off the hat |

- **R2.** What is fixed to the figure (the glints, the Mage's stars, anything "at the tip") rides the
  part it is on through every pose and mirror. What has left the figure (a risen spark, a note, a
  falling leaf, smoke, a drop on the floor) stays where it is in the world as the hero moves on.
- **R3.** They are drawn in whole pixels in the class's colours and white, glow (spec 123), wear the
  class's material where the sheet's would (spec 133's lower threshold), stand above the darkness and
  are hidden by an unseen room. A drop on the floor and anything falling stops at the floor the hero
  stands on.
- **R4.** They are quiet when they should be: none start while the hero is fallen, hidden, or flashing
  from a hit; what is already in the air finishes. A hero that leaves the party takes its extras with
  it at once. While `World.catching_up()` nothing starts and what is in the air is cleared.
- **R5.** They are cheap: no hero ever has more than 24 pieces alive, kept in arrays made once (no
  allocation a frame, no node per piece); a redraw is asked for only while a piece is alive or a glint
  or star is changing; nothing is measured, searched or formatted per frame.
- **R6.** They change nothing a hero's size decides (bounds, numbers, bubbles, bars, `HeroPortrait`),
  and they are not passing effects: nothing is added to `World.effects_layer` or taken from `World.fx`'s
  budget.
- **R7.** The wiki's heroes page names each class's extras in a line.

## Interfaces

```gdscript
# game/entities/hero_sparks.gd
class_name HeroSparks
extends Node2D
const MAX_PIECES: int = 24
## The pieces alive now.
func alive() -> int
```

`CharacterSprite` is at its cap of 20 public methods: it gains none. Randomness here is the view's (a
seeded `RandomNumberGenerator` of its own for each hero, never the global one, never the sim's).

## Acceptance

In `tests/acceptance/test_135_idle_sparks.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_each_class_has_its_extras` | For each of the eight, over 12 seconds standing: pieces of each kind in its row were started, at about the rates given (within a third); a monster and the `glow` figure start none |
| R2 | `test_r2_fixed_rides_loose_stays` | The Knight's glint is on the blade's pixels with the arm turned and mirrored; a Bard's note started before a 40-pixel walk is where it was in the world, less its own drift |
| R3 | `test_r3_colours_layer_and_floor` | Pieces are the class's colours or white; on the glow layer between the darkness and the veil; no piece is ever below the floor row; a Rogue's drop rests on it |
| R4 | `test_r4_quiet_when_it_should_be` | None start in ten seconds fallen, hidden or held in a flash; a swapped-out hero leaves no sparks node; catching up clears them |
| R5 | `test_r5_cheap` | `alive()` never passes 24 over a minute at 4x; the arrays are the same objects; no redraw over frames with nothing alive and nothing changing |
| R6 | `test_r6_out_of_the_way` | `SpriteBounds` and `HeroPortrait.of` as on `dev`; `World.effects_layer` has no child of theirs and `World.fx`'s counts are untouched after a quiet ten seconds |
| R7 | none | Zak reads the page |

For Zak's playtest: the lane shoots a sequence (`--count`, a fifth of a second apart, ten seconds) of
the eight side by side and of the four starting heroes walking and fighting, enlarges each class 6x,
compares with the approved sheet, and says for each class what it saw: is each extra there; is it too
busy next to a fight's own effects; does anything cover a face.

## Out of scope

- Eye blinks, the drone, the lamp (spec 134); the Ranger's pet moving; a head bob.
- Attack moves and their hits; ability visuals; anything a spell draws.
- Extras on monsters or summons; a setting to turn them off.
- Changing a sheet's pixels, the rim, the cloth or a material.

## Paths

- `game/entities/hero_sparks.gd`, and its `.uid`
- `game/entities/character_sprite.gd`, `game/entities/character_demo.gd`
- `game/entities/flash.gdshader` (only if a piece needs the material's lower threshold as the ribbon has it)
- `tests/acceptance/test_135_idle_sparks.gd`, and its `.uid`
- `tests/acceptance/test_076_one_pool_for_effects.gd` (only this spec's row in its list of who may ask
  `World.catching_up()`)
- A test that counts a hero sprite's children or everything on the glow layer may follow (the lane lists
  each assert it changed and why)
- `docs/wiki/heroes.html`, `docs/architecture.md`, `docs/style-bible.md`

## Open questions

None.
