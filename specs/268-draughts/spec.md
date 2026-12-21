# 268 — Draughts, in the simulation

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 255, 264, 266
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

The camp's works make things, but nothing the camp makes reaches the party in the labyrinth. After this
the apothecary's tonics can be poured as a draught: a boon to the whole party that lasts two real hours
and then runs out. It is the camp's hand on the run (a keen draught for a guardian that holds the way, a
lucky one before a long farm) and a reason to look in: a draught is finite, and pouring the next is the
player's choice. This is the simulation's half; the next spec shows it.

## Requirements

- **R1. Four draughts, as data.** `data/draughts/` holds `DraughtDef` resources; every number is tunable
  data. A draught's length is in game minutes (180 are 2 real hours at the game's pace).

  | id | name | raises | by | game minutes | price |
  |---|---|---|---|---|---|
  | `keen_draught` | Keen draught | `DAMAGE` (damage and healing) | 10% | 180 | 6 tonics |
  | `stout_draught` | Stout draught | `HEALTH` (maximum health) | 10% | 180 | 6 tonics |
  | `lucky_draught` | Lucky draught | `GOLD` | 15% | 180 | 6 tonics |
  | `wise_draught` | Wise draught | `XP` | 15% | 180 | 6 tonics |

  `validate()` refuses an unknown material, a price or a length below 1, an amount not above 0, and a
  stat other than these four.
- **R2. Pouring.** `Draughts.pour(id)` takes effect on the next step, with `DRAUGHT_POURED`, when the
  draught exists and the works' store holds its price in its material; the price leaves the store on
  that step. Otherwise nothing happens. One draught runs at a time: pouring while one runs ends that one
  at once, with nothing given back and no `DRAUGHT_SPENT`, and starts the new one whole.
- **R3. What it does.** While a draught runs, `Upgrades.multiplier` of its stat is what the ranks give
  times `1 + amount` (the Camp's and the Colony's ranks add up as today; the draught multiplies their
  sum), for everything that reads it: a hero's damage and healing, its maximum health, the gold of kills
  and caches, the XP of everything. No other stat moves. A stout draught poured heals each living hero by
  the health it adds, as a rank of Stout Armor does; as it ends a hero's health is held to its maximum
  again.
- **R4. Running out.** It runs on ticks, whatever the party does (fighting, resting, wiped, on a
  journey) and through time away, which is replayed as ticks. On the tick its length ends it stops, with
  `DRAUGHT_SPENT`. Nothing renews it.
- **R5. Asked.** `Draughts.running()` is the draught running (`&""` for none), `ticks_left()` its ticks
  (0 for none), `can_pour(id)` whether a pour asked now would take effect.
- **R6. Saved, and old saves load.** A running draught is saved under `draught` (`id`, `ticks_left`),
  written only while one runs. The save version stays 13. A save without it loads with none; an unknown
  id or ticks below 1 or above the draught's length is refused with a problem naming the field. A
  simulation that has never poured has the state hash it has today; a running draught is in the hash.
- **R7. What does not change.** A run that pours nothing is today's, tick for tick: `python tools/dev.py
  sim` prints what it prints on `dev` for seed 3 over 60 game minutes.

## Interfaces

```gdscript
# sim/defs/draught_def.gd
class_name DraughtDef
extends ContentDef
@export var id: StringName
@export var display_name: String
@export var order: int
@export var stat: UpgradeDef.Stat
@export var amount: float
@export var game_minutes: int
@export var material: StringName
@export var price: int
func ticks() -> int

# sim/defs/content.gd
static func draught(id: StringName) -> DraughtDef
static func draught_ids() -> Array[StringName]   # by order

# sim/party/draughts.gd
class_name Draughts
extends RefCounted
func pour(id: StringName) -> void
func can_pour(id: StringName) -> bool
func running() -> StringName
func ticks_left() -> int
func apply(tick: int) -> Array[SimEvent]
func hash_parts() -> Array

# sim/simulation.gd
var draughts: Draughts        # applied each step after works

# sim/party/upgrades.gd
## Sets what a draught adds to [param stat]'s factor: multiplier(stat) is the ranks' sum times
## 1 + amount. 0 clears it.
func set_boon(stat: UpgradeDef.Stat, amount: float) -> void

# sim/sim_event.gd, added after the last kind
DRAUGHT_POURED,   # source_id: the draught's place in Content.draught_ids(), amount: its ticks
DRAUGHT_SPENT,    # source_id: the draught's place
```

`sim/draught_save.gd` (`DraughtSave`, with `write`, `read`, `check` as `TripSave` has them). How the
price leaves the works' store on the step of the pour is the lane's (`Works.spend` waits a step today).

## Acceptance

`tests/acceptance/test_268_draughts.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_four_draughts` | The four defs and their numbers; each validates; each refusal |
| R2 | `test_r2_pouring` | A pour takes effect on the next step with its event and the store 6 lower; with 5 tonics, or an unknown id, nothing; a second pour replaces the first, costs again and sends no `DRAUGHT_SPENT` |
| R3 | `test_r3_what_it_does` | For each draught, with ranks bought on both shelves: the stat's multiplier is the ranks' times 1 + amount and every other stat's is unchanged; a kill's gold and XP and a hero's blow under the draught against a twin without; the stout draught's heal and the hold at its end |
| R4 | `test_r4_running_out` | Running one tick before its length, spent on it with the event, through a wipe and a journey; the multiplier back to the ranks' alone |
| R5 | `test_r5_asked` | `running`, `ticks_left` and `can_pour` before, during and after |
| R6 | `test_r6_saved` | A running draught loads the same through JSON and runs out on the same tick as a twin not saved; a save without it loads; each refusal by name; a fresh simulation's state hash and save keys are today's |
| R7 | `test_r7_unchanged_without_one` | Two runs of one seed over 20 game minutes, one given tonics it never pours, end with equal party and expedition hash parts |

## Out of scope

Anything on screen (the next spec). A queue of draughts, renewing by itself, two at once, a draught for
one hero, draughts that change a fight's rules, other stats, a draught found or dropped. The `sim`
tool's player and `docs/balance.md` (the round's balance spec plays a party that keeps one poured and
fits the amounts).

## Paths

- `sim/party/draughts.gd`, `sim/draught_save.gd`, `sim/defs/draught_def.gd` (new), `data/draughts/` (new)
- `sim/party/upgrades.gd`, `sim/party/works.gd`, `sim/defs/content.gd`, `sim/simulation.gd`,
  `sim/sim_event.gd`; `sim/party/hero.gd` or `sim/party/party.gd` only for the hold of health at a stout
  draught's end
- `tests/acceptance/test_268_draughts.gd`, `tests/unit/test_save_progress.gd`,
  `tests/acceptance/test_093_side_paths_and_caches.gd` only if its `SAVE_KEYS` must not gain a key (it
  must not: a fresh save has none)
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
