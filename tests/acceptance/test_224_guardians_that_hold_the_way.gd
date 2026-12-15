extends HudFixture
## Acceptance tests for specs/224-guardians-that-hold-the-way/spec.md, one per requirement. R6 is
## tools/tests/godot/test_224_areas_take_time.py, with test_036's R6.

const SEED: int = 1
const KING_STAGE: int = 5
const CHALLENGE: Expedition.GuardianOrder = Expedition.GuardianOrder.CHALLENGE
## R1's numbers: each guardian's health and damage.
const WALLS: Dictionary[StringName, Vector2i] = {
	&"slime_king": Vector2i(21_000, 50),
	&"clay_colossus": Vector2i(95_000, 200),
	&"bone_lord": Vector2i(190_000, 120),
	&"deep_maw": Vector2i(480_000, 260),
}
const WEAK_LEVEL: int = 8
const STRONG_LEVEL: int = 30
## The words the goal for the Slime King says at the moment of the loss: 600 game seconds are
## 400 real ones.
const WARY_AT_LOSS: String = "Beaten by the Slime King. Trying again in 6:40, or a level sooner"

# --- Helpers -------------------------------------------------------------------


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null


## True while [param sim]'s fight holds a guardian.
static func _fighting_guardian(sim: Simulation) -> bool:
	var battle: Battle = sim.expedition.battle
	if battle == null:
		return false
	for monster: Combatant in battle.monsters:
		if Content.monster(monster.def_id).guardian:
			return true
	return false


## Steps [param sim] until a fight that holds a guardian ends, losing it outright as it starts
## if [param lose]. Returns the events of every tick stepped.
static func _fight_guardian(sim: Simulation, lose: bool) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in LIMIT_TICKS:
		var guarded: bool = _fighting_guardian(sim)
		if lose and guarded:
			for fighter: Combatant in sim.expedition.battle.heroes:
				fighter.health = 0
		sim.step()
		var drained: Array[SimEvent] = sim.drain_events()
		events.append_array(drained)
		if guarded and not _kinds(drained, SimEvent.Kind.ENCOUNTER_ENDED).is_empty():
			return events
	return events


## A level-8 party of seed 1 that has just lost to the Slime King on its stage 5, the stage it
## last held, under Challenge with auto-push off.
func _beaten() -> Simulation:
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK_LEVEL)
	before_guardian(sim, KING_STAGE, 0.0, true)
	sim.expedition.last_stable_depth = KING_STAGE
	_fight_guardian(sim, true)
	return sim


