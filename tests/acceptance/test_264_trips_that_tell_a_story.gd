extends ColonyTest
## Acceptance tests for specs/264-trips-that-tell-a-story/spec.md, one per requirement.

const SEED: int = 7
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const DAY: StringName = &"day_trip"
const LONG: StringName = &"long_trip"
## What [method _scripted_trips] recorded on dev before this spec changed anything: the events'
## rows, the hauls and the saves' hashes.
const TODAY: Array = [
	[
		[57, 2, 6, 0, 15, false],
		[57, 2, 5, 1, 24, false],
		[57, 2, 7, 0, 36, false],
		[58, 27003, 7, -1, 2, true],
		[58, 108002, 6, -1, 15, false],
		[59, 108003, 6, 0, 15, false],
		[59, 108003, 7, 0, 2, false],
	],
	[[15, 24, 36], [15, 24, 2], [0, 24, 0], [17, 0, 0]],
	[1423796320, 1572735073, 849841660],
]


## A new game of [constant SEED] with the four classes not going down on its bench at
## [param level] (bard, ranger, tinker, witch doctor, ids 5 to 8), the Claypits open; stepped once.
static func _benched_game(level: int = 50) -> Simulation:
	var sim := Simulation.new(SEED)
	var id: int = 5
	for class_id: StringName in Content.hero_class_ids():
		if sim.party.has_class(class_id):
			continue
		var hero := Hero.new(id, Content.hero_class(class_id))
		hero.upgrades = sim.upgrades
		hero.level = level
		hero.xp = Hero.xp_for_level(level)
		hero.health = hero.max_health()
		sim.party.bench.append(hero)
		sim.party.artifacts.append(class_id)
		id += 1
	sim.expedition.travel.open[CLAYPITS] = true
	sim.step()
	sim.drain_events()
	return sim


## The benched hero of [param class_id] in [param sim].
static func _of_class(sim: Simulation, class_id: StringName) -> Hero:
	for hero: Hero in sim.party.bench:
		if hero.class_id == class_id:
			return hero
	return null


## [param events] as plain rows: kind, tick, source, target, amount, flag.
static func _rows(events: Array[SimEvent]) -> Array:
	var rows: Array = []
	for e: SimEvent in events:
		rows.append([e.kind, e.tick, e.source_id, e.target_id, e.amount, e.flag])
	return rows


# --- R7 ------------------------------------------------------------------------


## Two real hours of trips: a ranger to Mossy Hollow on the short trip, a bard to the Claypits on
## the day trip and a tinker to Mossy Hollow on the long one, the tinker called home a quarter in,
## the two back collected. What it records: every trip event as a row, each hero's haul at four
## moments, and a hash of the save's text at three.
func _scripted_trips() -> Array:
	var sim: Simulation = _benched_game()
	var ranger: int = _of_class(sim, &"ranger").id
	var bard: int = _of_class(sim, &"bard").id
	var tinker: int = _of_class(sim, &"tinker").id
	var g: Gathering = sim.gathering
	var rows: Array = []
	var hauls: Array = []
	var saves: Array = []
	g.send(ranger, MOSSY, SHORT)
	g.send(bard, CLAYPITS, DAY)
	g.send(tinker, MOSSY, LONG)
	sim.step()
	rows.append_array(_rows(sim.drain_events()))
	hauls.append([g.haul_of(ranger), g.haul_of(bard), g.haul_of(tinker)])
	saves.append(JSON.stringify(sim.to_save()).hash())
	var tick: int = sim.tick
	for i: int in 27_000:
		tick += 1
		rows.append_array(_rows(g.apply(tick)))
	g.call_home(tinker)
	for i: int in 81_000:
		tick += 1
		rows.append_array(_rows(g.apply(tick)))
	hauls.append([g.haul_of(ranger), g.haul_of(bard), g.haul_of(tinker)])
	saves.append(JSON.stringify(sim.to_save()).hash())
	g.collect(ranger)
	g.collect(tinker)
	g.collect(bard)
	tick += 1
	rows.append_array(_rows(g.apply(tick)))
	hauls.append([g.haul_of(ranger), g.haul_of(bard), g.haul_of(tinker)])
	hauls.append([sim.party.resource(&"glowcaps"), sim.party.resource(&"clay"), sim.party.gold])
	saves.append(JSON.stringify(sim.to_save()).hash())
	return [rows, hauls, saves]


func test_r7_unchanged_without_them() -> void:
	var got: Array = _scripted_trips()
	assert_eq(got[0] as Array, TODAY[0] as Array, "the trips' events are today's")
	assert_eq(got[1] as Array, TODAY[1] as Array, "the hauls are today's")
	assert_eq(got[2] as Array, TODAY[2] as Array, "the saves are today's")
