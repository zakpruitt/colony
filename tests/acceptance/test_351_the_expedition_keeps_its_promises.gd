extends SidePathFixture
## Acceptance tests for specs/351-the-expedition-keeps-its-promises/spec.md, by requirement.

const CHEST: StringName = &"locked_chest"
const KNIGHT: int = 1
## The hero of [method _with_a_bench] at camp, a Mage, and the one in whose spot it goes down.
const BENCHED: int = 5
const ROGUE: int = 2
const STRONG: int = 24
## The measured case: a stage held for a game hour, in which each seed passes by quests enough,
## looked at every so many ticks.
const HELD_STAGE: int = 4
const HELD_TICKS: int = 3600 * Simulation.TICKS_PER_SECOND
const MISSES: int = 5
const LOOK_TICKS: int = 10

# --- Helpers -------------------------------------------------------------------


## Has every hero of [param sim] who holds [param skill] hold another.
func _nobody_holds(sim: Simulation, skill: StringName) -> void:
	for hero: Hero in sim.party.heroes:
		if hero.skill == skill:
			hero.skill = &"mender" if skill != &"mender" else &"strongarm"


## A flat party just past a chest nobody could open, and that chest's room.
func _past_a_chest() -> Array:
	var sim: Simulation = _party_short_of(CHEST)
	_nobody_holds(sim, Content.quest(CHEST).microskill)
	var e: Expedition = sim.expedition
	var line: StageCourse = PartyPlaces.course(e)
	var key := Vector2i(e.depth, line.chamber_at(e.x + 1.0))
	sim.drain_events()
	var events: Array[SimEvent] = _events_until(
		sim, func() -> bool: return e.chambers.kept(key.x, key.y).missed, LIMIT_TICKS_90_S
	)
	assert_eq(_of_kind(events, SimEvent.Kind.QUEST_MISSED).size(), 1, "the miss is told")
	return [sim, key]


## Puts [param sim]'s party a step outside room [param key], walking in.
func _walk_in_again(sim: Simulation, key: Vector2i) -> void:
	var e: Expedition = sim.expedition
	e._place(PartyPlaces.course(e).stretch_of(key.y).x - 1.1)
	e.facing = 1


## Holds the party [param e] is of at the door of its stage, in none of its other rooms.
static func _keep_out(e: Expedition) -> void:
	e._place(PartyPlaces.course(e).entry)


func _refill_ticks(stage: int) -> int:
	return ticks_in(DepthTiming.respawn_seconds_at(stage))


## A strong party on winding stage 1 with a hero on the bench.
func _with_a_bench(level: int = STRONG) -> Simulation:
	var sim: Simulation = winding_simulation(1)
	set_party_level(sim, level)
	sim.set_auto_push(false)
	for id: StringName in Content.hero_class_ids():
		if sim.party.has_class(id):
			continue
		var made := Hero.new(BENCHED, Content.hero_class(id))
		made.upgrades = sim.party.upgrades
		made.level = level
		made.xp = Hero.xp_for_level(level)
		made.health = made.max_health()
		sim.party.artifacts.append(id)
		sim.party.bench.append(made)
		break
	return sim


func _goes_down(sim: Simulation, id: int) -> bool:
	return sim.party.heroes.any(func(hero: Hero) -> bool: return hero.id == id)


## A strong party fighting in a room a side path leaves, the fight begun short of where it leaves
## and able to open its gate; that path. Null with none found.
func _fight_before_a_gate(from_seed: int = 1) -> Array:
	for seed_value: int in range(from_seed, from_seed + GATE_SEEDS):
		var sim: Simulation = winding_simulation(seed_value)
		var e: Expedition = sim.expedition
		var level: LabyrinthLevel = sim.labyrinth.level(1)
		for path: SidePath in level.side_paths:
			var room: int = _room_of(level, path)
			var stretch: Vector2 = level.course.stretch_of(room)
			var inside: bool = path.at > stretch.x + 1.0 and path.at < stretch.y - 2.0
			if not inside or not e.chambers.is_populated(1, room):
				continue
			set_party_level(sim, STRONG)
			_make_able(sim, Content.gate(path.gate).microskill)
			sim.set_auto_push(false)
			e._place(stretch.x - 1.0)
			e.facing = 1
			_events_until(sim, _in_a_fight.bind(e), LIMIT_TICKS_90_S)
			return [sim, path, room]
	fail_test("no fight before a gate")
	return []


