extends "res://tests/support/side_path_fixture.gd"
## Acceptance tests for specs/312-skills-that-grow/spec.md, one per requirement.
## R6 is in tools/tests/godot/test_328_the_game_by_the_hour.py, its kiln in
## test_274_the_round_in_a_run.py there; R8 (the pages) is the reviewer's.

const KNIGHT: int = 1
const ROGUE: int = 2
const MAGE: int = 3
const CHEST: StringName = &"locked_chest"
const STONE: StringName = &"rune_stone"
const WIRE: StringName = &"tripwire"
const LOCKPICKER: StringName = &"lockpicker"
const PLAIN: QuestDef.Size = QuestDef.Size.PLAIN
const FINE: QuestDef.Size = QuestDef.Size.FINE
const GRAND: QuestDef.Size = QuestDef.Size.GRAND
## The ranks looked at, and at each the ticks of an 11.3-second chest and of the Locked Gate's 4
## seconds: by the Rogue, whose natural skill it is, and by the Mage, whose it is not.
const RANKS: Array[int] = [1, 3, 5]
const CHEST_NATURAL: Array[int] = [90, 73, 61]
const CHEST_PLAIN: Array[int] = [113, 87, 71]
const GATE_NATURAL: Array[int] = [32, 25, 20]
const GATE_PLAIN: Array[int] = [40, 31, 25]
## What a quest pays at each of [constant RANKS], of its plain pay.
const PAYS: Array[float] = [1.0, 1.3, 1.6]
## The visits of the rooms of stages 1 to 3 looked over for a quest of a kind and size.
const VISITS: int = 3000

# --- Helpers -------------------------------------------------------------------


## A game whose party, every skill learned, stands a step outside a room holding a quest of
## [param kind] and [param size].
func _quest_ahead(kind: StringName, size: QuestDef.Size = PLAIN) -> Simulation:
	var sim := Simulation.new(312)
	_stand_at_quest(sim, kind, size)
	return sim


## Stands [param sim]'s party there: the first room of stages 1 to 3 that has one, on the visit
## it has it.
func _stand_at_quest(sim: Simulation, kind: StringName, size: QuestDef.Size) -> void:
	var e: Expedition = sim.expedition
	raise_party(sim, QUEST_LEVEL)
	_make_able(sim, Content.quest(kind).microskill)
	for depth: int in range(1, 4):
		for room: LabyrinthChamber in sim.labyrinth.level(depth).chambers:
			var fill: ChamberState = e.chambers.record(depth, room.index)
			var was: int = fill.visit
			for visit: int in VISITS:
				fill.visit = visit
				if e.chambers.quest_in(depth, room.index) != kind:
					continue
				if e.chambers.quest_size(depth, room.index) != size:
					continue
				sim.set_auto_push(false)
				e.depth = depth
				e.target_depth = depth
				e.deepest_depth = depth
				e.x = PartyPlaces.course(e).stretch_of(room.index).x - 0.1
				e.facing = 1
				return
			fill.visit = was
	fail_test("no %s of size %d on stages 1 to 3" % [kind, size])


## Gives [param sim]'s party [param amount] of practice at [param skill], all told.
func _practise(sim: Simulation, skill: StringName, amount: int) -> void:
	sim.party.skills.train(skill, amount - sim.party.skills.practice(skill))
	assert_eq(sim.party.skills.practice(skill), amount, "setup: practice at %s" % skill)


## The practice at which [param rank] is reached; 0 for the first.
func _practice_for(rank: int) -> int:
	return SkillRanks.RANK_AT[rank - 2] if rank > 1 else 0


## Steps [param sim] until something of [param kind] is told, and returns all told by then.
func _told_until(sim: Simulation, kind: SimEvent.Kind) -> Array[SimEvent]:
	var told: Array[SimEvent] = []
	for i: int in 600:
		sim.step()
		told.append_array(sim.drain_events())
		if not _of_kind(told, kind).is_empty():
			return told
	fail_test("no %s in 600 ticks" % SimEvent.Kind.find_key(kind))
	return told


