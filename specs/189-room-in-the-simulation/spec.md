# 189 — Room in the simulation: commands by their part, and one job a class

- **Status:** landed (provisional)
- **Milestone:** M11
- **Depends on:** 078, 112, 188
- **Pull request:** [#191](https://github.com/zakpruitt/colony/pull/191)

## Intent

`Simulation` has 20 public methods, gdlint's cap, and `Hero` and `Battle` 19: the next command the
player can give, the next thing a hero owns and the next question a fight is asked have nowhere to
go. Each of the three does more than one job. `Simulation` steps the game and also holds the
camp's buying rules, the talent commands and four questions about areas; `Hero` also keeps the
paragon points; `Battle` also chooses whom a fighter aims at. `Roster` shows the way out: a part of
the game with commands of its own is a field of the simulation, with its own queue, applied on the
step. After this spec the camp and the training commands are such fields, paragon and aim are
classes of their own, and each of the three has room for six more. Nothing the game does changes.

## What stands today

Counted on `dev` at `60b040a`. A line that calls one of the names below: 268 in 46 files under
`tests/`, and others in 26 scripts under `sim/`, `game/` and `tools/`.

| Class | Public methods | What moves |
|---|---|---|
| `Simulation` | 20 | `buy_upgrade`, `set_auto_buy` and the `auto_buy` property with `_buy`, `_apply_buys`, `_apply_auto_buy`, `_raise_health`; `take_talent`, `spend_paragon`, `reset_talents`, `reset_price` with `_apply_talents`, `_take`, `_paragon`, `_reset`; `is_area_open`, `area_progress`, `is_guardian_beaten`; `has_gathered` |
| `Hero` | 19 | `paragon_points`, `paragon_rank`, `spend_paragon`, `set_paragon_rank`, `paragon_multiplier`, with `_paragon`, `_paragon_factors`, `_count_paragon` |
| `Battle` | 19 | `allies_of`, `enemies_of`, `untouchable`, `nearest_enemy`, `best_enemy`, `hurt_ally`, with `_taunter` |

`Simulation.step` applies in this order: the auto-buy switch asked for, the upgrades asked for,
the talent commands asked for, `roster.apply`, auto-buy's own purchase, `expedition.step`. Events
reach `drain_events` in that order.

## Requirements

- **R1. Nothing the game does changes.** Written first and seen to pass on the unchanged code: a
  winding simulation of seed 7 that is stepped 20 game minutes, given a command of every moved
  kind on fixed ticks (upgrades bought, auto-buy on and off, nodes taken, paragon spent on a
  hero in a fight and out of one, a fresh start), has the same `state_hash()` every 600 ticks,
  the same kinds and ticks of events and the same `to_save()` as recorded on `dev`. It passes
  unchanged at the end (but for the receivers R2 to R5 move). Every other test passes with edits
  only where it calls a name that moved, never in what it asserts; no state hash, save field or
  `SAVE_VERSION` changes.
- **R2. The camp's commands are the camp's.** `Simulation.camp` (a `Camp`, `sim/party/camp.gd`)
  takes `buy_upgrade(id)` and `set_auto_buy(enabled)`, answers `auto_buy` and `has_gathered(id)`,
  keeps its own queue and is applied by `Simulation.step` at the two places buying is applied
  today. `Simulation` no longer declares them.
- **R3. The training commands are training's.** `Simulation.training` (a `Training`,
  `sim/party/training.gd`) takes `take_talent`, `spend_paragon` and `reset_talents` with today's
  parameters, answers `reset_price(hero)` (static), and keeps its queue as typed values (no
  untyped `[kind, hero id, what]` arrays). `Simulation` no longer declares them.
- **R4. Areas answer for themselves.** `AreaTravel` answers `is_open(area_id)`,
  `progress_of(area_id)` and `is_beaten(area_id)` with what `Simulation.is_area_open`,
  `area_progress` and `is_guardian_beaten` return today, asked as `simulation.expedition.travel`;
  the three leave `Simulation`. (`AreaTravel.progress(expedition, area_id)` exists: the lane
  decides whether the new one replaces it.)
- **R5. Paragon and aim are their own classes.** `Hero.paragon` (a `Paragon`,
  `sim/party/paragon.gd`) answers `points()`, `rank(stat)`, `multiplier(stat)` and takes
  `spend(stat)` and `set_rank(stat, to)`, as the five `Hero` methods do today; a hero's hash
  parts and saved fields are as they were. `Battle.aim` (a `BattleAim`, `sim/combat/battle_aim.gd`)
  answers the six questions under their own names; it builds no list and no object a call.
- **R6. Room.** After the change `Simulation`, `Hero` and `Battle` each have at most 14 public
  methods, and the `harness` step lists none of them as near a cap. Rows in `CAPS` hold each to
  17 (amended 2026-12-08: a row at 14 would leave a class that has 14 no room, which is what the
  spec is for).
  `simulation.gd` loses at least 150 lines.