static func _in_a_fight(e: Expedition) -> bool:
	return e.state == Expedition.State.FIGHTING


## Wins [param sim]'s fight with the front hero two tiles past where [param path] leaves.
func _win_beyond(sim: Simulation, path: SidePath) -> void:
	var e: Expedition = sim.expedition
	var beyond: Vector2 = PartyPlaces.course(e).point_at(path.at + 2.0)
	e.battle.combatant(sim.party.heroes[0].id).x = beyond.x
	end_fight(sim)
	assert_gt(e.x, path.at + 1.0, "setup: the party gathers beyond the gate")


# --- R1 ------------------------------------------------------------------------


func test_r1_a_quest_nobody_can_do_goes_with_the_refill() -> void:
	var made: Array = _past_a_chest()
	var sim: Simulation = made[0]
	var key: Vector2i = made[1]
	var e: Expedition = sim.expedition
	var due: int = sim.tick + _refill_ticks(key.x)
	var gone: int = 0
	while sim.tick < due - 1:
		_keep_out(e)
		sim.step()
		gone += int(e.chambers.quest_in(key.x, key.y) != CHEST)
	assert_eq(gone, 0, "it waits for the refill time")
	sim.step()
	var next: StringName = e.chambers._quest_on_visit(key.x, key.y, 1)
	assert_eq(e.chambers.quest_in(key.x, key.y), next, "then the room's next visit has come")
	assert_eq(e.chambers.is_populated(key.x, key.y), next == &"", "monsters, or another quest")
	assert_eq(e.chambers.monsters_in(key.x, key.y).is_empty(), next != &"", "to be fought")


func test_r1_told_once_and_done_by_one_able_in_time() -> void:
	var made: Array = _past_a_chest()
	var sim: Simulation = made[0]
	var key: Vector2i = made[1]
	var e: Expedition = sim.expedition
	sim.drain_events()
	# Long enough to walk in twice more: a deep stage's time.
	e.chambers.kept(key.x, key.y).depth = DepthTiming.DEEP_DEPTH
	_walk_in_again(sim, key)
	var again: Array[SimEvent] = _events_until(
		sim, func() -> bool: return e.work.found() == key, LIMIT_TICKS_90_S
	)
	again.append_array(
		_events_until(sim, func() -> bool: return e.work.found().y < 0, LIMIT_TICKS_90_S)
	)
	assert_eq(_of_kind(again, SimEvent.Kind.QUEST_MISSED).size(), 0, "the miss is not told again")
	assert_eq(_of_kind(again, SimEvent.Kind.QUEST_FOUND).size(), 0, "nor the find")
	sim.set_skill(KNIGHT, Content.quest(CHEST).microskill)
	_walk_in_again(sim, key)
	var done: Array[SimEvent] = _events_until(
		sim,
		func() -> bool: return e.chambers.kept(key.x, key.y).cleared_tick >= 0,
		LIMIT_TICKS_90_S
	)
	assert_eq(_of_kind(done, SimEvent.Kind.QUEST_DONE).size(), 1, "one given the skill does it")


## The tick of a miss decides when the room refills, so two games that differ in it alone differ.
func test_r1_the_state_hash_tells_when_a_quest_was_passed_by() -> void:
	var hashes: Array[int] = []
	for later: int in [0, 0, 1] as Array[int]:
		var made: Array = _past_a_chest()
		var sim: Simulation = made[0]
		var key: Vector2i = made[1]
		sim.expedition.chambers.kept(key.x, key.y).missed_tick += later
		hashes.append(sim.state_hash())
	assert_eq(hashes[0], hashes[1], "the same game twice")
	assert_ne(hashes[0], hashes[2], "a tick later")


