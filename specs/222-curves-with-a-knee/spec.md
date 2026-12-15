# 222 — Curves with a knee: rewards that follow the stage, and a last level

- **Status:** landed
- **Milestone:** Economy pass
- **Depends on:** 221
- **Pull request:** [#223](https://github.com/zakpruitt/colony/pull/223)

## Intent

The audit of 2026-12-15 (`docs/balance.md`) found two faults under everything else. A monster's XP
and gold never grow with its level, while its health and damage grow 12% a level, so going deeper
pays nothing. And levels never end: a level costs about 50 XP more than the last, the talent tree is
full in half an hour and heroes pass level 300. This spec makes deeper pay more (but less than it
costs), gives the levels a curve that is quick at first and slow to finish, ends them at 100, and
stops the four from drifting apart. The constants were tried by the lead in a scratch copy with the
later specs' changes; alone they do not reach the targets of `docs/balance.md` (guardians and
prices come in 223 and 224).

## Requirements

- **R1. A kill pays by the monster's level.** A monster killed at level L, whose definition's
  `base_level` is B, gives each hero `round(xp * 1.06 ^ max(L - B, 0))` XP and the party the gold
  rolled between `gold_min` and `gold_max` times `1.08 ^ max(L - B, 0)`, rounded, before the
  vault's factor and the gold upgrade as now. At its base level a monster pays what it pays today.
  A guardian is paid the same way. The two growths are named constants in one place under `sim/`.
- **R2. Quests and caches follow.** `QuestDef.kill_value(level)` weighs each monster's gold and XP
  grown the same way to that level (`level - base_level` levels), so a quest's reward and a cache's
  gold and XP rise with the stage as kills do.
- **R3. The XP curve.** Reaching level n takes `20 (n - 1) + 3 (n - 1)² n² / 10` XP in total
  (whole-number division): 21 for level 2, 200 for level 5, 2,610 for level 10, 91,871 for level 24,
  1,801,730 for level 50 and 29,404,980 for level 100.
- **R4. Level 100 is the last.** `Hero.LEVEL_CAP` is 100. A hero at the cap gains no level and
  keeps no XP past the cap's total, and no `XP_GAINED` is reported for it. `TalentRules` earns as now, so a hero at the cap has 76 paragon points. On screen a
  hero at the cap shows a full XP bar and the words `Level 100, the last` where the XP numbers
  were (the hero's frame, the hero window), and no goal names a level past the cap.
- **R5. The fallen learn too.** Every hero going down is given a kill's XP, standing or fallen,
  and so is the XP of a quest's reward and of a cache. A
  fallen hero that gains a level stays fallen, at 0 health, in the fight and after it, until it is
  revived as now. So four heroes who start together stay within a level of one another however
  often one falls.
- **R6. Old saves load.** The save's version stays 13. On loading, a hero whose saved XP is below
  what its saved level costs by R3 is given that level's cost (so Zak's level-60 heroes stay 60, at
  the start of 60); one whose XP pays for more levels takes them, as now; a level above the cap
  becomes the cap with the cap's XP, and if its paragon points then number more than the cap earns
  they are all given back unspent. None of these refuses a save. A new save of that game loads
  unchanged.
- **R7. Measured.** `docs/balance.md` gains this spec's numbers: for seeds 1, 2 and 3, the
  milestones and the rows of `sim --buy-upgrades --spend-talents --winding --travel --series=180
  --minutes=1800`, beside the baseline's. Expected, from the lead's trial (not limits): level 24
  near 0.7 hours and level 50 near 6 where the baseline has 0.3 and 0.6; gold an hour rising with
  the stage instead of falling. A tool test holds the two facts that must not regress: on seed 1
  after 90 game minutes with `--travel --buy-upgrades --spend-talents --winding` the lowest level
  is under 40 (68 today), and the four are within one level of one another.
- **R8. The wiki is true.** The pages that state a monster's XP and gold, the XP a level costs, the
  last level and who earns XP say what this spec makes them.

## Interfaces

```gdscript
# sim/party/hero.gd
const LEVEL_CAP: int = 100
static func xp_for_level(level_number: int) -> int  # R3; the cap's total for any level past it
func at_cap() -> bool

# sim/expedition/kill_reward.gd (new, read-only)
class_name KillReward
const GOLD_GROWTH: float = 1.08
const XP_GROWTH: float = 1.06
static func xp(def: MonsterDef, level: int) -> int
static func gold(rolled: int, def: MonsterDef, level: int) -> int
```

`expedition.gd` is at its caps: the working out goes in `KillReward`, not in the script.

## Acceptance

`tests/acceptance/test_222_curves_with_a_knee.gd`, one test a requirement, each seen to fail first.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_kill_pays_by_level` | a goblin killed at its base level pays 14 XP; ten levels on, `round(14 * 1.06^10)` and gold in `[round(3 * 1.08^10), round(8 * 1.08^10)]`; a guardian likewise |
| R2 | `test_r2_quests_and_caches_follow` | `kill_value` at two levels ten apart differs as the growths say for a level only one monster has reached; a cache's gold on a later stage is larger |
| R3 | `test_r3_the_xp_curve` | the six totals above; each step larger than the last |
| R4 | `test_r4_the_last_level` | XP poured into a hero stops it at 100 with the cap's XP; 76 paragon points; the frame's bar is full and both places say `Level 100, the last`; no goal for level 101 |
| R5 | `test_r5_the_fallen_learn` | a fight won with one hero down: all four hold the same XP; the fallen one that levelled has 0 health after it |
| R6 | `test_r6_old_saves_load` | a version-13 save with a level-60 hero at 86,730 XP loads at level 60 with `xp_for_level(60)`; one at level 150 with 126 paragon points spent loads at 100 with 76 unspent; saving and loading again changes nothing |
| R7 | `tools/tests/godot/test_222_levels_slow_down.py` | the two facts of R7 |

## Out of scope

- Guardians, area levels, prices, any upgrade (223 on). Monster health and damage do not change.
- Any change to how many points a level earns, or to what paragon gives.
- Raising the save's version or refusing any save that loads today.

## Paths

- `sim/party/hero.gd`, `sim/expedition/kill_reward.gd`, `sim/expedition/expedition.gd`,
  `sim/expedition/side_path_rules.gd`, `sim/expedition/quest_work.gd`,
  `sim/expedition/side_path_walk.gd`, `sim/defs/quest_def.gd`, `sim/roster_save.gd`,
  `sim/talent_save.gd`, `sim/party/roster.gd`
- `game/ui/frame/hero_frame_view.gd`, `game/ui/frame/hero_frame_shown.gd`,
  `game/ui/windows/hero_readout.gd`, `game/hud/goals.gd`
- `tests/acceptance/test_222_curves_with_a_knee.gd`, `tools/tests/godot/test_222_levels_slow_down.py`
- Any existing test under `tests/` or `tools/tests/` that pins a reward's number, an XP total, a
  level reached by a time or a run's recorded hash or result: changed only as far as R1 to R5
  make it false, each named in the pull request with what it held before and holds now. A test
  that needs a hero at a level sets the level and `Hero.xp_for_level`, as most do.
- `game/dev/showcase_moments.gd`, `tools/godot/perf.gd`, `tools/godot/wiki_scene.gd`,
  `tools/godot/sim_series.gd` only if a number of theirs is made false
- `docs/balance.md`, `docs/architecture.md` ("Pace by depth", "Saving"), `docs/wiki/`

## Open questions

None.