- **R7. No new cost a tick.** A step with nothing asked for allocates nothing it does not today
  (`Camp` and `Training` return a shared empty list as `Roster.apply` does), and a fight's tick
  makes no call it does not today but the one hop to `aim`. Shown by the time of
  `python tools/dev.py sim --seed=7 --minutes=120 --winding --buy-upgrades --spend-talents`
  before and after, three runs each, in the pull request: the median no more than 3% slower.
- **R8. The docs say where a command goes.** `docs/standards.md` gains a row, "Command the player
  gives": a method on the field of `Simulation` for its part of the game (`camp`, `training`,
  `roster`, or a new class made the same way: its own queue, applied in `Simulation.step`,
  returning its events), never a new method on `Simulation` unless it is an order to the party.
  `docs/architecture.md` follows where it names what moved.

## Interfaces

```gdscript
# sim/simulation.gd
var camp: Camp
var training: Training

# sim/party/camp.gd
class_name Camp
extends RefCounted
var auto_buy: bool  # read-only outside
func buy_upgrade(id: StringName) -> void
func set_auto_buy(enabled: bool) -> void
func has_gathered(id: StringName) -> bool

# sim/party/training.gd
class_name Training
extends RefCounted
func take_talent(hero_id: int, ability_id: StringName) -> void
func spend_paragon(hero_id: int, stat: TrainingDef.Stat) -> void
func reset_talents(hero_id: int) -> void
static func reset_price(hero: Hero) -> int

# sim/party/paragon.gd
class_name Paragon
extends RefCounted
func points() -> int
func rank(stat: TrainingDef.Stat) -> int
func spend(stat: TrainingDef.Stat) -> bool
func set_rank(stat: TrainingDef.Stat, to: int) -> void
func multiplier(stat: TrainingDef.Stat) -> float

# sim/expedition/area_travel.gd
func is_open(area_id: StringName) -> bool
func progress_of(area_id: StringName) -> Vector2i
func is_beaten(area_id: StringName) -> bool
```

How `Simulation.step` applies `Camp` and `Training` (one call or two, what they are handed) is the
lane's, so long as the order above holds. The orders to the party (`set_target_depth`,
`set_auto_push`, `set_pace`, `set_guardian_order`, `set_side_paths`, `set_destination`) stay on
`Simulation`.

## Acceptance

In `tests/acceptance/test_189_room_in_the_simulation.gd`.

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_run_with_every_command_is_as_recorded` | The hashes, events and save of the run above, equal to those recorded on unchanged code |
| R2 | `test_r2_the_camp_buys` | An upgrade asked of `camp` is bought on the next step and not before; one the party cannot pay for is not; auto-buy buys at most once a second |
| R3 | `test_r3_training_applies_on_the_step` | A node, a paragon point and a fresh start asked of `training` apply on the next step in the order asked; a fresh start in a fight does nothing |
| R4 | `test_r4_areas_answer_for_themselves` | A closed area, an open one never entered and one with progress; a guardian beaten and not |
| R5 | `test_r5_paragon_and_aim` | A point spent raises the rank and the multiplier and lowers the points; with none to spend nothing changes. A taunting enemy in reach is aimed at; an untouchable one is passed over unless all are |
| R6 | `tools/tests/` beside the caps' other tests | A made-up `Simulation` of 18 public methods fails the step; one of 17 passes |
| R7 | the timings in the pull request | |
| R8 | read by the reviewer | |

## Out of scope

- `Expedition` (19 public methods, 882 lines): its own spec.
- The orders to the party, `Hero`'s talents (`talents`, `take_talent`, `set_talents` and the rest
  stay on `Hero`), `Roster`.
- Any new command, rule or number.

## Paths

- `sim/simulation.gd`, `sim/party/`, `sim/combat/`, `sim/expedition/area_travel.gd`,
  `sim/resource_save.gd`, `sim/talent_save.gd`
- Only lines that call a moved name: `game/effects/classes/`, `game/hud/area_news.gd`,
  `game/hud/defeat_note.gd`, `game/hud/goals.gd`, `game/hud/journal.gd`,
  `game/hud/resource_icon.gd`, `game/save/away_replay.gd`, `game/ui/frame/milestones.gd`,
  `game/ui/windows/area_map_window.gd`, `game/ui/windows/hero_abilities_tab.gd`,
  `game/ui/windows/hero_stats_tab.gd`, `game/ui/windows/hero_window.gd`,
  `game/ui/windows/paragon_cell.gd`, `game/ui/windows/shop_window.gd`,
  `game/ui/windows/talent_points.gd`, `game/dev/`, `tools/godot/`
- `tests/`: the new test, and in any other file only lines that call a moved name. An edit adds no
  line to a test file (`test_137` is at 979 lines, `test_156` at 965, `tests/colony_test.gd` at
  955); where a longer receiver would make the formatter wrap a line, shorten it with a local
  taken once in that test.
- `tools/dev.py` and the caps' tool test
- `docs/standards.md`, `docs/architecture.md`, `docs/wiki/technical.html` if it names a moved
  command

## Open questions

None.