func test_r1_no_room_of_a_held_stage_goes_dead() -> void:
	for seed_value: int in [1, 2] as Array[int]:
		var sim: Simulation = winding_simulation(seed_value)
		set_party_level(sim, STRONG)
		sim.party.hero(KNIGHT).skill = &"trapspotter"
		sim.set_auto_push(false)
		Arrival.from_save(sim.expedition, 0, HELD_STAGE, HELD_STAGE, HELD_STAGE, false)
		var c: Chambers = sim.expedition.chambers
		var rooms: int = sim.labyrinth.level(HELD_STAGE).chambers.size()
		var missed_at: Dictionary[int, int] = {}
		var misses: int = 0
		var late: int = 0
		for i: int in HELD_TICKS:
			sim.step()
			if sim.tick % LOOK_TICKS > 0:
				continue
			for room: int in rooms:
				if not ChamberRules.is_passed_by(sim.expedition, HELD_STAGE, room):
					missed_at.erase(room)
				elif c.stood.y == room:
					continue
				elif not missed_at.has(room):
					missed_at[room] = sim.tick
					misses += 1
				elif sim.tick - missed_at[room] > _refill_ticks(HELD_STAGE) + LOOK_TICKS:
					late += 1
		assert_gte(misses, MISSES, "setup: seed %d passes quests by" % seed_value)
		assert_eq(late, 0, "seed %d: looks at a quest past its time" % seed_value)


func test_r1_the_view_follows() -> void:
	var sim: Simulation = _party_short_of(CHEST)
	_nobody_holds(sim, Content.quest(CHEST).microskill)
	var e: Expedition = sim.expedition
	var key := Vector2i(e.depth, PartyPlaces.course(e).chamber_at(e.x + 1.0))
	# On a visit whose next holds the same quest again.
	var record: ChamberState = e.chambers.kept(key.x, key.y)
	e.chambers._records[key] = record
	while (
		e.chambers._quest_on_visit(key.x, key.y, record.visit) != CHEST
		or e.chambers._quest_on_visit(key.x, key.y, record.visit + 1) != CHEST
	):
		record.visit += 1
	_show(sim)
	assert_true(_play_until(SimEvent.Kind.QUEST_MISSED), "passed by")
	_play_frame(false)
	var props: QuestProps = _world.quest_props
	var old: QuestProp = props.at(key.x, key.y)
	assert_not_null(props.reveal.mark_at(key), "the one passed by keeps its mark")
	var visit: int = record.visit
	for i: int in (_refill_ticks(key.x) + 10) * FRAMES_PER_TICK:
		_keep_out(e)
		_play_frame()
	assert_eq(e.chambers.quest_in(key.x, key.y), CHEST, "the same quest again")
	assert_eq(record.visit, visit, "and nobody has met it")
	assert_ne(props.at(key.x, key.y), old, "a new prop stands there")
	assert_not_null(props.at(key.x, key.y).sprite, "and waits")
	assert_null(props.reveal.mark_at(key), "not known already")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_gate_passed_in_a_fight_is_taken() -> void:
	var made: Array = _fight_before_a_gate()
	var sim: Simulation = made[0]
	var path: SidePath = made[1]
	var room: int = made[2]
	var e: Expedition = sim.expedition
	_win_beyond(sim, path)
	var left: Array[bool] = [false]
	var events: Array[SimEvent] = _events_until(
		sim,
		func() -> bool:
			left[0] = left[0] or e._key_here().y != room and e.side_path < 0
			return left[0] or e._side._gate_open,
		LIMIT_TICKS_3_MIN
	)
	assert_eq(_of_kind(events, SimEvent.Kind.GATE_OPENED).size(), 1, "its gate is opened")
	assert_false(left[0], "before the party leaves the room")
	_events_until(sim, func() -> bool: return e.side_path < 0, LIMIT_TICKS_90_S)
	assert_eq(e.facing, 1, "and the party goes on the way it was going")


