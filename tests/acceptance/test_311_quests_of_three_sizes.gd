extends "res://tests/support/main_fixture.gd"
## Acceptance tests for specs/311-quests-of-three-sizes/spec.md, one per requirement.
##
## A quest of the kind and size wanted is found by its seed: the party is put a step outside its
## room, walking in, and the simulation (or the game over it) played from there.

## Which quest each room of stages 1 to 5 holds on its visits 0, 1 and 2, room after room, as the
## code before quests had sizes gave them: a dot for none, else the quest's place in
## [method Content.quest_ids]. One line a seed, from 1, over the areas in turn.
const QUESTS_BEFORE: Array[String] = [
	"........1.........2..................................41...........",
	".......1.............4..........0..................324.....................",
	"...0.0..........4................................................1......",
	".......1.............................................1.......4...0......",
	"..................23....04..........3............3...........0...1......",
	"...4.................22.......04.1...........3...2..........1.3.........",
	"........0............3.0............2..22...........3........3..........",
	".....2............11.......................................4..0......",
]
const SIZES: Array[QuestDef.Size] = [QuestDef.Size.PLAIN, QuestDef.Size.FINE, QuestDef.Size.GRAND]
const PAY: Array[int] = [1, 3, 10]
const HAUL: Array[int] = [1, 2, 4]
const WORK: Array[float] = [1.0, 1.25, 1.5]
## The level at which the starting four have learned the skill each holds.
const ABLE_LEVEL: int = 6
## Ticks for the party to walk in and begin, and for the longest quest to be worked.
const MEET_TICKS: int = 300
const WORK_TICKS: int = 600
const VISITS: int = 50

var _told: Array[SimEvent] = []

# --- Helpers -------------------------------------------------------------------


## A game whose party stands a step outside a room holding a quest of [param kind] and
## [param size] on its first visit, walking in, able to do it or with nobody who is.
func _before_sized(
	kind: StringName,
	size: QuestDef.Size,
	able: bool = true,
	shape: Labyrinth.Shape = Labyrinth.Shape.FLAT
) -> Simulation:
	for seed_value: int in range(1, 1000):
		var sim := Simulation.new(seed_value, shape)
		var at: Vector2i = _room_of_size(sim, kind, size)
		if at.y < 0:
			continue
		if able:
			set_party_level(sim, ABLE_LEVEL)
		_stand_before(sim, at)
		return sim
	fail_test("no seed has a %s of size %d" % [kind, size])
	return null


## Where [param sim] holds a quest of [param kind] and [param size] on stages 1 to 4, as
## Vector2i(depth, chamber); chamber -1 for nowhere.
func _room_of_size(sim: Simulation, kind: StringName, size: QuestDef.Size) -> Vector2i:
	var chambers: Chambers = sim.expedition.chambers
	for depth: int in range(1, 5):
		for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
			if chambers.quest_in(depth, room.index) != kind:
				continue
			if chambers.quest_size(depth, room.index) == size:
				return Vector2i(depth, room.index)
	return Vector2i(0, -1)


func _stand_before(sim: Simulation, at: Vector2i) -> void:
	var run: Expedition = sim.expedition
	sim.set_auto_push(false)
	run.depth = at.x
	run.target_depth = at.x
	run.deepest_depth = at.x
	run.x = PartyPlaces.course(run).stretch_of(at.y).x - 0.1
	run.facing = 1


## Steps [param sim] until an event of [param kind] is told, at most [param limit] ticks: that
## event, everything told since in [member _told].
func _wait_for(sim: Simulation, kind: SimEvent.Kind, limit: int) -> SimEvent:
	_told = []
	for i: int in limit:
		sim.step()
		_told.append_array(sim.drain_events())
		for event: SimEvent in _told:
			if event.kind == kind:
				return event
	fail_test("no event %s in %d ticks" % [SimEvent.Kind.find_key(kind), limit])
	return SimEvent.new()


