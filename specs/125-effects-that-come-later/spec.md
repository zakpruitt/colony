# 125 — Effects that land later, repeat, or stay on the floor

- **Status:** landed
- **Milestone:** M10
- **Depends on:** 124
- **Pull request:** [#125](https://github.com/zakpruitt/colony/pull/125)

## Intent

An augment adds effects to its ability (spec 124), but today every effect of an ability lands in the
same instant, on fighters. So "a second cut half a second later", "three aftershocks" and "the floor
burns for four seconds" cannot be written as data. This spec lets one effect say when it lands, how
often, and that it lands on a place rather than a fighter, and tells the view when each happens, so the
eight content lanes can write the abilities and augments of the ability sheet. No ability uses it yet.

## Requirements

- **R1.** Nothing the game does changes: no `data/` file changes, and
  `python tools/dev.py sim --seed=7 --minutes=10 --spend-talents` prints the summary it prints on `dev`
  before the lane (both quoted in the pull request).
- **R2.** An effect may wait: with `delay` above 0 it lands that many seconds after its ability lands,
  not with it. The other effects of the ability land when they did.
- **R3.** An effect may repeat: with `repeats` of N above 1 it lands N times in all, `every` seconds
  apart, the first at its `delay`.
- **R4.** An effect may land on the floor: `Lands.GROUND` is everyone on the target's side who stands
  within `radius` of where the target stood when the ability landed, worked out anew each time it
  lands. A fighter who walks in is caught by the next landing; one who has left is not. The place does
  not move when the target does, or dies.
- **R5.** Each later landing is worked out when it lands, as an action's effect is now: the fighter's
  damage and statuses then, the receivers alive then, armour, passives set off (`LANDS_HIT`, `IS_HIT`,
  `KILLS`). An effect aimed at the target (`TARGET`, `AROUND_TARGET`) whose target has died lands on
  nobody. A later landing still happens if the fighter who used the ability has died since.
- **R6.** The view is told. When an ability with a waiting, repeating or floor effect lands, one
  `EFFECT_LAID` event per such effect gives the user, the ability, the effect's index in it, the place
  and how long it will last in ticks. Each later landing sends one `EFFECT_LANDED` event with the same
  user, ability and index, before the `HIT` and other events it causes. Neither kind is sent for an
  effect that lands at once on fighters.
- **R7.** When the fight ends, by a win, a loss or the time limit, everything still waiting is dropped
  and lands on no one. A fight with nothing waiting does no work for this per tick beyond one check
  that the list is empty.
- **R8.** The data check refuses: a negative `delay`; `repeats` below 1; `repeats` above 1 with `every`
  not above 0; `GROUND` with `radius` not above 0; `delay`, `repeats` or `GROUND` on a `SUMMON` or
  `REVIVE` effect, on an effect with `on_strike`, or on a passive's effect.

## Interfaces

```gdscript
# sim/defs/ability_effect.gd
enum Lands { TARGET, AROUND_TARGET, SELF, ALLIES, ENEMIES, NEAREST_ENEMY, GROUND }
@export var delay: float = 0.0  # seconds after the ability lands
@export var repeats: int = 1  # how many times it lands in all
@export var every: float = 0.0  # seconds between landings
func comes_later() -> bool  # delay above 0, repeats above 1, or lands on GROUND

# sim/sim_event.gd, in the block of kinds not every run produces
EFFECT_LAID,    # source_id the user, ability_id, target_id the effect's index, amount its life in ticks, x the place
EFFECT_LANDED,  # source_id the user, ability_id, target_id the effect's index, x the place

# sim/combat/battle_echoes.gd
class_name BattleEchoes
extends RefCounted
static func lay(battle: Battle, c: Combatant, ability: AbilityDef, index: int, target: Combatant, chain: int) -> void
static func pulse(battle: Battle) -> void
static func clear(battle: Battle) -> void
```

`SimEvent` has no field for a place today; the lane adds `var x: float = 0.0` (tiles, the battle's own measure).
Both kinds also carry the effect's size: `var radius: float = 0.0` (tiles), the radius as the fighter's own
ability has it, augments applied (a fighter holds an augmented copy under the same id, so the view cannot
look the effect up in `Content` by id and index); 0 for an effect aimed at one fighter. `Battle.step` calls
`BattleEchoes.pulse` after `BattleStatuses.pulse` and before the fighters act; `Battle.end` calls
`clear`. Time is ticks, by `Combatant.seconds_to_ticks`.

## Acceptance

In `tests/acceptance/test_125_effects_that_come_later.gd`, each on a `Battle` built in the test with
abilities made there.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_no_ability_in_the_game_comes_later` | True of every effect in `data/abilities/`; the sim summary is in the pull request |
| R2 | `test_r2_an_effect_waits` | An ability with a hit now and a hit at 0.5 s: one `HIT` on the landing tick, the second exactly `seconds_to_ticks(0.5)` ticks later |
| R3 | `test_r3_an_effect_repeats` | `repeats` 3, `every` 0.4, `delay` 0.2: three landings at the three ticks, no fourth |
| R4 | `test_r4_the_floor_keeps_its_place` | A monster moved out of the radius between landings is not hit by the next; one moved in is; the target dead, the patch still hits another who stands there |
| R5 | `test_r5_a_later_landing_is_worked_out_then` | The user made `MIGHTY` between landings hits harder on the second; a delayed `TARGET` hit on a target killed meanwhile makes no `HIT`; the user killed meanwhile, the landing still happens |
| R6 | `test_r6_the_view_is_told` | One `EFFECT_LAID` with index, place and life; an `EFFECT_LANDED` before each later `HIT`; an ability whose effects all land at once sends neither |
| R7 | `test_r7_the_end_of_the_fight_drops_what_waits` | The last monster killed with a landing pending: no event after `Battle.end`; a second battle starts with nothing waiting |
| R8 | `test_r8_the_data_check_refuses_what_cannot_be` | Each of the listed mistakes gives a problem; a sound waiting floor effect gives none |

## Out of scope

- Any ability or augment that uses this: the class lanes.
- Drawing a patch, an aftershock or a delayed hit: the lanes that put each class's abilities on screen.
- Projectiles for ability effects, and effects that chain from one enemy to the next.
- Saving what waits: a save holds whatever it holds of a fight today, and nothing that is waiting to land.

## Paths

- `sim/defs/ability_effect.gd`, `sim/defs/ability_def.gd`
- `sim/combat/battle_echoes.gd`, and its `.uid`
- `sim/combat/battle.gd`, `sim/combat/battle_abilities.gd`
- `sim/sim_event.gd`
- `tests/acceptance/test_125_effects_that_come_later.gd`, and its `.uid`
- `tests/acceptance/test_005_expedition_loop.gd` (only if its list of kinds every run produces must name the two new ones as rare)
- `docs/architecture.md`

## Open questions

None.