func test_r2_not_under_press_on() -> void:
	var made: Array = _fight_before_a_gate()
	var sim: Simulation = made[0]
	var e: Expedition = sim.expedition
	sim.set_side_paths(Expedition.SidePaths.PRESS_ON)
	sim.step()
	var path: SidePath = made[1]
	_win_beyond(sim, path)
	var room: int = made[2]
	var events: Array[SimEvent] = _events_until(
		sim, func() -> bool: return e._key_here().y != room, LIMIT_TICKS_3_MIN
	)
	assert_eq(_of_kind(events, SimEvent.Kind.GATE_OPENED).size(), 0, "no gate is opened")
	assert_eq(e.side_path, -1, "none is turned onto")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_room_waits_for_the_party_to_leave() -> void:
	var sim: Simulation = winding_simulation(1)
	set_party_level(sim, STRONG)
	sim.set_auto_push(false)
	var e: Expedition = sim.expedition
	_events_until(sim, _in_a_fight.bind(e), LIMIT_TICKS_3_MIN)
	var key: Vector2i = e._battle_key
	assert_eq(key.x, 1, "setup: on stage 1")
	end_fight(sim)
	var cleared: int = e.chambers.kept(key.x, key.y).cleared_tick
	for hero: Hero in sim.party.heroes:
		hero.health = 1
	e._start_rest()
	var stretch: Vector2 = PartyPlaces.course(e).stretch_of(key.y)
	var past: int = 0
	var filled_round: int = 0
	var inside: bool = true
	while inside and sim.tick < cleared + LIMIT_TICKS_90_S:
		sim.step()
		inside = false
		for rank: int in sim.party.heroes.size():
			var at: float = PartyPlaces._formation_distance(e, rank)
			inside = inside or (at >= stretch.x and at <= stretch.y)
		inside = inside or e.side_path >= 0
		if inside and sim.tick > cleared + _refill_ticks(1):
			past += 1
			if e.chambers.is_populated(key.x, key.y) or e.chambers.quest_in(key.x, key.y) != &"":
				filled_round += 1
	assert_eq(filled_round, 0, "ticks the room was full round the party")
	assert_gt(past, 100, "it stood there well past the refill time")
	sim.step()
	var filled: bool = e.chambers.is_populated(key.x, key.y)
	filled = filled or e.chambers.quest_in(key.x, key.y) != &""
	assert_true(filled, "the last hero out, it fills")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_party_camps_for_a_waiting_swap() -> void:
	var sim: Simulation = _with_a_bench()
	var e: Expedition = sim.expedition
	_events_until(sim, _in_a_fight.bind(e), LIMIT_TICKS_3_MIN)
	sim.roster.swap(BENCHED)
	for hero: Hero in sim.party.heroes:
		e.battle.combatant(hero.id).health = hero.max_health()
	end_fight(sim)
	assert_eq(e.state, Expedition.State.RESTING, "unhurt, it makes camp after the fight")
	sim.drain_events()
	sim.step()
	assert_true(_goes_down(sim, BENCHED), "and the swap is made there")
	assert_false(_goes_down(sim, ROGUE), "in the other's place")
	assert_eq(_of_kind(sim.drain_events(), SimEvent.Kind.HERO_FIELDED).size(), 1, "told")
	var ticks: int = 1
	while e.state == Expedition.State.RESTING and ticks < LIMIT_TICKS_90_S:
		sim.step()
		ticks += 1
	assert_eq(ticks, ticks_in(SwapCamp.SECONDS), "the camp lasts long enough to be seen")
	assert_gte(SwapCamp.SECONDS, 2.0, "which is no flicker")


