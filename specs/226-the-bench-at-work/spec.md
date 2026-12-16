# 226 — The bench at work, and provisions

- **Status:** landed
- **Milestone:** Economy pass
- **Depends on:** 225
- **Pull request:** [#232](https://github.com/zakpruitt/colony/pull/232)

## Intent

Four heroes go down and up to four more wait on the bench, earning nothing: a hero swapped in
late is a liability, and the target of all eight heroes at level 100 would be eight times one
hero's road. And a player away overnight comes back to eight hours banked however long they
slept. This spec adds three upgrades to the Colony's shelf (225) that put the bench to work and
stretch the time away, each a row of data and one rule: the overarching upgrades that make the
colony, not a hero, the thing that grows. (It takes in what the plan called 228, provisions.)

## Requirements

- **R1. Three more things an upgrade can raise.** `UpgradeDef.Stat` gains `BENCH_XP`, `FORAGE`
  and `AWAY`; each is read through `Upgrades` as the others are.
- **R2. Drill Yard.** `drill_yard`, shelf `COLONY`, opened by `claypits`, 5 ranks, `BENCH_XP`
  0.1 a rank. Whenever the heroes going down are given XP (a kill's, a quest's, a cache's), each
  benched hero below the level cap is given that amount times the Drill Yard's share (rank 5:
  half), rounded, after Deep Lore; it levels and earns talent points as any hero does, with the
  same events. At rank 0 the bench earns nothing, as today. The bench is taught from the reward
  itself, so it learns when the four going down are at the cap or fallen too.
- **R3. Foragers.** `foragers`, `COLONY`, opened by `mossy_hollow`, 10 ranks, `FORAGE` 0.02 a
  rank. Every resource the party is given (a drop, a cache's, a quest's) is multiplied by one
  plus rank times 0.02 times the number of benched heroes, and the fraction left over is kept for
  that resource and added to the next (so 1.16 a drop gives an extra one every sixth or seventh
  drop, by the same arithmetic on every machine; the kept fractions are saved, in the state hash
  only when not all zero). With nobody benched it does nothing, and the row says so.
- **R4. Provisions.** `provisions`, `COLONY`, opened by `old_crypt`, 8 ranks, `AWAY` 2 a rank:
  the time away the game plays back is 8 hours plus 2 a rank, 24 at the last. `Main` asks the
  simulation for the cap (`Simulation.away_cap_seconds()`); the away report's "the first N hours"
  words follow it.
- **R5. Their prices.** All `every_resource`, `resource_from_rank` 0:

  | id | name | gold: base, growth | each resource: base, growth |
  |---|---|---|---|
  | `foragers` | Foragers | 8,000, 1.45 | 3, 1.3 |
  | `drill_yard` | Drill Yard | 15,000, 1.9 | 5, 1.5 |
  | `provisions` | Provisions | 25,000, 1.7 | 6, 1.4 |

  Each has its `opened_line` and a placeholder picture. They sit on the Colony tab after 225's
  four, in the table's order; the tab scrolls or the window grows as the Camp's tabs already do
  for seven rows (the lane looks at both rooms and says which).
- **R6. Said on screen.** A Colony row's line says what the upgrade does now in the colony's own
  numbers: `Benched heroes earn 30% of XP` , `4 benched heroes: +32% resources` (`Nobody benched`
  when so), `Away time kept: 14 hours`. The Camp's Heroes tab shows a benched hero's level
  rising (it already shows the level) and the journal tells a benched hero's level-up in one
  line a level, never more than one line a hero a real minute.
- **R7. Auto-buy, the tools, old saves.** Auto-buy and `sim --buy-upgrades` buy them as any
  upgrade. A save from before has them at rank 0 and no kept fractions; the version stays 13 and
  the state hash is unchanged while all three are at rank 0.
- **R8. Measured.** `docs/balance.md` gains this spec's rows on seeds 1 to 3 (the 225 command, 45
  hours, with the four waiting classes recruited as they can be: the lane adds `--recruit` to
  `tools/dev.py sim` if no flag does it, off by default): the benched heroes' levels beside the
  fielded at 15, 30 and 45 hours, resources held, and what moved against 225's rows. A tool test
  holds the shape: seed 1, 900 game minutes with `--recruit`, a benched hero is above level 10 and
  below the lowest fielded hero.
- **R9. The wiki is true.** The Camp's page lists the three with their numbers; the loop page's
  time-away paragraph gives the new cap.

## Interfaces

```gdscript
# sim/party/upgrades.gd
func bench_share() -> float
func forage_bonus(benched: int) -> float
# sim/simulation.gd
func away_cap_seconds() -> float
# sim/expedition/bench_work.gd: gives the bench its XP and keeps the foragers' fractions
class_name BenchWork
```

`expedition.gd` is at its cap (750 lines, 13 public methods): the bench's XP and the foragers'
arithmetic live in `BenchWork`, which `Expedition` holds and tells.

## Acceptance

`tests/acceptance/test_226_the_bench_at_work.gd`, a test a requirement (`test_r1_…` to
`test_r7_…`), each written first and seen to fail: R2 with a kill's, a quest's and a cache's XP at
ranks 0, 3 and 5, a benched hero at the cap given none, a level-up's events; R3 with 0, 1 and 4
benched at ranks 0, 5 and 10 over 50 drops (the total exact), the fractions through a save and a
load and in the hash; R4 with the cap at ranks 0, 4 and 8 through `Main`'s own clamp and the
report's words; R6 by the rows' and the journal's words and the minute's limit; R7 with an old
save and the hash. R8's shape is `tools/tests/godot/test_226_the_bench_grows.py`. The lane shoots
the Colony tab with seven rows at both rooms and the Heroes tab with a risen bench.

## Out of scope

- Area mastery (227), fitting hours (229), any change to who may be benched or swapped.
- Benched heroes fighting, resting or being shown in the world.

## Paths

- `sim/defs/upgrade_def.gd`, `sim/party/upgrades.gd`, `sim/expedition/bench_work.gd`,
  `sim/expedition/expedition.gd`, `sim/expedition/resource_drops.gd`, `quest_work.gd`,
  `side_path_walk.gd`, `sim/simulation.gd`, `sim/resource_save.gd`
- `data/upgrades/`, `assets/sprites/ui/` (three pictures) and where the upgrade pictures are named
- `game/main.gd`, `game/save/away_replay.gd`, `game/hud/away_report.gd` and whatever words the
  time away, `game/hud/journal.gd`, `game/ui/windows/shop_window.gd`, `shop_row.gd`,
  `roster_tab.gd`, `roster_card.gd`, `window_keys.gd` and `game/ui/key_book.gd` (the number keys reach
  every row of a tab: 6 and 7 too), `game/audio/sound_player.gd` (a benched hero's level makes
  no sound), `game/hud/cache_reader.gd` (a cache's XP counts the four going down)
- `tools/dev.py`, `tools/godot/run_sim.gd`, `tools/godot/sim_series.gd`, `tools/tests/`
- `tests/acceptance/test_226_the_bench_at_work.gd`, `tests/support/`, and existing tests that list
  every upgrade, the Colony's rows, a save's keys (`test_014`, `test_093`,
  `tests/unit/test_save_progress.gd`) or pin the eight hours away, changed only that far and named
  in the pull request
- `docs/balance.md`, `docs/architecture.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