## Whether a line of [param main]'s journal says [param sentence], whatever its time.
func _journal_says(main: Main, sentence: String) -> bool:
	for line: String in main.hud.journal.lines():
		if line.ends_with("  " + sentence):
			return true
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_a_quest_has_a_size() -> void:
	assert_eq(ChamberRules.FINE_SHARE, 0.12)
	assert_eq(ChamberRules.GRAND_SHARE, 0.025)
	var ids: Array[StringName] = Content.quest_ids()
	for i: int in QUESTS_BEFORE.size():
		var sim := Simulation.new(i + 1)
		var areas: Array[StringName] = Content.area_ids()
		var chambers := Chambers.new(
			sim.labyrinth, Content.area(areas[i % areas.size()]), sim.expedition._rng
		)
		var line: String = ""
		for depth: int in range(1, 6):
			for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
				for visit: int in 3:
					chambers.record(depth, room.index).visit = visit
					var held: StringName = chambers.quest_in(depth, room.index)
					line += str(ids.find(held)) if held != &"" else "."
		assert_eq(line, QUESTS_BEFORE[i], "seed %d: which rooms hold which quest" % (i + 1))

	var counts: Array[int] = [0, 0, 0]
	var sizes_apart: int = 0  # rooms whose quests on two visits differ in size
	var wrong: int = 0
	for seed_value: int in range(1, 9):
		var sim := Simulation.new(seed_value)
		var twin: Chambers = Simulation.new(seed_value).expedition.chambers
		var chambers: Chambers = sim.expedition.chambers
		for depth: int in range(1, 21):
			for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
				var last: int = -1
				for visit: int in VISITS:
					chambers.record(depth, room.index).visit = visit
					twin.record(depth, room.index).visit = visit
					var size: QuestDef.Size = chambers.quest_size(depth, room.index)
					if chambers.quest_size(depth, room.index) != size:
						wrong += 1
					if twin.quest_size(depth, room.index) != size:
						wrong += 1
					if chambers.quest_in(depth, room.index) == &"":
						wrong += 1 if size != QuestDef.Size.PLAIN else 0
						continue
					counts[size] += 1
					sizes_apart += 1 if last >= 0 and last != size else 0
					last = size
	var quests: int = counts[0] + counts[1] + counts[2]
	gut.p("%d quests: %s" % [quests, counts])
	assert_gt(quests, 3000, "plenty of quests looked at")
	assert_eq(wrong, 0, "the same size however often it is asked, and none where no quest is")
	assert_between(float(counts[1]) / quests, 0.105, 0.135, "the share of fine ones")
	assert_between(float(counts[2]) / quests, 0.019, 0.031, "the share of grand ones")
	assert_gt(sizes_apart, 0, "a room's next quest has a size of its own")

	# It holds through the visit, and is gone with the quest.
	var run: Simulation = _before_sized(&"locked_chest", QuestDef.Size.GRAND)
	if run == null:
		return
	var at: Vector2i = _room_of_size(run, &"locked_chest", QuestDef.Size.GRAND)
	_wait_for(run, SimEvent.Kind.QUEST_STARTED, MEET_TICKS)
	var there: Chambers = run.expedition.chambers
	while run.expedition.state == Expedition.State.WORKING:
		if there.quest_size(at.x, at.y) != QuestDef.Size.GRAND:
			fail_test("the size changed while the party worked")
			return
		run.step()
	assert_eq(there.quest_size(at.x, at.y), QuestDef.Size.PLAIN, "no quest, no size")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_bigger_quest_pays_more() -> void:
	assert_eq(QuestDef.SIZE_PAY, [1.0, 3.0, 10.0] as Array[float])
	assert_eq(QuestDef.SIZE_HAUL, [1, 2, 4] as Array[int])
	for id: StringName in Content.quest_ids():
		var def: QuestDef = Content.quest(id)
		for depth: int in [1, 7, 20]:
			var plain: int = def.reward_at(depth)
			for size: QuestDef.Size in SIZES:
				var paid: int = def.reward_at(depth, size)
				assert_eq(paid, plain * PAY[size], "%s, stage %d, size %d" % [id, depth, size])
	for kind: StringName in [&"locked_chest", &"rune_stone"]:
		var def: QuestDef = Content.quest(kind)
		for size: QuestDef.Size in SIZES:
			var sim: Simulation = _before_sized(kind, size)
			if sim == null:
				return
			var what: String = "%s of size %d" % [kind, size]
			_wait_for(sim, SimEvent.Kind.QUEST_STARTED, MEET_TICKS)
			var depth: int = sim.expedition.depth
			var gold: int = sim.party.gold
			var resource: StringName = Content.area(sim.expedition.place).resource
			var held: int = sim.party.resource(resource)
			var hero: Hero = sim.party.heroes[0]
			var level: int = hero.level
			var xp: int = hero.xp
			var done: SimEvent = _wait_for(sim, SimEvent.Kind.QUEST_DONE, WORK_TICKS)
			var pay: int = def.reward_at(depth) * PAY[size]
			assert_eq(done.amount, pay, what + ": told")
			if def.reward == QuestDef.Reward.XP:
				assert_eq(sim.party.gold, gold, what + ": no gold")
				if hero.level == level:
					assert_eq(hero.xp - xp, pay, what + ": the XP")
				var gained: int = 0
				for event: SimEvent in _of_kind(_told, SimEvent.Kind.XP_GAINED):
					gained += event.amount if event.target_id == hero.id else 0
				assert_eq(gained, pay, what + ": the XP told")
			else:
				assert_eq(sim.party.gold - gold, pay, what + ": the gold")
			var haul: int = ResourceDrops.amount_at(MonsterDef.Size.LARGE, depth) * HAUL[size]
			assert_eq(sim.party.resource(resource) - held, haul, what + ": the resource")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_bigger_quest_takes_longer() -> void:
	assert_eq(QuestDef.SIZE_WORK, [1.0, 1.25, 1.5] as Array[float])
	# The Rogue works it alone, quicker by its natural skill's share.
	var seconds: float = Content.quest(&"locked_chest").work_seconds
	var alone: float = seconds / (1.0 + QuestWork.NATURAL_SHARE)
	for size: QuestDef.Size in SIZES:
		var sim: Simulation = _before_sized(&"locked_chest", size)
		if sim == null:
			return
		var began: SimEvent = _wait_for(sim, SimEvent.Kind.QUEST_STARTED, MEET_TICKS)
		var ticks: float = Combatant.seconds_to_ticks(alone * WORK[size])
		assert_almost_eq(float(began.amount), ticks, 1.0, "size %d: the ticks told" % size)
		var done: SimEvent = _wait_for(sim, SimEvent.Kind.QUEST_DONE, WORK_TICKS)
		assert_eq(done.tick - began.tick, began.amount, "size %d: and worked" % size)

	for size: QuestDef.Size in [QuestDef.Size.PLAIN, QuestDef.Size.GRAND]:
		var sim: Simulation = _before_sized(&"tripwire", size, false)
		if sim == null:
			return
		var missed: SimEvent = _wait_for(sim, SimEvent.Kind.QUEST_MISSED, MEET_TICKS)
		assert_true(missed.flag, "it sprang")
		var hurt: float = Content.quest(&"tripwire").miss_damage
		for hero: Hero in sim.party.heroes:
			var lost: int = hero.max_health() - hero.health
			assert_eq(lost, roundi(hurt * hero.max_health()), "size %d: the hurt" % size)


