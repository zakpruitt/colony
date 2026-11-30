# 128 — Later effects, seen

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 122, 123, 125
- **Pull request:** [#134](https://github.com/zakpruitt/colony/pull/134)

## Intent

Spec 125 lets an effect wait, repeat or sit on the floor, and sends `EFFECT_LAID` and `EFFECT_LANDED`
for the view. Nothing draws them, so the first class to use them would hit enemies out of thin air.
This spec draws the plain version once, for every ability: a mark on the floor while a patch lasts and
a burst each time something lands, in the colour of the hero's class. Each class's own Deepglow
visuals come later and replace it ability by ability.

## Requirements

- **R1.** While an effect that lands on the floor is laid, a mark shows on the floor at its place, as
  wide as its radius, for as long as the event says it lasts, then fades in under 0.3 s. It is in the
  class colour of the hero who laid it (`Deepglow.of_class`), dim, and brightens for a moment at each
  landing. A summon's or a class-less user's mark uses the area's light (`Deepglow.of_area`).
- **R2.** Each `EFFECT_LANDED` shows a burst at its place: a ring out to the effect's radius for a floor
  or area effect, a small flash on the target for one aimed at a fighter. Bursts are passing effects in
  `World.fx` under its budget; marks are not (they stay), and stand beside the effects layer as
  `CLAUDE.md` says, glowing with it (spec 123).
- **R3.** Marks and bursts are in the room the fight is in and follow `RoomShape`: a mark lies on the
  room's floor and is cut at the room's walls.
- **R4.** Nothing is started for a stale event (`World.may_animate`), and every mark is cleared when
  the fight ends, the party wipes or `World.catching_up()`.
- **R5.** It is cheap: no more than 12 marks at once (the oldest goes first), nothing measured or
  searched per frame, `queue_redraw` only while a mark is changing.
- **R6.** An ability may name a look of its own later: the listener asks one table, keyed by ability id
  and effect index, before drawing the plain version, and the table is empty in this spec.
- **R7.** The showcase has a moment `later_effects`: a made-up ability with a patch that burns four
  times and a second hit, used by a hero on two monsters.

## Interfaces

The size and place of a mark or burst come from the event (`SimEvent.radius`, `SimEvent.x`), never from
`Content.ability(id).effects[index]`: a hero's ability is an augmented copy with more effects and wider
radii than the stored one. A class's or area's colours are asked for once and kept (`Deepglow` builds its
answer anew each time).

```gdscript
# game/effects/later_effects.gd
class_name LaterEffects
extends Node2D
const MAX_MARKS: int = 12
## Ability id -> { effect index -> Callable(world: World, event: SimEvent) } for an ability's own look.
const OWN: Dictionary[StringName, Dictionary] = {}
func setup(world: World) -> void
func marks() -> int
```

## Acceptance

In `tests/acceptance/test_128_later_effects_seen.gd`, with abilities made in the test.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_patch_marks_the_floor` | A mark at the place, its width the radius in pixels, the knight's colour; gone 0.3 s after its life; a summon's in the area's light |
| R2 | `test_r2_each_landing_bursts` | One node in `World.fx` per landing, at the place; none left after the quiet seconds; the mark is not a child of `effects_layer` |
| R3 | `test_r3_it_lies_on_the_rooms_floor` | On a winding stage the mark's y is the room's floor and its span is inside the room's open tiles |
| R4 | `test_r4_stale_events_and_endings` | No mark for a stale event; none after the fight ends, after a wipe and while catching up |
| R5 | `test_r5_no_more_than_twelve` | A thirteenth mark removes the first; a still mark recorded no redraw over ten frames |
| R6 | `test_r6_the_table_of_own_looks_is_empty` | `OWN` is empty; an entry put in for the test is called instead of the plain burst |
| R7 | `test_r7_the_showcase_shows_them` | `skip_to(&"later_effects")` lays a mark; Zak looks at the shot |

## Out of scope

- Any class's own visuals; sounds; damage numbers (the `HIT` events already make them).
- Changing `SpellEffects` or `AbilityEffects`.

## Paths

- `game/effects/later_effects.gd`, and its `.uid`
- `game/world/world.gd` (the member and the call; the file has little room)
- `game/dev/showcase.gd`, `game/dev/showcase_moments.gd`
- `tests/acceptance/test_128_later_effects_seen.gd`, and its `.uid`
- `docs/architecture.md`, `docs/style-bible.md`

## Open questions

None.
