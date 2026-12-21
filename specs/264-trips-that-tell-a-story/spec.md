# 264 — Trips that tell a story, in the simulation

- **Status:** provisional
- **Milestone:** Camp, second round
- **Depends on:** 253, 255
- **Pull request:** —

Status is one of `draft`, `approved (YYYY-MM-DD)`, `provisional`, `in-progress`, `landed`.

## Intent

Today every trip is the same: a hero goes, a number comes back. After this a trip is worth choosing and
worth reading: each class has a knack for one area and brings more from it, a trip that runs its whole
length may turn up a find (a purse of gold, a windfall, a little of a workshop's material), longer trips
find more often, and every trip that ends has a tale, one line of data saying how it went. This is the
simulation's half: the rules, the data, the save. The next spec shows the tale and the find on screen.

## Requirements

- **R1. A knack, as data.** `HeroClassDef` gains `knack: StringName`, an area's id, or `&""` for none. A
  hero sent to its class's knack area brings a quarter more: the haul fixed as the trip starts is
  `floor(haul * (50 + level) / 100 * 5 / 4)` (whole-number arithmetic, the multiplication first: level 50 on
  the short trip, 15, becomes 18). Any other area is as today. `Gathering.KNACK_NUMERATOR` 5 and
  `KNACK_DENOMINATOR` 4 are constants. The eight, two an area:

  | Area | Classes |
  |---|---|
  | Mossy Hollow | Cleric, Ranger |
  | The Claypits | Knight, Bard |
  | The Old Crypt | Rogue, Witch Doctor |
  | Ember Deep | Mage, Tinker |

  `HeroClassDef.validate()` names a `knack` that is not an area. `Gathering.haul_for` takes the area and
  answers with the knack counted; without an area it answers as today.
- **R2. Finds, as data.** `data/finds/` holds `FindDef` resources: an id, a name, an `order`, a `weight`
  (its share among the finds), a `kind` and an `amount`. Three to begin with, every number tunable data:

  | id | name | weight | kind | amount | What it gives when the haul is collected |
  |---|---|---|---|---|---|
  | `purse` | A lost purse | 50 | `GOLD` | 20 | Gold worth that many average kills of the stage the party is on as the trip ends (the kill's worth a cache's gold is counted from, `SidePathRules`), at least 1, fixed then |
  | `windfall` | A windfall | 35 | `HAUL` | 50 | That many percent more of the trip's own haul, rounded down, at least 1 |
  | `salvage` | Salvage | 15 | `MATERIAL` | 2 | That many of one material, for every 180 game minutes of the trip (2, 4, 8), into the works' store |

  `salvage` can only be found while a workshop is built, and gives the output of the built workshop that
  comes first in `Content.workshop_ids()`; while none is built its weight counts as 0.
- **R3. Finding.** `TripDef` gains `find_chance: float`: 0.2 for the short trip, 0.35 for the day trip, 0.5
  for the long trip (tunable data; `validate()` refuses one outside 0 to 1). On the tick a trip's length
  ends, and only then, the trip finds something with that chance, and which find is drawn by weight. A hero
  called home finds nothing. The draw is made from a `SimRng` of the game's seed, the hero's class id and
  the tick, forked for nothing else: no other stream moves, and two simulations of one seed given the same
  commands find the same things, as does one saved and loaded mid-trip.
- **R4. Tales, as data.** `data/tales/` holds `TaleDef` resources: an id, a `line` (a sentence with
  `{hero}` where the hero is named, as `the Ranger`, and nothing else in braces), and what it fits: `area`
  (`&""` for any), `class_id` (`&""` for any), `find` (`&""` for a trip with no find, else the find's id)
  and `called_home: bool`. On the tick a trip ends, by its length or called home, the trip takes one tale
  drawn evenly from those that fit (the same stream as R3, drawn after it). There are at least: four for
  each area with no find (16), two for each find (6), three for a hero called home (any area), and one
  that names its class for each of the eight classes (no find, any area). Each `validate()` is clean; one
  refuses an unknown area, class or find, an empty line, a line with no `{hero}`, and a `called_home`
  tale that names a find. A trip for which no tale fits has none, and nothing fails.
  The lines are short (70 characters at most with the longest class name in), in the journal's plain
  voice, a small thing that happened, not a number: `{hero} sang the clay hounds to sleep and dug in
  peace.`, `{hero} came back muddy to the ears and would not say why.`, `{hero} found the old shaft
  flooded and filled a sack at its edge.`
- **R5. Read while back, given when collected.** While a hero is back, `Gathering.find_of`,
  `find_amount_of` and `tale_of` say what it found (`&""` and 0 for nothing), how much (the gold, the
  extra haul or the material's count, fixed as the trip ended) and its tale's id (`&""` for none); each is
  `&""` or 0 while it is out and with no trip. `TRIP_ENDED` is as today. Collecting gives the haul as
  today and, with a find, the find on the same step: gold to `Party.gold`, extra haul with the haul (one
  amount in `TRIP_COLLECTED`, marked gathered as today), material into `Works`' store; then a
  `TRIP_FIND` event follows `TRIP_COLLECTED`.
- **R6. Saved, and old saves load.** A back trip's saved entry gains `find`, `find_amount` and `tale`,
  each written only when it has one. The save version stays 13. A save without them loads with none; an
  unknown find or tale, or a negative amount, is refused with a problem naming the field; one on a trip
  still out is refused. A simulation with no trip has the state hash it has today; a back trip's find, its
  amount and its tale are in the hash.
- **R7. What does not change.** With every `find_chance` 0 and every `knack` empty (a test makes them
  so), a trip's haul, events and save are today's. `python tools/dev.py sim` without `--works` prints what
  it prints today (the half of `tools/tests/godot/test_260_the_works_in_a_run.py` that runs without `--works` passes
  unedited). With `--works` the summary gains `salvaged`, the material the hauls collected found, by
  material id, and that test's ledger counts it: the firebrick held or paid is the batches' and the
  salvage's.

## Interfaces

```gdscript
# sim/defs/hero_class_def.gd
@export var knack: StringName = &""

# sim/defs/trip_def.gd
@export var find_chance: float = 0.0

# sim/defs/find_def.gd
class_name FindDef
extends ContentDef
enum Kind { GOLD, HAUL, MATERIAL }
@export var id: StringName
@export var display_name: String
@export var order: int
@export var weight: int
@export var kind: Kind
@export var amount: int

# sim/defs/tale_def.gd
class_name TaleDef
extends ContentDef
@export var id: StringName
@export var line: String
@export var area: StringName = &""
@export var class_id: StringName = &""
@export var find: StringName = &""
@export var called_home: bool = false

# sim/defs/content.gd
static func find(id: StringName) -> FindDef
static func find_ids() -> Array[StringName]     # by order
static func tale(id: StringName) -> TaleDef
static func tale_ids() -> Array[StringName]     # by id

# sim/party/gathering.gd
const KNACK_NUMERATOR: int = 5
const KNACK_DENOMINATOR: int = 4
func haul_for(hero_id: int, trip_id: StringName, area_id: StringName = &"") -> int
## True when the hero's class has a knack for the area.
func has_knack(hero_id: int, area_id: StringName) -> bool
func find_of(hero_id: int) -> StringName
func find_amount_of(hero_id: int) -> int
func tale_of(hero_id: int) -> StringName

# sim/sim_event.gd, added after the last kind
TRIP_FIND,   # source_id: the hero, target_id: the find's place in Content.find_ids(), amount: what it gave
```

`Gathering` is given what it needs to draw (the seed) and to pay a material (the works) by `Simulation`;
how is the lane's. `Works.restore_material` is how a material is put in the store today.

## Acceptance

`tests/acceptance/test_264_trips_that_tell_a_story.gd`, one test a requirement:

| Requirement | Test | What it shows |
|---|---|---|
| R1 | `test_r1_a_knack` | The eight knacks; a knack haul at levels 1, 50 and 100 on each trip against the plain one; another area is plain; a class with an unknown knack does not validate |
| R2 | `test_r2_finds_as_data` | The three defs and their numbers; each validates; a weight below 0 or an amount below 1 does not |
| R3 | `test_r3_finding` | Over 400 long trips on different ticks about half find something (40% to 60%) and the kinds fall near their weights; with no workshop built none is salvage; a hero called home finds nothing; twins of one seed find the same; a twin saved and loaded mid-trip finds the same; the expedition's state hash stream is untouched (a run with trips and one without reach the same party state hash parts) |
| R4 | `test_r4_tales` | The counts of R4 hold in `data/tales/`; every line fits 70 characters with `the Witch Doctor`; an ended trip's tale fits its area, class, find and whether it was called home; the refusals |
| R5 | `test_r5_given_when_collected` | For each kind: what `find_of` and `find_amount_of` say while back, then the gold, the resource or the store after collecting, and `TRIP_FIND` after `TRIP_COLLECTED`; nothing is given twice; a trip with no find sends no `TRIP_FIND` |
| R6 | `test_r6_saved` | A back trip with a find and a tale loads the same through JSON; a save without the keys loads; each refusal by name |
| R7 | `test_r7_unchanged_without_them` | With chances 0 and no knacks, the events, hauls and saves of a scripted two hours of trips equal a recording made on `dev` before the change |

## Out of scope

Anything on screen: the Heroes tab, the camp scene, the journal, the away report (the next spec); the
one exception is that `TripPanel` passes the chosen area to `haul_for`, so the haul it words is true.
Trips that fail or hurt a hero, XP from a trip, new kinds of trip, a find that is an item, a pet or a
cosmetic, a hero's own gathering rank. The `sim` tool's summary keys and `docs/balance.md` (the round's
balance spec measures the works again).

## Paths

- `sim/party/gathering.gd`, `sim/trip_save.gd`, `sim/simulation.gd`, `sim/sim_event.gd`
- `sim/defs/find_def.gd`, `sim/defs/tale_def.gd` (new), `sim/defs/trip_def.gd`, `sim/defs/hero_class_def.gd`,
  `sim/defs/content.gd`
- `data/finds/`, `data/tales/` (new), `data/trips/`, `data/heroes/` (the `knack` line of each)
- `game/ui/windows/camp/trip_panel.gd` (the area passed to `haul_for`, nothing else)
- `tests/acceptance/test_264_trips_that_tell_a_story.gd`, `tests/unit/test_save_progress.gd`;
  `tests/acceptance/test_253_gathering_trips.gd`, `test_254_gathering_on_screen.gd`,
  `test_259_something_is_waiting.gd` and `test_260_the_works_in_balance.gd` only where a haul they
  pin is now a knack's or a collected amount now holds a find: they may follow the new numbers, or
  send a hero with no knack for the area
- `tools/godot/run_sim.gd` (the area passed to `haul_for` if it must be, and `salvaged` in the `--works`
  summary), `tools/tests/godot/test_260_the_works_in_a_run.py` (its ledger and the `--works` keys it
  lists), `docs/balance.md` only for the summary's new key
- `docs/architecture.md`, `docs/guides/simulation.md`, `docs/standards.md`, `docs/wiki/`

## Open questions

None.