# --- R4 ------------------------------------------------------------------------


func test_r4_the_size_is_told() -> void:
	assert_eq(SimEvent.new().grade, 0, "nothing unless it is a quest's")
	for size: QuestDef.Size in [QuestDef.Size.FINE, QuestDef.Size.GRAND]:
		var sim: Simulation = _before_sized(&"locked_chest", size)
		if sim == null:
			return
		assert_eq(sim.expedition.work.grade(), 0, "no work yet")
		var told: SimEvent = _wait_for(sim, SimEvent.Kind.QUEST_FOUND, MEET_TICKS)
		assert_eq(told.grade, int(size), "found")
		assert_eq(sim.expedition.work.grade(), 0, "nothing worked on the walk in")
		told = _wait_for(sim, SimEvent.Kind.QUEST_STARTED, MEET_TICKS)
		assert_eq(told.grade, int(size), "started")
		assert_eq(sim.expedition.work.grade(), int(size), "while working")
		told = _wait_for(sim, SimEvent.Kind.QUEST_DONE, WORK_TICKS)
		assert_eq(told.grade, int(size), "done")
		assert_eq(sim.expedition.work.grade(), 0, "and after")
		var gold: Array[SimEvent] = _of_kind(_told, SimEvent.Kind.GOLD_GAINED)
		assert_gt(gold.size(), 0, "(gold told)")
		for coins: SimEvent in gold:
			assert_eq(coins.grade, 0, "its gold")

		for kind: StringName in [&"rune_stone", &"tripwire"]:
			sim = _before_sized(kind, size, false)
			if sim == null:
				return
			told = _wait_for(sim, SimEvent.Kind.QUEST_FOUND, MEET_TICKS)
			assert_eq(told.grade, int(size), "found with nobody able")
			told = _wait_for(sim, SimEvent.Kind.QUEST_MISSED, MEET_TICKS)
			assert_eq(told.grade, int(size), "missed")
			for hit: SimEvent in _of_kind(_told, SimEvent.Kind.HIT):
				assert_eq(hit.grade, 0, "a hazard's hurt")

	var fight := Simulation.new(1)
	var kinds: Array[SimEvent.Kind] = [SimEvent.Kind.HIT, SimEvent.Kind.DIED]
	for kind: SimEvent.Kind in kinds:
		var told: SimEvent = _wait_for(fight, kind, LIMIT_TICKS_3_MIN)
		assert_eq(told.grade, 0, "a hit and a kill have none")


