# 255 — The kiln in the simulation

- **Status:** landed on dev (2026-12-20)
- **Milestone:** Camp works
- **Depends on:** 049, 052, 253
- **Pull request:** [#254](https://github.com/zakpruitt/colony/pull/254)

## Intent

The camp gets its first workshop: a kiln that takes clay and embers and fires them, one batch at a time, into
firebrick, a new material nothing else gives. It is built and raised through four levels, runs with nobody at
it, and stands idle when its queue runs out. This is the simulation's half: rules, commands, events and the
save. Nothing on screen changes, and nothing spends firebrick yet (the Beacon does).

## Requirements

- **R1. The kiln and firebrick are data.** `data/workshops/kiln.tres` (a `WorkshopDef`) and
  `data/materials/firebrick.tres` (a `MaterialDef`). A material is not a zone resource: it is not in
  `Content.resource_ids()`, no area drops it, no upgrade's price names it, and the purse does not list it.
  Every number below is tunable data.

  | Level | Name | Gold | Batches held (one firing, the rest waiting) | A batch takes |
  |---|---|---|---|---|
  | 1 | Kiln | 20,000 | 1 | 180 game minutes (2 real hours) |
  | 2 | Woodpile | 40,000 | 2 | 180 |
  | 3 | Potter | 60,000 | 2 | 135 (1:30) |
  | 4 | Clay store | 120,000 | 4 | 135 |

  A batch costs 400 clay and 150 embers and makes 10 firebrick. The kiln can first be built once Ember Deep
  is open (`opened_by` on the def).
- **R2. Building and raising.** `Works.build(workshop_id)` buys the next level on the next step, with
  `WORKSHOP_BUILT`, when its area is open and the party has the gold, which is paid; otherwise, or at level
  4, nothing happens. A level raised while a batch fires leaves that batch its length; the next batch takes
  the new one.
- **R3. Queueing.** `Works.queue(workshop_id)` adds one batch on the next step, with `BATCH_QUEUED`, when the
  kiln is built, holds fewer batches than its level allows and the party has both resources, which are paid
  then; otherwise nothing happens. A batch added to an idle kiln starts firing on that step.
- **R4. Firing.** One batch fires at a time, on ticks, whatever the party does. On the tick its length ends
  its firebrick goes into the store on its own, with `BATCH_FIRED`, and the next batch waiting starts on that
  same tick. Nothing is collected by hand and nothing is ever lost.
- **R5. Idle.** A built kiln holding no batch is idle (`Works.idle`) and stays so until a batch is queued.
- **R6. Use is counted.** The kiln counts every batch it has fired, for good. `Works.finish` is 0, then 1, 2
  and 3 once 25, 100 and 400 batches have been fired (`finish_at` on the def).
- **R7. The store.** `Works.material(id)` is how much of a material the colony holds; `Works.spend(id, amount)`
  takes some on the next step when that much is held (the Beacon's spec is its first caller).
- **R8. Saved, and old saves load.** The works are saved under `works` (each workshop's level, the batches it
  holds, the ticks left of the one firing, its batches fired; each material held), written only once a
  workshop is built. The save version stays 13; a save with no `works` loads with nothing built. A `works`
  naming an unknown workshop or material, a level past the last, more batches than the level holds, or a
  negative number is refused with a problem naming the field. A simulation with nothing built has the state
  hash it has today. Time away is replayed as ticks: a kiln left with two batches has fired both and stands
  idle eight hours later.

## Interfaces

```gdscript
# sim/defs/material_def.gd
class_name MaterialDef
extends ContentDef
@export var id: StringName
@export var display_name: String   # "Firebrick"
@export var plural: String         # "firebrick"

# sim/defs/workshop_def.gd
class_name WorkshopDef
extends ContentDef
@export var id: StringName
@export var display_name: String
@export var opened_by: StringName               # an area id
@export var inputs: Dictionary[StringName, int]  # resource id to amount, a batch
@export var output: StringName                  # a material id
@export var amount: int
@export var level_names: Array[String]
@export var level_gold: Array[int]
@export var level_holds: Array[int]
@export var level_minutes: Array[int]           # game minutes a batch
@export var finish_at: Array[int]

# sim/defs/content.gd
static func workshop(id: StringName) -> WorkshopDef
static func workshop_ids() -> Array[StringName]
static func material(id: StringName) -> MaterialDef
static func material_ids() -> Array[StringName]

# sim/party/works.gd
class_name Works
extends RefCounted
func build(workshop_id: StringName) -> void
func queue(workshop_id: StringName) -> void
func spend(material_id: StringName, amount: int) -> void
func level(workshop_id: StringName) -> int            # 0: not built
func can_build(workshop_id: StringName) -> bool
func can_queue(workshop_id: StringName) -> bool
func held(workshop_id: StringName) -> int             # batches, the one firing counted
func ticks_left(workshop_id: StringName) -> int       # of the batch firing; 0 when idle
func idle(workshop_id: StringName) -> bool            # built and holding none
func fired(workshop_id: StringName) -> int
func finish(workshop_id: StringName) -> int
func material(material_id: StringName) -> int
func apply(tick: int) -> Array[SimEvent]
func hash_parts() -> Array

# sim/simulation.gd
var works: Works               # applied each step after gathering

# sim/sim_event.gd, added after the last kind. source_id: the workshop's place in Content.workshop_ids()
WORKSHOP_BUILT,   # amount: the level reached
BATCH_QUEUED,     # amount: batches held after it
BATCH_FIRED,      # amount: what it made, flag: the kiln is idle after it
```

`sim/works_save.gd` (`WorksSave`, with `write`, `read`, `check` as `PetSave` has them).

## Acceptance

`tests/acceptance/test_255_the_kiln.gd`, one test a requirement, each with its refusals:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_the_kiln_is_data` | The table's numbers from the def; `validate()` clean, and not for uneven level lists, an unknown input or output; firebrick is in no resource list and no upgrade's price |
| R2 | `test_r2_building` | Not before Ember Deep opens, not without the gold; each level paid and told; a fifth does nothing; a level raised mid-batch leaves that batch its end |
| R3 | `test_r3_queueing` | Paid on the next step; refused unbuilt, full (at each level's count) and short of either resource; a batch into an idle kiln fires at once |
| R4 | `test_r4_firing` | Not fired a tick early, fired on the tick, the store up by 10, the next starts on that tick; through a wipe and a journey |
| R5 | `test_r5_idle` | Idle when built, not while a batch is held, idle again after the last, still idle 100,000 ticks on |
| R6 | `test_r6_use_is_counted` | The finish at 24, 25, 100 and 400 batches fired |
| R7 | `test_r7_the_store` | A spend within the store takes it; one past it takes nothing |
| R8 | `test_r8_saved` | A kiln mid-batch with one waiting loads the same through JSON; no `works` loads unbuilt; each bad `works` refused by name; a fresh simulation's save keys and hash are today's; eight hours stepped at once end as stepped a tick at a time |

## Out of scope

Anything on screen: the kiln and the potter in the camp, the Works rows, the count, the away lines. Taking
a queued batch back, a kiln that queues by itself, a second recipe or workshop, a helper hero, wages. The
Beacon. The `sim` tool's summary and `docs/balance.md` (the balance run's spec).

## Paths

- `sim/party/works.gd`, `sim/works_save.gd`, `sim/defs/workshop_def.gd`, `sim/defs/material_def.gd` (new)
- `data/workshops/`, `data/materials/` (new)
- `sim/defs/content.gd`, `sim/simulation.gd`, `sim/sim_event.gd`
- `tests/acceptance/test_255_the_kiln.gd`, `tests/unit/test_save_progress.gd`
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