## A winding game whose party stands before a side path with a gate of [param gate] kind, any
## skill learned, the rogue given the gate's when nobody holds it.
func _gate_ahead(gate: StringName) -> Simulation:
	var found: Vector3i = _first_of_gate(gate)
	var sim: Simulation = winding_simulation(found.x)
	raise_party(sim, QUEST_LEVEL)
	_stand_before(sim, found.y, found.z, 1)
	return sim


## The practice of every skill of [param sim], but for those with none.
func _practices(sim: Simulation) -> Dictionary:
	var held: Dictionary = {}
	for id: StringName in Content.microskill_ids():
		if sim.party.skills.practice(id) != 0:
			held[id] = sim.party.skills.practice(id)
	return held


# --- R1 ------------------------------------------------------------------------


func test_r1_use_is_practice() -> void:
	assert_eq(SkillRanks.SIZE_PRACTICE, [1, 2, 4] as Array[int])
	for kind: StringName in Content.quest_ids():
		var skill: StringName = Content.quest(kind).microskill
		for size: QuestDef.Size in [PLAIN, FINE, GRAND] if kind == CHEST else [PLAIN]:
			var sim: Simulation = _quest_ahead(kind, size)
			assert_eq(_practices(sim), {}, "setup: none at first")
			_told_until(sim, SimEvent.Kind.QUEST_STARTED)
			assert_eq(_practices(sim), {}, "none for a quest begun")
			_told_until(sim, SimEvent.Kind.QUEST_DONE)
			var given: int = SkillRanks.SIZE_PRACTICE[size]
			assert_eq(_practices(sim), {skill: given}, "%s of size %d" % [kind, size])
	for gate: StringName in GATES:
		var sim: Simulation = _gate_ahead(gate)
		_told_until(sim, SimEvent.Kind.GATE_OPENED)
		assert_eq(_practices(sim), {GATES[gate]: 1}, "%s opened" % gate)
		_told_until(sim, SimEvent.Kind.CACHE_OPENED)
		assert_eq(_practices(sim), {GATES[gate]: 1}, "and nothing for its cache")

	# Whoever led, and however many worked.
	for holders: Array in [[ROGUE, MAGE], [MAGE], [KNIGHT, MAGE]]:
		var sim: Simulation = _quest_ahead(CHEST)
		for hero: Hero in sim.party.heroes:
			var skill: StringName = LOCKPICKER if holders.has(hero.id) else &"mender"
			sim.set_skill(hero.id, skill)
		var told: Array[SimEvent] = _told_until(sim, SimEvent.Kind.QUEST_DONE)
		var lead: int = holders[0]
		assert_eq(_of_kind(told, SimEvent.Kind.QUEST_DONE)[0].source_id, lead, "setup: who led")
		assert_eq(_practices(sim), {LOCKPICKER: 1}, "%s worked" % [holders])

	# Nothing for what nobody could do.
	for kind: StringName in [CHEST, WIRE]:
		var sim: Simulation = _quest_ahead(kind)
		sim.set_skill(ROGUE, &"mender")
		var told: Array[SimEvent] = _told_until(sim, SimEvent.Kind.QUEST_MISSED)
		var sprung: bool = _of_kind(told, SimEvent.Kind.QUEST_MISSED)[0].flag
		assert_eq(sprung, kind == WIRE, "setup: %s passed or sprung" % kind)
		assert_eq(_practices(sim), {}, "none for a %s nobody could do" % kind)
	var sealed: Simulation = _gate_ahead(&"locked_gate")
	sealed.set_skill(ROGUE, &"mender")
	_told_until(sealed, SimEvent.Kind.GATE_SEALED)
	assert_eq(_practices(sealed), {}, "none for a gate sealed")


# --- R2 ------------------------------------------------------------------------


