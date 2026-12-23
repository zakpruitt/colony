# 290 — Bugs found

- **Status:** landed, provisional
- **Milestone:** M6
- **Depends on:** 053, 259, 271, 273, 279
- **Pull request:** [#291](https://github.com/zakpruitt/colony/pull/291)

## Intent

A hunt through the simulation and the screens for things that are simply wrong. Each requirement is one bug
that was reproduced on the unchanged game, with how it shows to a player. No number of the game's balance
moves.

## Requirements

- **R1. Changing your mind on the map works.** Sent to another area in the middle of a fight, the party
  finishes the fight first. Choosing the area it is in on the map before then, and pressing `Go`, set the
  target but left the journey waiting, so the party walked off to the other area anyway. Now that `Go` calls
  the journey off and the party stays. A journey not called off is still made.
- **R2. A trade or a reward that pays for something is marked at once.** The Camp button and the Works tab
  count what waits: a stage that can be raised, a draught to pour, an idle workshop. Firebrick or tonics from
  the trader or from a request handed in did not move that count until something else happened to. Now both do.
- **R3. A request's note says what it pays now.** What a request pays follows the stage the party is on and
  its area's mastery. With the Requests tab open, a note kept the gold it had when it was last worded, while
  handing it in paid another sum. Now the note follows.

## Interfaces

```gdscript
# sim/simulation.gd
func cancel_destination() -> void  # a destination asked for that the party has not left for yet
# sim/expedition/area_travel.gd
func call_off() -> void
```

## Acceptance

In `tests/acceptance/test_290_bugs_found.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_choosing_the_area_the_party_is_in_calls_the_journey_off` | A journey waiting for a fight, called off from the map, and one left alone |
| R2 | `test_r2_a_trade_or_a_reward_that_pays_for_a_stage_marks_it_at_once` | The works' count after a trade and after a hand-in |
| R3 | `test_r3_a_note_says_what_handing_it_in_pays_now` | The note after the party goes deeper with the tab open, and no wording while nothing moves |

## Out of scope

- Any change of balance; `game/effects/`, `game/entities/`, `game/world/`, `game/ambience/`, the Camp scene
  and the Works panels.

## Paths

- `sim/simulation.gd`, `sim/expedition/area_travel.gd`
- `game/ui/windows/area_map_window.gd`, `game/ui/windows/shop_window.gd`, `game/ui/windows/board_tab.gd`
- `tests/acceptance/test_290_bugs_found.gd`
- `docs/architecture.md`, `docs/wiki/`

## Open questions

None.
