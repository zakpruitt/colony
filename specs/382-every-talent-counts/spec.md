# 382 — Every talent counts

- **Status:** landed, provisional
- **Milestone:** What there is, made clean
- **Depends on:** 050, 056, 125, 348, 361, 362
- **Pull request:** [#382](https://github.com/zakpruitt/colony/pull/382)

## Intent

On 2026-12-26 Zak asked for the code and the mechanics there are to be made very clean. A fighter carries
one burn and one bleed at a time, and the stronger one wins, so talents that add another do next to
nothing: on a tough enemy the Rogue's Throat Cut adds 5% of what its card promises, the Knight's Searing
Edge 0%, two of the Witch Doctor's swarms 0%. The same rule lets a short stun cut a long one off, and what
an ability leaves to land a moment later around its target is lost whenever the target dies first, which
in a pack is between a quarter and nine tenths of the time. After this every talent does what it says, and
the game keeps the pace it has.

## Requirements

- **R1. Burns, bleeds, chills and mends add up.** Each effect that leaves one counts for its whole time at
  its own strength, whatever else burns, bleeds, chills or mends on that fighter, and whoever put it there.
  The same effect of the same fighter put on again starts its time over and is not counted twice.
- **R2. They still work together once a second.** A fighter's burning is one blow a second from each
  fighter who set it burning, the sum of what that one put there, and is credited to them; so with
  bleeding, chilled and mending. The screen and the Tally name each such blow for what it is.
- **R3. Nothing cuts a status short.** Any other status put on again keeps the stronger amount, as now, and
  the later end.
- **R4. What lands around a target lands around where it fell.** An effect that comes later around its
  target lands on whoever is there though the target has died. One aimed at the target alone still lands
  on nobody.
- **R5. Whirl of Coals begins only with an enemy within its spins' reach**, 2 tiles.
- **R6. Each talent gives what it says.** With every other talent of the class, on one enemy that does not
  die (three for one that rains on many), a talent that leaves a burn or a bleed adds at least nine tenths
  of what its data promises.
- **R7. The game keeps its pace.** The amounts of burns and bleeds are set so that no class with every
  talent deals more than 6% more or less at level 24 than before, against one enemy or three, and the
  milestones stay in the bands `test_sim_hours` holds them to. The Deep Maw's window there begins at
  11 hours in place of 12.5: over twelve seeds it already fell at 11.9 before this, where the three the
  test plays had it at 12.7. How long the game should take is Zak's to settle.

## Interfaces

```gdscript
# AbilityEffect: the statuses that work each second, and so add up.
const EACH_SECOND: Array[Status]

# CombatStatus
class Dose  # what one effect of one fighter does each second, and until when
var doses: Array[Dose]
func put_on(source: int, ability: StringName, effect: AbilityEffect, strength: float, until: int) -> void
func each_second(tick: int) -> Dictionary[int, float]  # by who put it there

# ShownStatus, in place of pulses_on
func works_for(source: int, tick: int) -> bool
func ability_from(source: int) -> StringName
```

`STATUS_BEGAN` keeps its amount: the ticks of what was put on now, not of the status as a whole.

## Acceptance

One test per requirement, in `tests/acceptance/test_382_every_talent_counts.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_two_bleeds_add_up` | two effects of one fighter, and of two, each for its own time |
| R1 | `test_r1_the_same_bleed_again_starts_over` | one effect put on twice is worth one, for longer |
| R1 | `test_r1_mends_add_up` | the same for a mend |
| R2 | `test_r2_one_blow_a_second_from_each` | one HIT a second for each fighter, the sum of its own, credited |
| R2 | `test_r2_the_tally_names_each_blow` | `AbilityCredit` calls each a bleed, and a strike of the same tick a strike |
| R3 | `test_r3_a_short_stun_leaves_a_long_one` | a stun, a slow and a shield keep the later end, on screen too |
| R4 | `test_r4_it_lands_where_the_target_fell` | the ones near are hit, the ones far are not |
| R4 | `test_r4_one_on_the_target_is_still_lost` | and nothing is told |
| R5 | `test_r5_a_whirl_waits_for_an_enemy_in_reach` | none is begun at 3 tiles, one is at 2 |
| R6 | `test_r6_each_talent_gives_what_it_says` | every burn and bleed talent of every class |
| R7 | `tools/tests/runs/test_sim_hours.py` | the milestones |

Spec 125's R5 said an effect around a dead target lands on nobody, and spec 050's that a status put on
again is replaced; their tests say the new rule.

For Zak's playtest: the numbers over a Rogue's enemy, which are bigger and no more of them.

## Out of scope

Attack speed (spec 383). The talents' trees and words. Healing power, which does not grow with level.

## Paths

`sim/combat/`, `sim/defs/ability_effect.gd`, `data/abilities/`, `game/effects/`, `tests/`,
`tools/tests/runs/test_sim_hours.py`, `docs/`, `specs/382-every-talent-counts/`

## Open questions

None.