func test_r2_practice_makes_ranks() -> void:
	assert_eq(SkillRanks.TOP, 5)
	assert_eq(SkillRanks.RANK_AT.size(), SkillRanks.TOP - 1, "a threshold for each past the first")
	var ranks := SkillRanks.new()
	assert_eq([ranks.rank(LOCKPICKER), ranks.next_at(LOCKPICKER)], [1, SkillRanks.RANK_AT[0]])
	for rank: int in range(2, SkillRanks.TOP + 1):
		var at: int = _practice_for(rank)
		assert_gt(at, _practice_for(rank - 1), "rank %d asks for more" % rank)
		assert_eq(ranks.train(LOCKPICKER, at - 1 - ranks.practice(LOCKPICKER)), [] as Array[int])
		assert_eq([ranks.rank(LOCKPICKER), ranks.next_at(LOCKPICKER)], [rank - 1, at], "one short")
		assert_eq(ranks.train(LOCKPICKER, 1), [rank] as Array[int], "rank %d is reached" % rank)
		var next: int = SkillRanks.RANK_AT[rank - 1] if rank < SkillRanks.TOP else -1
		assert_eq([ranks.rank(LOCKPICKER), ranks.next_at(LOCKPICKER)], [rank, next], "at it")
	assert_eq(ranks.train(LOCKPICKER, 10_000), [] as Array[int], "none past the last")
	assert_eq([ranks.rank(LOCKPICKER), ranks.next_at(LOCKPICKER)], [SkillRanks.TOP, -1], "it stays")
	assert_eq(ranks.rank(&"runereader"), 1, "another skill has its own")

	for rank: int in range(2, SkillRanks.TOP + 1):
		_check_ranked(_quest_ahead(CHEST), LOCKPICKER, rank, SimEvent.Kind.QUEST_DONE)
	_check_ranked(_gate_ahead(&"rubble"), &"strongarm", 2, SimEvent.Kind.GATE_OPENED)
	for practice: int in [0, _practice_for(3) - 2, _practice_for(5), _practice_for(5) + 100]:
		var sim: Simulation = _quest_ahead(CHEST)
		_practise(sim, LOCKPICKER, practice)
		var told: Array[SimEvent] = _told_until(sim, SimEvent.Kind.QUEST_DONE)
		assert_eq(sim.party.skills.practice(LOCKPICKER), practice + 1, "setup: practised")
		assert_eq(_of_kind(told, SimEvent.Kind.SKILL_RANKED).size(), 0, "none at %d" % practice)


## Checks that [param sim]'s party, a point of practice short of [param rank] at [param skill],
## reaches it with the job it stands before: told once, on the tick of the event of
## [param done] kind and after it, naming who led.
func _check_ranked(sim: Simulation, skill: StringName, rank: int, done: SimEvent.Kind) -> void:
	_practise(sim, skill, _practice_for(rank) - 1)
	assert_eq(sim.party.skills.rank(skill), rank - 1, "setup: a rank short")
	var told: Array[SimEvent] = _told_until(sim, done)
	assert_eq(sim.party.skills.rank(skill), rank, "%s's rank" % skill)
	var ranked: Array[SimEvent] = _of_kind(told, SimEvent.Kind.SKILL_RANKED)
	assert_eq(ranked.size(), 1, "rank %d is told once" % rank)
	if ranked.size() != 1:
		return
	var job: SimEvent = _of_kind(told, done)[0]
	assert_eq(
		[ranked[0].source_id, ranked[0].target_id, ranked[0].amount],
		[job.source_id, Content.microskill_ids().find(skill), rank],
		"by whom, which skill and what rank"
	)
	assert_eq(ranked[0].tick, job.tick, "on the job's tick")
	assert_gt(told.find(ranked[0]), told.find(job), "after its own event")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_higher_rank_works_quicker() -> void:
	assert_eq(SkillRanks.RANK_PACE, 0.15)
	assert_eq(Content.quest(CHEST).work_seconds, 11.3, "setup: an 11.3-second quest")
	assert_eq(Content.gate(&"locked_gate").work_seconds, 4.0, "setup: a 4-second gate")
	for i: int in RANKS.size():
		for worker: int in [ROGUE, MAGE]:
			var natural: bool = worker == ROGUE
			var what: String = "rank %d, %s" % [RANKS[i], "a natural" if natural else "alone"]
			var chest: int = (CHEST_NATURAL if natural else CHEST_PLAIN)[i]
			var gate: int = (GATE_NATURAL if natural else GATE_PLAIN)[i]
			var quest: Array[int] = _job_ticks(
				_quest_ahead(CHEST), worker, RANKS[i], SimEvent.Kind.QUEST_STARTED
			)
			assert_eq(quest, [chest, chest] as Array[int], "a chest: " + what)
			var opened: Array[int] = _job_ticks(
				_gate_ahead(&"locked_gate"), worker, RANKS[i], SimEvent.Kind.GATE_STARTED
			)
			assert_eq(opened, [gate, gate] as Array[int], "a gate: " + what)


