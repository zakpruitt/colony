# 143 — A drawer for each class's abilities

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 122, 123, 128, 139
- **Pull request:** [#143](https://github.com/zakpruitt/colony/pull/143)

## Intent

The 32 abilities are drawn today with what was at hand: the old spell kinds in the master palette for
the starters and the Ranger, three class files of squares for the Tinker, Bard and Witch Doctor, and one
plain mark and ring for whatever lands later. The ability sheet Zak approved
(`sheet/ability-sheet.html` in this folder, pass two) gives every ability a look of its own in its
class's colour. This spec builds the place those looks go, one drawer a class, and proves it with the
first ability, the Knight's Cinder Cleave. After it, each class's lane fills in its own drawer and
touches nobody else's file.

## Requirements

- **R1.** There is one drawer for each of the eight classes. A drawer says which abilities it draws
  (`abilities()`); for those, and only those, it is told of the wind-up beginning, the use, each later
  landing (with the effect that landed, augments counted as `LaterLayout` counts them) and each blow or
  heal credited to the ability. Seven drawers draw nothing yet; the Knight's draws `cinder_cleave`.
- **R2.** An ability a drawer has taken is drawn by nothing else: no spell kind of `SpellEffects` (its
  flight, landing and reaching), no use ring of `AbilityEffects`, no plain mark, ring or flash of
  `LaterEffects`. Its name over the user, the wind-up glow, the body's move, the numbers, the heavy-blow
  spark and the status marks are as today. An ability no drawer has taken is drawn exactly as today.
- **R3.** A drawer draws on a canvas of its own beside `World.effects_layer` (at `World.EFFECTS_Z`, in
  the glow, not inside the layer), in whole world pixels, in its class's three Deepglow colours and
  white. Nothing it draws is faded but by going: a piece ends, blinks out or shrinks, never turns
  translucent.
- **R4.** What a drawer shows is made of **acts** (one thing happening: a cut, a column, a patch on the
  floor; it has a place, an age and a life, and the drawer draws it from its age) and **sparks** (single
  pixels that fly, fall and bounce). A drawer holds at most 24 acts and 160 sparks; one more ends the
  oldest. With nothing live a drawer does not redraw; it redraws once more to clear.
- **R5.** A drawer starts nothing for an event `World.may_animate` refuses, and when the world is
  catching up it clears everything at once. A wipe and a change of stage or area clear it. A fight's
  end ends only what was waiting on the fight (a wind-up's act, a patch on the floor); a cut already
  begun plays out, so the blow that kills the last monster is seen. An act whose user has died or
  been stunned before the use ends.
- **R6.** An act's clock and a spark's flight run at the game's speed (real seconds times `World.speed`).
- **R7.** Cinder Cleave, as the sheet has it (`ABIL.knight[0]` and `plus('knight', 1, …)` in the sheet's
  script, and its card's words): at the use a wide crescent is cut in front of the Knight, from behind
  its head down to the floor ahead; it hangs for 0.8 s, white-hot at its leading edge and cooling to
  the class colour and then its dim, thinning from the tail; embers lift off it and about sixteen
  sparks fly from whoever it struck; the floor under the cut is left scorched (a dim two-pixel line,
  gone in 3 s). The crescent reaches the ability's radius as the hero holds it, so Wide Arc's is wider.
- **R8.** Cinder Cleave's later landings are its own: Backswing and Third Cut are each a second
  crescent swept the other way, three quarters the size; Scorched Floor is the scorch held for as long
  as the patch lasts, flaring to hot at each of its landings with a few embers. Searing Edge and the
  statuses show through the status marks, as today.
- **R9.** The showcase's `knight_actions` moment shows it, and `docs/style-bible.md` has a short
  "Ability drawers" section: where a class's looks live, what an act and a spark are, the caps, and
  that a new ability's look is a function in its class's drawer.

## Interfaces

```gdscript
# game/effects/classes/class_drawer.gd
class_name ClassDrawer
extends Node2D
const MOST_ACTS: int = 24
const MOST_SPARKS: int = 160

class Act:
	extends RefCounted
	var ability_id: StringName
	var look: StringName          # the drawer's own name for what this is
	var source: int               # fighter ids; -1 for none
	var target: int
	var from: Vector2             # world pixels
	var at: Vector2
	var reach: float              # pixels; 0 for one aimed at a fighter
	var facing: float             # 1 toward the enemy side, -1 away
	var age: float
	var life: float
	var end_tick: int             # for an act that lasts as long as a patch; -1 otherwise
	var salt: int                 # steady randomness for this act

## Overridden by each class.
func class_id() -> StringName
func abilities() -> Array[StringName]
func _started(event: SimEvent, ability: AbilityDef) -> void
func _used(event: SimEvent, ability: AbilityDef) -> void
func _landed(event: SimEvent, effect: AbilityEffect) -> void
func _struck(event: SimEvent, ability_id: StringName) -> void
func _tick(act: Act, delta: float) -> void      # sparks an act sheds as it ages
func _draw_act(act: Act) -> void

## For the class's code.
func tone() -> DeepglowTone
func begin(look: StringName, event: SimEvent, life: float) -> Act
func spark(at: Vector2, velocity: Vector2, colour: Color, life: float, gravity: float = 0.0, bounce: float = 0.0) -> void
func px(at: Vector2, colour: Color) -> void
func px_rect(rect: Rect2i, colour: Color) -> void
func px_line(from: Vector2, to: Vector2, colour: Color) -> void
func px_ring(centre: Vector2, radius: Vector2, colour: Color) -> void
func px_crescent(centre: Vector2, inner: float, outer: float, from_degrees: float, to_degrees: float, colour: Callable) -> void

## For tests and the world.
func acts() -> Array[Act]
func sparks() -> int
func drawn(ability_id: StringName) -> int       # acts begun for it since the drawer was made
func advance(delta: float, catching_up: bool) -> void
func clear() -> void

# game/effects/classes/class_drawers.gd
class_name ClassDrawers
extends RefCounted
## The eight drawers by class id, in Content.hero_class_ids() order.
const SCRIPTS: Dictionary[StringName, Script]
func drawer(class_id: StringName) -> ClassDrawer
func takes(ability_id: StringName) -> bool
```

`World.class_drawers: ClassDrawers` is how `AbilityEffects`, `SpellEffects` and `LaterEffects` ask
`takes`. Who makes the drawers and who forwards the events is the lane's choice, with two things fixed:
a blow's credit is `AbilityEffects`' `AbilityCredit` (so the forwarding hears an event after it), and
every handler connected to `World.sim_event` is named `_on_sim_event`. A drawer's `advance` is among
the functions that may ask `World.catching_up()` (`test_076`'s `CLEARING`).

The eight scripts are `game/effects/classes/<class_id>_drawer.gd`, classes `KnightDrawer`,
`RogueDrawer`, `MageDrawer`, `ClericDrawer`, `RangerDrawer`, `BardDrawer`, `TinkerDrawer`,
`WitchDoctorDrawer`. `TinkerEffects`, `BardEffects`, `WitchDoctorEffects` and `SpellEffects.KINDS` stay
as they are; a class's lane leaves them unused and the round's last lane removes them.

## Acceptance

In `tests/acceptance/test_143_a_drawer_for_each_class.gd`. A test drawer made in the test (a script
that extends `ClassDrawer` and takes a made-up ability) stands in where a real one would not do.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_eight_drawers_and_what_each_is_told` | A drawer for each id of `Content.hero_class_ids()`; seven take nothing; the test drawer is told started, used, landed (with the augment's effect, for a hero holding the node) and struck, in that order, and of no other ability |
| R2 | `test_r2_a_taken_ability_is_drawn_once` | Cinder Cleave used in a fight: no spell particle, no `AbilityEffects` ring, no `LaterEffects` mark or burst for it; its name and move as today. Skyfall in the same fight: its particles and ring as on `dev` |
| R3 | `test_r3_whole_pixels_in_the_class_colours` | The drawer is beside the effects layer at `EFFECTS_Z` and on the glow layer; every colour it recorded drawing is one of the Knight's three or white, opaque, at whole pixels |
| R4 | `test_r4_caps_and_a_still_drawer` | A 25th act ends the first, a 161st spark the first; with none live the redraw count stops after one more |
| R5 | `test_r5_nothing_for_stale_events_and_cleared_in_a_stall` | An old event begins nothing; catching up, a wipe and a change of stage each leave no act or spark; a user stunned in its wind-up leaves none; the cleave that ends a fight is still drawn after it, a patch is not |
| R6 | `test_r6_at_the_games_speed` | At speed 3 an act of 0.9 s is gone after 0.3 s of real time |
| R7 | `test_r7_cinder_cleave` | At the use: one crescent act in front of the Knight reaching the held radius (wider with Wide Arc), hot at its lead; sparks at each struck fighter; a scorch on the room's floor under it, gone by 3 s; all gone by 4 s |
| R8 | `test_r8_its_later_cuts_and_the_scorched_floor` | With Backswing and Third Cut held, two more crescents at their landings, smaller and facing the other way; with Scorched Floor, a scorch that lasts the patch's ticks and brightens at each landing |
| R9 | `test_r9_the_showcase_shows_it` | The `knight_actions` moment begins a Cinder Cleave act |

For Zak's playtest: the lane shoots Cinder Cleave in the showcase (a sequence through the cut, with and
without its augments), at both rooms, crops it 3x and sets it beside the sheet's card. It says what it
saw, and measures a fight of four knights all cleaving with the frame times before and after.

## Out of scope

- Any other ability's look, and any look in the other seven drawers.
- Changing a body's move, the wind-up glow, the ability's name over the user, numbers, the heavy-blow
  spark or status marks, or what a hit leaves on its target (the sheet's embers, drops and digits on
  the struck fighter are a lane of their own).
- Removing `SpellEffects.KINDS`, the old class files or `LaterEffects`' plain look.
- The beast, the turret and the drone.
- Anything in `sim/` or `data/`.

## Paths

- `game/effects/classes/` (new: `class_drawer.gd`, `class_drawers.gd`, the eight `<class_id>_drawer.gd`,
  and their `.uid` files)
- `game/effects/spell_effects.gd`, `game/effects/ability_effects.gd`, `game/effects/later_effects.gd`,
  `game/effects/combat_effects.gd` (only to ask `takes`, to make or advance the drawers and to forward
  events; `combat_effects.gd` is capped at 750 lines)
- `game/world/world.gd` (the drawers' place beside the effects layer, and `class_drawers`)
- `game/dev/showcase_class_moments.gd` (only if the Knight's moment needs it)
- `tests/acceptance/test_143_a_drawer_for_each_class.gd`, and its `.uid`
- `tests/acceptance/test_076_one_pool_for_effects.gd` (its `CLEARING` list)
- Tests that pin how Cinder Cleave is drawn today may follow, for that ability alone:
  `tests/acceptance/test_139_the_starters_move_over.gd`, `tests/acceptance/starters_139_test_base.gd`,
  `tests/acceptance/test_057_lively_moves.gd`, `tests/unit/lively_moves_test_base.gd`,
  `tests/acceptance/test_056_abilities_on_screen.gd`, `tests/acceptance/test_128_later_effects_seen.gd`
  (the lane lists each assert it changed and why)
- `docs/style-bible.md` (the new section only; spec 142's lane is editing Tiles and Light there)
- `specs/143-a-drawer-for-each-class/sheet/` is the reference and is not edited

## Open questions

None.
