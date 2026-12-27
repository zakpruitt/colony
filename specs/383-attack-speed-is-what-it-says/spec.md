# 383 — Attack speed is what it says

- **Status:** landed, provisional
- **Milestone:** What there is, made clean
- **Depends on:** 016, 029, 051, 268, 382
- **Pull request:** [#383](https://github.com/zakpruitt/colony/pull/383)

## Intent

On 2026-12-26 Zak asked for the code and the mechanics there are to be made very clean. A point of
Quickness says +3% attack speed. It shortens only the wait after a strike, and in whole tenths of a
second: ten points give a Rogue 17% and a Knight 23% where they say 30, a Rogue's points 1 to 3 and 5 to
14 do nothing at all, and all 76 a hero can have give 75 to 133% where they say 228. The same rounding
makes a slow of 40% anything from 38 to 43, by the monster.

What a hero gains in the middle of a fight reaches it by three copies of the same lines, each with its own
set of numbers left out: a rank of Stout Armor counts at once, and a rank of Sharp Blades or a keen draught
only from the next fight, or from the hero's next level, whichever comes first.

After this a point of Quickness is 3% more strikes, and what a hero gains counts at once, however it came.

## Requirements

- **R1. A point of Quickness is 3% more strikes.** With `n` points in it, a hero that only strikes lands
  `1 + 0.03n` times the strikes it lands with none in the same time, give or take one in a hundred, for
  every class and up to the 76 points a hero can have. The wind-up and the wait both grow shorter.
- **R2. Haste and slow are what they say.** A wait half as long, or 40% longer, is so on average whatever
  the fighter's own wait: what is left of a tick is carried to the next one. A fighter with neither, and
  no Quickness, strikes on the very ticks it does now.
- **R3. What a hero gains counts at once.** A level, a point of paragon, a rank of an upgrade and a draught
  poured in the middle of a fight give the fighter its new damage, healing, most health and speed on the
  tick they come, and a draught that runs out takes back what it gave. What heals is as it was: a level, a
  rank of Stout Armor and a stout draught by the health they add, a point of Toughness not at all (spec
  029). A talent still waits for the next fight.
- **R4. The hero window tells it.** Attack speed is told to a hundredth (`0.94/s`), so a point shows.
- **R5. The game keeps its pace.** The hours stay in the bands `test_sim_hours` holds them to.

## Interfaces

```gdscript
# Combatant
var attack_interval: float  # ticks from a blow to the next wind-up, not rounded; was attack_interval_ticks
func quicken(times: float) -> void  # a whole swing takes 1 / times as long
func take_wait() -> int  # the ticks it waits now, after haste and slow; the rest of a tick is kept
func plain_strike_ticks() -> float  # one blow to the next, on average
func grow_into(now: Combatant, heals: bool) -> void  # the same hero as it would enter a fight now
```

`Combatant.strike_interval_ticks` goes: `take_wait` is asked once a blow.

## Acceptance

One test per requirement, in `tests/acceptance/test_383_attack_speed_is_what_it_says.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_point_is_three_percent` | every class, 1, 5, 10, 30 and 76 points, strikes counted in a fight |
| R2 | `test_r2_haste_and_slow_are_what_they_say` | waits of 5, 7, 11 and 16 ticks, halved and 40% longer, on average |
| R2 | `test_r2_nothing_else_moves_a_strike` | every class and monster with neither strikes on the ticks its data gives |
| R3 | `test_r3_each_gain_counts_at_once` | a level, each paragon stat, a rank and a draught, in a fight |
| R3 | `test_r3_a_draught_takes_back_what_it_gave` | damage and healing as it runs out in a fight |
| R3 | `test_r3_what_heals_is_as_it_was` | armor and a stout draught heal by what they add, Toughness does not |
| R4 | `test_r4_a_point_shows` | the hero window's line before and after one point |
| R5 | `tools/tests/runs/test_sim_hours.py` | the milestones |

For Zak's playtest: a Rogue with its paragon points in Quickness.

## Out of scope

What a point of any stat is worth. The cooldowns of abilities, which Quickness does not touch. The monsters'
own numbers.

## Paths

`sim/combat/`, `sim/party/`, `sim/expedition/expedition.gd`, `game/ui/windows/hero_stats_tab.gd`, `tests/`,
`tools/tests/runs/test_sim_hours.py`, `docs/`, `specs/383-attack-speed-is-what-it-says/`

## Open questions

None.