## The ticks [param worker], the only one to hold Lockpicker, at [param rank], takes over the job
## [param sim]'s party stands before: as its event of [param start] tells, and as worked.
func _job_ticks(sim: Simulation, worker: int, rank: int, start: SimEvent.Kind) -> Array[int]:
	sim.set_skill(ROGUE, &"mender")
	sim.set_skill(worker, LOCKPICKER)
	_practise(sim, LOCKPICKER, _practice_for(rank))
	var told: Array[SimEvent] = _of_kind(_told_until(sim, start), start)
	if told.is_empty():
		return []
	assert_eq(told[0].source_id, worker, "setup: who works")
	var worked: int = 0
	while sim.expedition.state == Expedition.State.WORKING and worked < 300:
		sim.step()
		worked += 1
	return [told[0].amount, worked]


# --- R4 ------------------------------------------------------------------------


func test_r4_a_higher_rank_finds_more() -> void:
	assert_eq(SkillRanks.RANK_PAY, 0.15)
	for kind: StringName in [CHEST, STONE]:
		var skill: StringName = Content.quest(kind).microskill
		for size: QuestDef.Size in [PLAIN, GRAND]:
			for i: int in RANKS.size():
				var sim: Simulation = _quest_ahead(kind, size)
				_practise(sim, skill, _practice_for(RANKS[i]))
				assert_almost_eq(sim.party.skills.pay(skill), PAYS[i], 0.0001, "what it says")
				_check_paid(sim, Content.quest(kind), size, PAYS[i])

	# The chest that raises the rank is paid, and worked, at the rank it began with.
	var ranking: Simulation = _quest_ahead(CHEST, GRAND)
	_practise(ranking, LOCKPICKER, _practice_for(3) - 1)
	_check_paid(ranking, Content.quest(CHEST), GRAND, 1.15)
	assert_eq(ranking.party.skills.rank(LOCKPICKER), 3, "and the rank is reached")
	var ticks: Array[int] = []
	for practice: int in [_practice_for(3) - 1, _practice_for(2)]:
		var sim: Simulation = _quest_ahead(CHEST)
		_practise(sim, LOCKPICKER, practice)
		var told: Array[SimEvent] = _told_until(sim, SimEvent.Kind.QUEST_STARTED)
		ticks.append(_of_kind(told, SimEvent.Kind.QUEST_STARTED)[0].amount)
	assert_eq(ticks[0], ticks[1], "its work is rank 2's")

	# A cache holds what it held.
	var held: Array[Array] = []
	for rank: int in RANKS:
		var sim: Simulation = _gate_ahead(&"locked_gate")
		_practise(sim, LOCKPICKER, _practice_for(rank))
		var told: Array[SimEvent] = _told_until(sim, SimEvent.Kind.CACHE_OPENED)
		var paid: Array = []
		for kind: SimEvent.Kind in [
			SimEvent.Kind.GOLD_GAINED, SimEvent.Kind.XP_GAINED, SimEvent.Kind.RESOURCE_GAINED
		]:
			for event: SimEvent in _of_kind(told, kind):
				paid.append([kind, event.target_id, event.amount])
		held.append(paid)
	assert_gt(held[0].size(), 5, "setup: gold, XP for four and a resource")
	assert_eq(held[1], held[0], "a cache at rank 3")
	assert_eq(held[2], held[0], "a cache at rank 5")


