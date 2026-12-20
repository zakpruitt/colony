# 253 — Gathering trips in the simulation

- **Status:** landed on dev (2026-12-20)
- **Milestone:** Camp works
- **Depends on:** 049, 052, 112, 226
- **Pull request:** [#253](https://github.com/zakpruitt/colony/pull/253)

## Intent

A benched hero can be sent to an open area on a trip of a set length and comes back with a small haul of
that area's resource, which waits at camp until it is collected. This is the simulation's half: the rules,
the commands, the events and the save. Nothing on screen changes; the Heroes tab and the camp scene show it
in the next spec.

## Requirements

- **R1. Three trips, as data.** `data/trips/` holds three `TripDef` resources. A trip's length is in game
  minutes (the game plays 1.5 game seconds to a real second, so 180 game minutes are 2 real hours). `haul`
  is what a level 50 hero brings back from the whole trip. All six numbers are tunable data.

  | id | name | game minutes | real hours | haul | an hour |
  |---|---|---|---|---|---|
  | `short_trip` | Short trip | 180 | 2 | 60 | 30 |
  | `day_trip` | Day trip | 360 | 4 | 96 | 24 |
  | `long_trip` | Long trip | 720 | 8 | 144 | 18 |

- **R2. Sending.** `Gathering.send(hero_id, area_id, trip_id)` takes effect on the next step, with
  `TRIP_STARTED`, when the hero is benched, has no trip, is named in no waiting swap, the area is open
  (`AreaTravel.is_open`) and the trip exists; otherwise nothing happens. The area may be the one the party is
  in. Any number of benched heroes may be out at once, each on one trip.
- **R3. The haul.** A trip's haul is fixed as it starts: `floor(haul * (50 + level) / 100)` of the area's
  resource, by the hero's level then (level 50: 60, 96, 144; level 100: 90, 144, 216; level 1: 30, 48, 73).
  No upgrade, mastery or forager bonus changes it.
- **R4. Coming back.** The trip runs on ticks, whatever the party does (fighting, resting, wiped, travelling).
  On the tick its length ends the hero is back, with `TRIP_ENDED`. The haul waits with the hero for any length
  of time and is never lost.
- **R5. Called home.** `Gathering.call_home(hero_id)` on a hero who is out ends the trip on the next step,
  with `TRIP_ENDED`, its haul cut to `floor(haul * ticks out / ticks of the trip)`. A haul of nothing is
  allowed.
- **R6. Collecting.** `Gathering.collect(hero_id)` on a hero who is back gives the party the haul on the next
  step, with `TRIP_COLLECTED`, and the hero has no trip again. It marks the resource as gathered
  (`Camp.has_gathered`) as a drop does.
- **R7. A hero with a trip stays out of the party.** `Roster.swap` naming a hero who is out, or back with a
  haul not collected, does nothing. That hero stays in `Party.bench` and gives up nothing: its XP share
  (`BenchWork.teach`) and its count in the forage bonus are as a benched hero's.
- **R8. Saved, and old saves load.** Trips are saved under `trips` (each: the hero's id, the area, the trip,
  the ticks left, the haul, whether it is back), written only while a trip exists. The save version stays 13.
  A save with no `trips` loads with none. A `trips` that names an unknown hero, area or trip, a hero not on
  the bench, a hero twice, or a negative number is refused with a problem naming the field. A simulation
  with no trip has the state hash it has today; trips are in the hash while any exists. Time away is replayed
  as ticks, so a trip that ends while the player is away is back, waiting, when they return.

## Interfaces

```gdscript
# sim/defs/trip_def.gd
class_name TripDef
extends ContentDef            # answers key() and validate(), as PetDef does
@export var id: StringName
@export var display_name: String
@export var order: int
@export var game_minutes: int
@export var haul: int
func ticks() -> int

# sim/defs/content.gd
static func trip(id: StringName) -> TripDef
static func trip_ids() -> Array[StringName]   # by order

# sim/party/gathering.gd
class_name Gathering
extends RefCounted
enum State { NONE, OUT, BACK }
func send(hero_id: int, area_id: StringName, trip_id: StringName) -> void
func call_home(hero_id: int) -> void
func collect(hero_id: int) -> void
func state_of(hero_id: int) -> State
## The area and trip of the hero's trip; &"" with none.
func area_of(hero_id: int) -> StringName
func trip_of(hero_id: int) -> StringName
## Ticks until the hero is back; 0 when back or with no trip.
func ticks_left(hero_id: int) -> int
## What the trip brings: the whole haul while out, what waits when back; 0 with no trip.
func haul_of(hero_id: int) -> int
## What a trip started now would bring.
func haul_for(hero_id: int, trip_id: StringName) -> int
## How many heroes are back with a haul not collected.
func waiting() -> int
func apply(tick: int) -> Array[SimEvent]
func hash_parts() -> Array

# sim/simulation.gd
var gathering: Gathering       # applied each step after roster

# sim/sim_event.gd, added after the last kind
TRIP_STARTED,    # source_id: the hero, target_id: the area's place in Content.area_ids(), amount: the haul
TRIP_ENDED,      # source_id: the hero, amount: the haul waiting, flag: called home
TRIP_COLLECTED,  # source_id: the hero, target_id: the resource's place in Content.resource_ids(), amount
```

`sim/trip_save.gd` (`TripSave`, with `write`, `read`, `check` as `PetSave` has them).

## Acceptance

`tests/acceptance/test_253_gathering_trips.gd`, one test a requirement, each with its refusals:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_three_trips` | The three defs, their numbers and `ticks()`; each `validate()` clean, and a def with no minutes or no haul is not |
| R2 | `test_r2_sending` | A send takes effect on the next step with its event; a fielded hero, a hero already out, a closed area, an unknown trip and a hero in a waiting swap each do nothing; two heroes out at once |
| R3 | `test_r3_the_haul` | The nine hauls of the table at levels 1, 50 and 100; a level gained while out and a forager rank change nothing |
| R4 | `test_r4_coming_back` | Out one tick before the end, back on it, through a wipe and a journey; the haul still waits 100,000 ticks later |
| R5 | `test_r5_called_home` | Called home at a quarter of a long trip: a quarter of the haul; called home on the first tick: nothing; calling a hero who is back or has no trip does nothing |
| R6 | `test_r6_collecting` | The party's resource rises by the haul, the event, the resource counts as gathered; collecting a hero who is out does nothing |
| R7 | `test_r7_out_of_the_party` | A swap naming a gatherer, out or back, does nothing, and works after collecting; the gatherer is given the bench's XP share and counts in the forage bonus |
| R8 | `test_r8_saved` | A save with a hero out and one back loads the same through JSON; a save with no `trips` loads; each bad `trips` is refused by name; a fresh simulation's save keys and state hash are today's; trips stepped through 8 hours of ticks at once end as stepped a tick at a time |

## Out of scope

Anything on screen: the Heroes tab's Send, the pennant, the Camp button's count, the away report's lines
(their specs follow). Trips that fail, a hero hurt or lost, XP from a trip, a trip to a closed area, queues
of trips, sending the four going down, any change to what the party itself gathers or to a price. The
`sim` tool's summary and `docs/balance.md` (the balance run's spec).

## Paths

- `sim/party/gathering.gd`, `sim/trip_save.gd`, `sim/defs/trip_def.gd` (new), `data/trips/` (new)
- `sim/defs/content.gd`, `sim/simulation.gd`, `sim/sim_event.gd`, `sim/party/roster.gd`, `sim/party/camp.gd`
  (a way to mark a resource gathered on the step a haul is collected)
- `tools/godot/run_sim.gd` (only its inner class named `Gathering`, renamed so the new class is not hidden)
- `tests/acceptance/test_253_gathering_trips.gd`, `tests/unit/test_save_progress.gd`
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