## A swap waiting decides whether the party camps after a fight it wins.
func test_r4_the_state_hash_tells_a_swap_is_waited_for() -> void:
	var sim: Simulation = _with_a_bench()
	var before: int = sim.state_hash()
	sim.expedition.swap_camp.waits = true
	assert_ne(sim.state_hash(), before, "waited for")
	sim.expedition.swap_camp.waits = false
	assert_eq(sim.state_hash(), before, "and not")


func test_r4_a_wiped_party_stands_up_with_the_new_hero() -> void:
	var sim: Simulation = _with_a_bench()
	sim.roster.swap(BENCHED)
	_wipe(sim)
	sim.step()
	assert_eq(sim.expedition.state, Expedition.State.REVIVING, "setup: down")
	sim.drain_events()
	while sim.expedition.state == Expedition.State.REVIVING:
		assert_false(_goes_down(sim, BENCHED), "not while it is down")
		sim.step()
	assert_true(_goes_down(sim, BENCHED), "it stands up with the new hero")
	for hero: Hero in sim.party.heroes:
		assert_eq(hero.health, hero.max_health(), "%s at full health" % hero.class_id)


func test_r4_a_party_sets_out_with_the_new_hero() -> void:
	var sim: Simulation = _with_a_bench()
	sim.expedition.travel.open[&"claypits"] = true
	sim.roster.swap(BENCHED)
	sim.step()
	assert_false(_goes_down(sim, BENCHED), "it waits while the party walks")
	sim.set_destination(&"claypits", 1)
	sim.step()
	assert_eq(sim.expedition.state, Expedition.State.JOURNEYING, "it sets out")
	assert_true(_goes_down(sim, BENCHED), "with the new hero")
	# One asked for on the way waits: the party has set out already.
	sim.roster.swap(ROGUE)
	sim.step()
	assert_false(_goes_down(sim, ROGUE), "one asked for on the way waits")


func test_r4_nobody_hurt_and_no_swap_no_camp() -> void:
	var sim: Simulation = _with_a_bench()
	var events: Array[SimEvent] = run_ticks(sim, LIMIT_TICKS_10_MIN)
	assert_gt(_of_kind(events, SimEvent.Kind.ENCOUNTER_ENDED).size(), 5, "it fought")
	assert_eq(_of_kind(events, SimEvent.Kind.REST_STARTED).size(), 0, "and never camped")


func test_r4_the_newcomer_does_not_rise_from_the_ground() -> void:
	var sim: Simulation = _with_a_bench()
	_show(sim)
	for i: int in 10:
		_play_frame()
	sim.roster.swap(BENCHED)
	_wipe(sim)
	assert_true(_play_until(SimEvent.Kind.PARTY_REVIVED), "it stands up again")
	var fallen: FallenParty = _world.fallen_party
	for hero: Hero in sim.party.heroes:
		assert_eq(fallen.is_standing(hero.id), hero.id != BENCHED, "%s rises" % hero.class_id)
	assert_eq(_world.character(BENCHED).rotation, 0.0, "the newcomer stands")
	assert_lt(_world.arrivals.shown(BENCHED), 1.0, "coming in")
	_pass_seconds(FallenParty.STAND_SECONDS + 0.2)
	assert_false(fallen.is_telling(), "and the wipe's story ends")


## With all four swapped nobody is left to rise, and the story still ends.
func test_r4_four_newcomers_end_the_wipes_story() -> void:
	add_class_like(&"knight", &"test_shield", "Shellback")
	var sim: Simulation = _with_a_bench()
	bench_others(sim, 3)
	_show(sim)
	_play_frame()
	for hero: Hero in sim.party.bench:
		sim.roster.swap(hero.id)
	assert_eq(sim.roster.waiting().size(), 4, "setup: a newcomer for each")
	_wipe(sim)
	assert_true(_play_until(SimEvent.Kind.PARTY_REVIVED), "it stands up again")
	_pass_seconds(0.2)
	assert_false(_world.fallen_party.is_telling(), "the wipe's story is over")