## Has [param sim]'s party do the quest [param def] of [param size] it stands before, and checks
## it gives [param times] the pay the size has.
func _check_paid(sim: Simulation, def: QuestDef, size: QuestDef.Size, times: float) -> void:
	var gold: int = sim.party.gold
	var what: String = "%s of size %d, %.2f times" % [def.id, size, times]
	var told: Array[SimEvent] = _told_until(sim, SimEvent.Kind.QUEST_DONE)
	var level: int = sim.expedition.level_at(sim.expedition.depth)
	var pay: int = roundi(def.reward_at(level, size) * times)
	assert_eq(_of_kind(told, SimEvent.Kind.QUEST_DONE)[0].amount, pay, what + ": told")
	if def.reward != QuestDef.Reward.XP:
		assert_eq(sim.party.gold - gold, pay, what + ": the gold")
		return
	assert_eq(sim.party.gold, gold, what + ": no gold")
	for hero: Hero in sim.party.heroes:
		var gained: int = 0
		for event: SimEvent in _of_kind(told, SimEvent.Kind.XP_GAINED):
			gained += event.amount if event.target_id == hero.id else 0
		assert_eq(gained, pay, what + ": hero %d's XP" % hero.id)


# --- R5 ------------------------------------------------------------------------


func test_r5_practice_is_saved() -> void:
	var sim := Simulation.new(312)
	var fresh: int = sim.state_hash()
	assert_false(sim.to_save().has("skills"), "none yet, none written")
	_practise(sim, LOCKPICKER, _practice_for(3) + 1)
	_practise(sim, &"mender", 1)
	assert_ne(sim.state_hash(), fresh, "practice is in the hash")
	var saved: Dictionary = _through_json(sim.to_save())
	assert_eq(
		saved.get("skills", {}) as Dictionary,
		{"lockpicker": float(_practice_for(3) + 1), "mender": 1.0},
		"the practice of each"
	)
	assert_eq(Simulation.save_problems(saved), PackedStringArray(), "no problem")
	var loaded: Simulation = Simulation.from_save(saved)
	assert_eq(_practices(loaded), {LOCKPICKER: _practice_for(3) + 1, &"mender": 1}, "back")
	assert_eq(loaded.party.skills.rank(LOCKPICKER), 3, "at its rank")
	assert_eq(loaded.drain_events().size(), 0, "and no rank is told of")

	var old: Dictionary = saved.duplicate(true)
	old.erase("skills")
	_check_loads(old, {}, "a save without it")
	old["skills"] = {"juggling": 50.0, "mender": 7.0}
	_check_loads(old, {&"mender": 7}, "a skill the game no longer has")
	for wrong: Variant in [null, 5, [], {"mender": "many"}, {"mender": -4.0}, {"mender": 1.5}]:
		old["skills"] = wrong
		_check_loads(old, {}, "skills: %s" % [wrong])


## Checks that [param data] loads with no problem, its party holding [param practices].
func _check_loads(data: Dictionary, practices: Dictionary, what: String) -> void:
	assert_eq(Simulation.save_problems(data), PackedStringArray(), what + ": no problem")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, what + ": it loads")
	if loaded != null:
		assert_eq(_practices(loaded), practices, what)


# --- R7 ------------------------------------------------------------------------


func test_r7_the_journal_says_a_rank() -> void:
	var main: Main = make_main()
	add_child_autofree(main)
	for part: Node in [main.driver, main.world, main.effects, main.hud]:
		part.set_process(false)
	var sim: Simulation = main.simulation
	_stand_at_quest(sim, CHEST, PLAIN)
	_practise(sim, LOCKPICKER, _practice_for(3) - 1)
	var ranked: Array[SimEvent] = []
	var hear := func(event: SimEvent) -> void:
		if event.kind == SimEvent.Kind.SKILL_RANKED:
			ranked.append(event)
	main.world.sim_event.connect(hear)
	var parts: Array[StringName] = [&"effects", &"sound", &"hud", &"milestones", &"moment"]
	for i: int in 600:
		sim.step()
		main.world.sync(STEP)
		for part: Callable in MainFixture.frame_calls(main, parts):
			part.call(STEP)
		if not ranked.is_empty():
			break
	assert_eq(ranked.size(), 1, "setup: the chest raises the rank")
	var journal: Journal = main.hud.journal
	var said: Array[int] = []
	for i: int in journal.count():
		if journal.sentence_of(i) == "Lockpicker reached Adept":
			said.append(i)
	assert_eq(said.size(), 1, "said once: %s" % [journal.lines()])
	if said.size() == 1:
		assert_eq(journal.tone_of(said[0]), UiColours.GOLD, "a gain's colour")