## Steps [param sim] [param ticks] ticks with every hero's XP kept at its level's start, so no
## level is gained; returns their events.
static func _step_level_held(sim: Simulation, ticks: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in ticks:
		for hero: Hero in sim.party.heroes:
			hero.xp = Hero.xp_for_level(hero.level)
		sim.step()
		events.append_array(sim.drain_events())
	return events


## The events of [param kind] among [param events].
static func _kinds(events: Array[SimEvent], kind: SimEvent.Kind) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for event: SimEvent in events:
		if event.kind == kind:
			found.append(event)
	return found


## Steps [param sim] once and checks the wariness ended then, told by WARY_ENDED of stage 5.
func _ends_on_next_step(sim: Simulation, why: String) -> void:
	assert_true(sim.expedition.wariness.is_wary(), "wary before: " + why)
	var ended: Array[SimEvent] = _kinds(run_ticks(sim, 1), SimEvent.Kind.WARY_ENDED)
	assert_false(sim.expedition.wariness.is_wary(), "ended: " + why)
	assert_eq(ended.size(), 1, "one WARY_ENDED: " + why)
	if ended.size() == 1:
		assert_eq(ended[0].amount, KING_STAGE, "of the guardian's stage: " + why)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_guardians_numbers() -> void:
	for id: StringName in WALLS:
		var def: MonsterDef = Content.monster(id)
		assert_eq(def.max_health, WALLS[id].x, "%s's health" % id)
		assert_eq(def.damage, WALLS[id].y, "%s's damage" % id)
	for level: int in [WEAK_LEVEL, STRONG_LEVEL]:
		var sim := Simulation.new(SEED)
		raise_party(sim, level)
		for hero: Hero in sim.party.heroes:
			_spend_talents(hero)
			hero.health = hero.max_health()
		before_guardian(sim, KING_STAGE, 0.0, true)
		var events: Array[SimEvent] = _fight_guardian(sim, false)
		var ended: Array[SimEvent] = _kinds(events, SimEvent.Kind.ENCOUNTER_ENDED)
		var won: bool = not ended.is_empty() and ended[-1].flag
		var slain: bool = not _kinds(events, SimEvent.Kind.GUARDIAN_SLAIN).is_empty()
		gut.p("level %d: won %s at %.1f s" % [level, won, sim.seconds()])
		assert_false(ended.is_empty(), "the fight at level %d ends" % level)
		assert_eq(won and slain, level == STRONG_LEVEL, "a level-%d party wins" % level)


# --- R2 ------------------------------------------------------------------------


func test_r2_a_beaten_party_is_wary() -> void:
	var sim: Simulation = _beaten()
	var e: Expedition = sim.expedition
	var lost_at: int = sim.tick
	assert_eq(e.guardian_order, CHALLENGE, "under Challenge")
	assert_true(e.wariness.is_wary(), "wary once beaten")
	# Sent on past the guardian while down: it hunts on the stage instead.
	sim.set_target_depth(KING_STAGE + 1)
	var revived: Callable = func() -> bool: return e.state != Expedition.State.REVIVING
	assert_true(step_until(sim, revived, LIMIT_TICKS), "revived")
	assert_true(e.is_holding(), "is_holding() under Challenge")
	var left: int = ticks_in(Expedition.WARY_SECONDS) - (sim.tick - lost_at) - 1
	var fights: int = 0
	var deepest: int = e.depth
	for i: int in left:
		var events: Array[SimEvent] = _step_level_held(sim, 1)
		if not _kinds(events, SimEvent.Kind.ENCOUNTER_STARTED).is_empty():
			fights += 1 if _fighting_guardian(sim) else 0
		deepest = maxi(deepest, e.depth)
	assert_eq(fights, 0, "no fight holds the guardian in ten game minutes")
	assert_eq(deepest, KING_STAGE, "the party stays on the guardian's stage")
	assert_true(e.wariness.is_wary(), "still wary at the end")
	assert_true(e.is_holding(), "and holding")

	# Sent up through the guardian from the stage below it, beaten there: it stays below.
	sim = Simulation.new(SEED)
	e = sim.expedition
	set_party_level(sim, WEAK_LEVEL)
	sim.set_auto_push(false)
	e.depth = KING_STAGE + 1
	e.deepest_depth = KING_STAGE + 1
	e.last_stable_depth = KING_STAGE + 1
	e.target_depth = KING_STAGE + 1
	e._place(Arrival.column(sim.labyrinth, e.depth))
	sim.set_target_depth(KING_STAGE - 1)
	var at_king: Callable = func() -> bool: return _fighting_guardian(sim)
	assert_true(step_until(sim, at_king, LIMIT_TICKS), "meets the guardian on the way up")
	_fight_guardian(sim, true)
	assert_true(e.wariness.is_wary(), "wary after losing on the way up")
	sim.set_target_depth(KING_STAGE - 1)
	run_ticks(sim, 1)
	assert_true(step_until(sim, revived, LIMIT_TICKS), "revived below")
	assert_true(e.is_holding(), "holding below the guardian")
	var highest: int = e.depth
	for i: int in ticks_in(120.0):
		_step_level_held(sim, 1)
		highest = mini(highest, e.depth)
		fights += 1 if _fighting_guardian(sim) else 0
	assert_eq(highest, KING_STAGE + 1, "it stays below the guardian")
	assert_eq(fights, 0, "and does not fight it")


# --- R3 ------------------------------------------------------------------------


func test_r3_wariness_ends() -> void:
	# A level gained by every hero; one hero's level is not the lowest's.
	var sim: Simulation = _beaten()
	raise(sim.party.heroes[0], WEAK_LEVEL + 1)
	run_ticks(sim, 1)
	assert_true(sim.expedition.wariness.is_wary(), "one hero's level ends nothing")
	raise_party(sim, WEAK_LEVEL + 1)
	_ends_on_next_step(sim, "a level gained")

	# WARY_SECONDS after the loss, to the tick.
	sim = _beaten()
	var lost_at: int = sim.tick
	_step_level_held(sim, ticks_in(Expedition.WARY_SECONDS) - 1 - (sim.tick - lost_at))
	assert_almost_eq(sim.expedition.wariness.seconds_left(sim.tick), 0.1, 0.001, "a tick left")
	_ends_on_next_step(sim, "600 game seconds")

	# A guardian order, the one it holds too.
	sim = _beaten()
	sim.set_guardian_order(CHALLENGE)
	_ends_on_next_step(sim, "an order given")

	# Another area.
	sim = _beaten()
	sim.expedition.travel.open[&"claypits"] = true
	var revived: Callable = func() -> bool: return sim.expedition.state != Expedition.State.REVIVING
	assert_true(step_until(sim, revived, LIMIT_TICKS), "revived")
	sim.set_destination(&"claypits", 1)
	_ends_on_next_step(sim, "off to another area")

	# The guardian dead.
	sim = _beaten()
	var level: LabyrinthLevel = sim.labyrinth.level(KING_STAGE)
	var fill: ChamberState = sim.expedition.chambers.record(
		KING_STAGE, ChamberRules.way_on_room(level.course)
	)
	fill.cleared_tick = sim.tick
	fill.monsters = []
	_ends_on_next_step(sim, "the guardian dead")

	# Not saved, and in the hash only while it holds.
	sim = _beaten()
	var loaded: Simulation = Simulation.from_save(sim.to_save())
	assert_false(loaded.expedition.wariness.is_wary(), "a loaded game is not wary")
	var e: Expedition = sim.expedition
	var wary: GuardianWariness = e.wariness
	var with_it: int = sim.state_hash()
	e.wariness = GuardianWariness.new()
	assert_ne(sim.state_hash(), with_it, "the hash holds the wariness while it holds")
	e.wariness = wary
	sim.set_guardian_order(CHALLENGE)
	run_ticks(sim, 1)
	var after: int = sim.state_hash()
	e.wariness = GuardianWariness.new()
	assert_eq(sim.state_hash(), after, "and not once it has ended")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_party_says_so() -> void:
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK_LEVEL)
	_make_hud(sim, false)
	_hear_events()
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the Slime King")
	var began: Array[SimEvent] = _kinds(_events, SimEvent.Kind.WARY_BEGAN)
	assert_eq(began.size(), 1, "WARY_BEGAN once")
	if began.size() == 1:
		assert_eq(began[0].amount, KING_STAGE, "with the guardian's stage")
		assert_eq(began[0].source_id, -1, "and no source")
	assert_true(_hud.goals.lines().has(WARY_AT_LOSS), "the goal: %s" % [_hud.goals.lines()])
	# A real minute on, by the wall clock.
	_step_until(func() -> bool: return false, GamePace.ticks_in(60.0))
	var later: String = WARY_AT_LOSS.replace("6:40", "5:40")
	assert_true(_hud.goals.lines().has(later), "a minute later: %s" % [_hud.goals.lines()])
	var noted: int = 0
	for i: int in _hud.journal.count():
		noted += 1 if _hud.journal.sentence_of(i).begins_with("Beaten by the Slime King") else 0
	assert_eq(noted, 1, "the journal notes the loss once: %s" % [_hud.journal.lines()])
	_hear_events()
	_sim.set_guardian_order(CHALLENGE)
	_step_until(func() -> bool: return true, 1)
	var ended: Array[SimEvent] = _kinds(_events, SimEvent.Kind.WARY_ENDED)
	assert_eq(ended.size(), 1, "WARY_ENDED once")
	if ended.size() == 1:
		assert_eq(ended[0].amount, KING_STAGE, "with the guardian's stage")
	assert_true(_hud.goals.lines().has("Beat the Slime King"), "the goal as it was")


# --- R5 ------------------------------------------------------------------------


func test_r5_old_saves_load() -> void:
	var sim := Simulation.new(SEED)
	for id: StringName in Content.area_ids():
		sim.expedition.travel.open[id] = true
		sim.expedition.travel.guardians_beaten[id] = true
	var loaded: Simulation = Simulation.from_save(_through_json(sim.to_save()))
	assert_not_null(loaded, "the save loads")
	assert_eq(loaded.expedition.travel.open_ids(), Content.area_ids(), "every area is still open")
