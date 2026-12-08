extends "res://tests/colony_test.gd"
## Acceptance tests for specs/190-room-in-expedition/spec.md (R4 is shown by the caps' test in
## tools/tests/, R5 by the timings in the pull request, R6 is read).

const SEED: int = 7
## R1's run: 30 game minutes, its hash taken every 600 ticks.
const RUN_TICKS: int = 18_000
const HASH_EVERY: int = 600
## The tick from which R1's party is hurt, once, as it walks.
const HURT_FROM: int = 6000
## R1's run as it was recorded on dev before the change: the state hash every 600 ticks, how many
## events, and an md5 of their kinds, ticks, sources and amounts in order.
const HASHES: Array[int] = [
	14070364,
	2981022160,
	3908811885,
	320647998,
	3931115183,
	2868091982,
	1413211588,
	322365998,
	4096538331,
	1415820189,
	2343452395,
	2978501375,
	2090929696,
	124199666,
	1699202520,
	1089394166,
	3977992649,
	4090976102,
	3276750510,
	495579728,
	2833071737,
	28489793,
	4008591649,
	3223743241,
	558456707,
	276717652,
	113854163,
	1962866616,
	1638956478,
	2071799530,
]
const EVENT_COUNT: int = 7441
const EVENTS_MD5: String = "c147f1c2e50896f15eebeacf6a2ecf24"


## R1's run, its party at level 1 and pushing on by itself. With [param watch], every chamber of
## the stage the party is on is read after each step. Returns the hashes, the events told as text
## and what was seen of the five things the run must hold.
func _thirty_minutes(watch: bool) -> Dictionary:
	var sim: Simulation = winding_simulation(SEED)
	var hashes: Array[int] = []
	var told: PackedStringArray = []
	var seen: Dictionary[String, int] = {}
	# The stage the party is on, and the chambers of it won and not yet fought in again.
	var stage: int = 1
	var cleared: Dictionary[Vector2i, bool] = {}
	var hurt: bool = false
	for t: int in RUN_TICKS:
		# Walking on with a health point each, so that it falls in its next fight.
		if t >= HURT_FROM and not hurt and sim.expedition.state == Expedition.State.TRAVELLING:
			hurt = true
			for hero: Hero in sim.party.heroes:
				hero.health = 1
		sim.step()
		for event: SimEvent in sim.drain_events():
			told.append("%d:%d:%d:%d" % [event.kind, event.tick, event.source_id, event.amount])
			match event.kind:
				SimEvent.Kind.DEPTH_CHANGED:
					stage = event.amount
				SimEvent.Kind.PARTY_WIPED:
					seen["wipe"] = seen.get("wipe", 0) + 1
				SimEvent.Kind.QUEST_DONE:
					seen["quest worked"] = seen.get("quest worked", 0) + 1
				SimEvent.Kind.QUEST_MISSED:
					seen["quest missed"] = seen.get("quest missed", 0) + 1
				SimEvent.Kind.GATE_OPENED:
					seen["gate opened"] = seen.get("gate opened", 0) + 1
				SimEvent.Kind.ENCOUNTER_STARTED:
					if cleared.has(Vector2i(stage, event.amount)):
						seen["refilled"] = seen.get("refilled", 0) + 1
						cleared.erase(Vector2i(stage, event.amount))
				SimEvent.Kind.ENCOUNTER_ENDED:
					if event.flag:
						cleared[Vector2i(stage, event.amount)] = true
		if watch:
			_read_around(sim)
		if sim.tick % HASH_EVERY == 0:
			hashes.append(sim.state_hash())
	return {"hashes": hashes, "told": told, "seen": seen}


## Reads every chamber of the party's stage.
func _read_around(sim: Simulation) -> void:
	var e: Expedition = sim.expedition
	for room: LabyrinthChamber in sim.labyrinth.level(e.depth).chambers:
		e.is_populated(e.depth, room.index)
		e.monsters_in(e.depth, room.index)
		e.quest_in(e.depth, room.index)


func test_r1_a_run_is_as_recorded() -> void:
	var run: Dictionary = _thirty_minutes(false)
	var told: PackedStringArray = run["told"]
	var seen: Dictionary[String, int] = run["seen"]
	for thing: String in ["wipe", "quest worked", "quest missed", "gate opened", "refilled"]:
		var times: int = seen.get(thing, 0)
		assert_gt(times, 0, "the run holds: %s" % thing)
	var hashes: Array[int] = run["hashes"]
	assert_eq(hashes, HASHES, "the state hash every 600 ticks")
	assert_eq(told.size(), EVENT_COUNT, "as many events")
	assert_eq("\n".join(told).md5_text(), EVENTS_MD5, "the same events in the same order")


func test_r1_watching_changes_nothing() -> void:
	var run: Dictionary = _thirty_minutes(true)
	var told: PackedStringArray = run["told"]
	var hashes: Array[int] = run["hashes"]
	assert_eq(hashes, HASHES, "read every tick, the state hash every 600 ticks is the same")
	assert_eq(told.size(), EVENT_COUNT, "as many events")
	assert_eq("\n".join(told).md5_text(), EVENTS_MD5, "the same events in the same order")
