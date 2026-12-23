# 297 — Nothing asked is forgotten

- **Status:** landed, provisional
- **Milestone:** M3
- **Depends on:** 014, 037, 112, 268
- **Pull request:** [#298](https://github.com/zakpruitt/colony/pull/298)

## Intent

Four things the game loses or leaves out. A hero swap waiting for the next Camp, and a journey waiting for a fight to end, are gone
after closing and opening the game. *Beat the Slime King* comes back as a goal after a load though it was beaten. And a draught
that raises damage is not named beside the Damage it raises.

## Requirements

- **R1. A waiting swap is saved** and still waits after a load, for the same two heroes.
- **R2. So is a waiting journey**, with its stage, and a stage asked for but not yet the target.
- **R3. The save's new parts are optional and checked.** A save without them loads as before (the version stays); wrong ones are
  refused by name; a swap or a journey that can no longer be asked for is dropped.
- **R4. A guardian beaten once is not a goal again**: the save keeps the deepest stage whose guardian fell in each area. A save
  that only says the area's guardian was beaten means its first.
- **R5. A draught says what it raises**: beside Damage (and Healing) or Health in the hero's window, after the upgrades: *+10% Keen
  draught*.

## Interfaces

```gdscript
class_name PlansSave  # write(sim, data), read(sim, data), check(problems, data)
var AreaTravel.guardian_stages: Dictionary[StringName, int]
func AreaTravel.note_beaten(area_id: StringName, at_stage: int) -> void
func AreaTravel.beaten_stage(area_id: StringName) -> int
```

## Acceptance

`tests/acceptance/test_297_nothing_asked_is_forgotten.gd`

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_waiting_swap_is_kept` | the pair after a load, and made at a rest |
| R2 | `test_r2_a_waiting_journey_is_kept` | the area and stage after a load, and the party leaving |
| R3 | `test_r3_bad_plans_are_refused` | each refusal by name; stale plans dropped |
| R4 | `test_r4_a_beaten_guardian_is_not_a_goal_again` | the first and second guardian, and an older save |
| R4 | `test_r4_a_fight_won_is_what_counts` | a guardian of the tenth stage beaten in play |
| R5 | `test_r5_a_draught_says_what_it_raises` | each draught beside its own stat only |

## Out of scope

The guardian itself, which stands in its chamber again after a load. Orders applied on the very next tick.

## Paths

- `sim/`, `game/hud/goals.gd`, `game/ui/windows/hero_stats_tab.gd`, `tests/`, `docs/`, `specs/`

## Open questions

None.
