# 257 — The Beacon in the simulation

- **Status:** in-progress, provisional
- **Milestone:** Camp works
- **Depends on:** 255
- **Pull request:** —

## Intent

Firebrick gets its use: the Beacon, the colony's first great work, raised in four stages that each cost
firebrick. This is the simulation's half: the stage, the command, the event and the save. What a stage looks
like at camp and what its light does in the labyrinth are the next spec's; the stage changes no number of
the fight, the gold or the XP.

## Requirements

- **R1. The Beacon is data.** `data/great_works/beacon.tres` (a `GreatWorkDef`): its material (firebrick)
  and its stages in order, each with a name, a line saying what is seen, and a price. All tunable.

  | Stage | Name | Firebrick | Seen |
  |---|---|---|---|
  | 1 | Footing | 10 | "A stone base at camp. The party's torch burns wider." |
  | 2 | Tower | 30 | "The tower stands. Dark stretches show their monsters sooner." |
  | 3 | Lamp room | 60 | "A lit window. Side paths glow from a distance." |
  | 4 | The light | 150 | "A beam over the camp. Every stage is lit to its walls." |

- **R2. Raising.** `Works.raise(great_work_id)` builds the next stage on the next step, with
  `GREAT_WORK_RAISED`, when the colony holds the stage's price in the material, which is paid from the store;
  otherwise, or at the last stage, nothing happens. Stages are built in order, one a command.
- **R3. Read.** `Works.stage(great_work_id)` is the stages built (0 to 4) and `Works.can_raise` whether the
  next can be paid now.
- **R4. It changes no count.** With the Beacon at any stage, a seeded run's gold, XP, kills and depth after
  an hour are those of the same run with no Beacon.
- **R5. Saved, and old saves load.** The stage is saved inside `works` (`great_works`: id to stage), written
  only once a stage is built. A `works` with no `great_works`, and a save with no `works`, load with none
  built. An unknown great work, or a stage past the last or below 0, is refused naming the field. A
  simulation with no stage built has the state hash it has without this spec.

## Interfaces

```gdscript
# sim/defs/great_work_def.gd
class_name GreatWorkDef
extends ContentDef
@export var id: StringName
@export var display_name: String          # "The Beacon"
@export var material: StringName
@export var stage_names: Array[String]
@export var stage_lines: Array[String]
@export var stage_prices: Array[int]

# sim/defs/content.gd
static func great_work(id: StringName) -> GreatWorkDef
static func great_work_ids() -> Array[StringName]

# sim/party/works.gd
func raise(great_work_id: StringName) -> void
func stage(great_work_id: StringName) -> int
func can_raise(great_work_id: StringName) -> bool

# sim/party/great_works.gd: the stages built, held by Works as `great`; Works' three methods ask it.
# Nothing outside the class writes a stage but its own restore(), which the save calls.
class_name GreatWorks
extends RefCounted
func stage(great_work_id: StringName) -> int
func restore(great_work_id: StringName, built: int) -> void
func any() -> bool
func hash_parts() -> Array

# sim/sim_event.gd, added after the last kind
GREAT_WORK_RAISED,   # source_id: its place in Content.great_work_ids(), amount: the stage reached
```

## Acceptance

`tests/acceptance/test_257_the_beacon.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_beacon_is_data` | The table from the def; `validate()` clean, and not for uneven lists, an unknown material or a price of 0 |
| R2 | `test_r2_raising` | Each stage paid from the store and told; one firebrick short does nothing; two commands in a step build two stages when both can be paid and one when not; a fifth does nothing |
| R3 | `test_r3_read` | `stage` and `can_raise` before and after each |
| R4 | `test_r4_no_count_changes` | Two runs of one seed, one with the Beacon at stage 4, an hour each: the same gold, XP, kills and depth |
| R5 | `test_r5_saved` | Stage 2 through JSON; the old shapes load; each bad value refused by name; an unbuilt simulation's hash is today's |

## Out of scope

Anything on screen: the Beacon at camp, its rows, the light in the labyrinth. A second great work. A stage
that changes combat, gold, XP or the rest. Taking a stage down.

## Paths

- `sim/defs/great_work_def.gd` (new), `data/great_works/` (new)
- `sim/party/great_works.gd` (new), `sim/simulation.gd` (the comment on when the works are hashed),
  `docs/guides/caps.md`
- `sim/party/works.gd`, `sim/works_save.gd`, `sim/defs/content.gd`, `sim/sim_event.gd`
- `tests/acceptance/test_257_the_beacon.gd`, `tests/unit/test_save_progress.gd`
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