# --- R6 ------------------------------------------------------------------------


func test_r6_the_game_plays_it() -> void:
	_frame_parts = [&"effects", &"hud"]
	var sim: Simulation = _before_sized(
		&"locked_chest", QuestDef.Size.GRAND, true, Labyrinth.Shape.WINDING
	)
	if sim == null:
		return
	var at: Vector2i = _room_of_size(sim, &"locked_chest", QuestDef.Size.GRAND)
	var main: Main = _main_of(sim)
	_stand_before(main.simulation, at)
	var run: Expedition = main.simulation.expedition
	for i: int in MEET_TICKS:
		_frame(main)
		if run.state == Expedition.State.WORKING:
			break
	assert_eq(run.work.quest(), &"locked_chest", "the party works at it")
	assert_eq(main.hud.status_text(), "Working: grand Locked Chest")
	assert_eq(main.hud.place_panel.status_label.text, "Working: grand Locked Chest", "the plate")
	var gold: int = main.simulation.party.gold
	for i: int in WORK_TICKS:
		if run.state != Expedition.State.WORKING:
			break
		_frame(main)
	assert_ne(run.state, Expedition.State.WORKING, "done")
	var paid: String = UiFormat.group_thousands(main.simulation.party.gold - gold)
	assert_true(_journal_says(main, "Grand chest opened: %s gold" % paid), "the journal")
	assert_eq(main.hud.tally.tally.quests(2), 1, "one quest for the Rogue")

	var away: Simulation = _before_sized(&"locked_chest", QuestDef.Size.GRAND)
	var seconds: float = GamePace.real_of_ticks(WORK_TICKS)
	var replay := AwayReplay.new(away, seconds)
	while not replay.run(1_000_000):
		pass
	var twin: Simulation = _before_sized(&"locked_chest", QuestDef.Size.GRAND)
	var told: Array[SimEvent] = run_ticks(twin, replay.total_ticks)
	var done: Array[SimEvent] = _of_kind(told, SimEvent.Kind.QUEST_DONE)
	assert_gt(done.size(), 0, "(it was done in the time)")
	assert_eq(done[0].grade, int(QuestDef.Size.GRAND), "(and was the grand one)")
	assert_eq(replay.report.quests_done, done.size(), "the away report counts each once")

	sim = _before_sized(&"rune_stone", QuestDef.Size.FINE, false, Labyrinth.Shape.WINDING)
	if sim == null:
		return
	at = _room_of_size(sim, &"rune_stone", QuestDef.Size.FINE)
	var second: Main = _main_of(sim)
	_stand_before(second.simulation, at)
	var line: String = "Passed a fine Rune Stone: needs Runereader"
	for i: int in MEET_TICKS:
		_frame(second)
		if _journal_says(second, line):
			break
	assert_true(_journal_says(second, line), line)
