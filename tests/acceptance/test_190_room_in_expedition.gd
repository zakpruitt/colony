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
		e.chambers.is_populated(e.depth, room.index)
		e.chambers.monsters_in(e.depth, room.index)
		e.chambers.quest_in(e.depth, room.index)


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


func test_r2_the_chambers_answer() -> void:
	var sim: Simulation = winding_simulation(SEED)
	sim.set_auto_push(false)
	var e: Expedition = sim.expedition
	var c: Chambers = e.chambers
	var level: LabyrinthLevel = sim.labyrinth.level(1)
	var before: int = sim.state_hash()
	for spot: Vector2i in [Vector2i(0, 0), Vector2i(1, -1), Vector2i(1, level.chambers.size())]:
		assert_false(c.is_populated(spot.x, spot.y), "%s is not on the map: nobody waits" % spot)
		assert_eq(c.monsters_in(spot.x, spot.y).size(), 0, "%s: no monsters" % spot)
		assert_eq(c.quest_in(spot.x, spot.y), &"", "%s: no quest" % spot)

	var lair_stage: int = Expedition.GUARDIAN_EVERY
	var guardian: StringName = c.guardian_of(lair_stage)
	assert_eq(guardian, Content.area(e.area).guardian, "stage 5 is held by its area's guardian")
	assert_eq(c.guardian_of(1), &"", "stage 1 by none")
	var lair: int = ChamberRules.way_on_room(sim.labyrinth.level(lair_stage).course)
	assert_true(c.is_populated(lair_stage, lair), "the guardian waits in the way on's room")
	var guards: Array[Combatant] = c.monsters_in(lair_stage, lair)
	assert_eq(guards.size(), 1, "alone")
	assert_eq(guards[0].def_id if not guards.is_empty() else &"", guardian, "the guardian itself")

	var waiting: int = -1
	for room: LabyrinthChamber in level.chambers:
		if waiting < 0 and c.is_populated(1, room.index):
			waiting = room.index
	assert_gt(waiting, -1, "a chamber of stage 1 has monsters waiting")
	var monsters: Array[Combatant] = c.monsters_in(1, waiting)
	assert_gt(monsters.size(), 0, "they are its monsters")
	assert_eq(monsters[0].id, Expedition.monster_id(1, waiting, 0, 0), "of its first visit")
	assert_same(c.monsters_in(1, waiting)[0], monsters[0], "rolled once: the same ones again")
	assert_eq(c.quest_in(1, waiting), &"", "and no quest")

	var quest: Vector2i = Vector2i(0, -1)
	for stage: int in range(1, lair_stage):
		for room: LabyrinthChamber in sim.labyrinth.level(stage).chambers:
			if quest.y < 0 and c.quest_in(stage, room.index) != &"":
				quest = Vector2i(stage, room.index)
	assert_gt(quest.y, -1, "a chamber holds a quest")
	assert_false(c.is_populated(quest.x, quest.y), "a chamber holding a quest holds no monsters")
	assert_eq(c.monsters_in(quest.x, quest.y).size(), 0, "none to read")
	assert_eq(sim.state_hash(), before, "reading the chambers changes nothing")

	step_until(sim, func() -> bool: return e.battle != null, LIMIT_TICKS_5_MIN)
	var fought: Vector2i = Vector2i(e.depth, e.chamber().index)
	assert_false(c.is_populated(fought.x, fought.y), "nobody waits in a chamber being fought in")
	assert_eq(c.monsters_in(fought.x, fought.y).size(), 0, "its monsters are the fight's")

	step_until(sim, func() -> bool: return e.battle == null, LIMIT_TICKS_5_MIN)
	var due: int = ChamberRules.refill_tick(e, fought.x, fought.y)
	assert_gt(due, sim.tick, "the party won, and the chamber refills later")
	step_until(sim, func() -> bool: return sim.tick >= due - 1, due)
	assert_false(c.is_populated(fought.x, fought.y), "cleared: nobody waits until then")
	assert_eq(c.quest_in(fought.x, fought.y), &"", "nor a quest")
	sim.step()
	var refilled: bool = c.is_populated(fought.x, fought.y)
	assert_true(refilled or c.quest_in(fought.x, fought.y) != &"", "refilled on its tick")
	if refilled:
		var again: Array[Combatant] = c.monsters_in(fought.x, fought.y)
		var second: int = Expedition.monster_id(fought.x, fought.y, 1, 0)
		assert_eq(again[0].id if not again.is_empty() else -1, second, "its second visit's")


func test_r3_the_work_answers() -> void:
	var sim: Simulation = winding_simulation(SEED)
	var e: Expedition = sim.expedition
	var work: QuestWork = e.work
	var started: Array[SimEvent] = []
	var starts: Callable = func() -> bool:
		started.append_array(_of_kind(sim.drain_events(), SimEvent.Kind.QUEST_STARTED))
		if started.is_empty() and e.state == Expedition.State.TRAVELLING:
			assert_eq([work.quest(), work.worker_id(), work.progress()], [&"", -1, 0.0])
		return not started.is_empty()
	assert_true(step_until(sim, starts, RUN_TICKS), "the party starts on a quest")
	if started.is_empty():
		return
	var told: SimEvent = started[0]
	assert_eq(work.quest(), Content.quest_ids()[told.target_id], "the quest it started")
	assert_eq(work.worker_id(), told.source_id, "its lead worker")
	assert_eq(work.progress(), 0.0, "none of it done")
	var last: float = 0.0
	while e.state == Expedition.State.WORKING:
		assert_between(work.progress(), last, 1.0, "the share done only grows")
		last = work.progress()
		sim.step()
	assert_almost_eq(last, 1.0 - 1.0 / told.amount, 0.0001, "up to its last tick")
	assert_eq(_of_kind(sim.drain_events(), SimEvent.Kind.QUEST_DONE).size(), 1, "it is done")
	assert_eq(work.quest(), &"", "after it, no quest")
	assert_eq(work.worker_id(), -1, "no worker")
	assert_eq(work.progress(), 0.0, "and no share")
