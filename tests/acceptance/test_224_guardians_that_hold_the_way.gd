extends HudFixture
## Acceptance tests for specs/224-guardians-that-hold-the-way/spec.md, one per requirement. R6 is
## the table of hours in tools/tests/runs/test_sim_hours.py, with test_036's R6.

const SEED: int = 1
const KING_STAGE: int = 5
const CHALLENGE: Expedition.GuardianOrder = Expedition.GuardianOrder.CHALLENGE
## R1's numbers: each guardian's health and damage.
const WALLS: Dictionary[StringName, Vector2i] = {
	&"slime_king": Vector2i(19_000, 42),
	&"clay_colossus": Vector2i(82_000, 160),
	&"bone_lord": Vector2i(165_000, 90),
	&"deep_maw": Vector2i(400_000, 210),
}
const WEAK_LEVEL: int = 8
const STRONG_LEVEL: int = 30
## The words the goal for the Slime King says at the moment of the loss: 600 game seconds are
## 400 real ones.
const WARY_AT_LOSS: String = "Slime King: next try in 6:40, or at level 9"
const WARY_LINE: String = "Wary of the Slime King, the party grows before it goes back"
## R4b's levels: each area's first guardian falls near this level in spec 229's fitted runs, the
## lowest at which a party with that run's ranks wins most fights (test_229's R3).
const GUARDIAN_LEVELS: Dictionary[StringName, int] = {
	&"mossy_hollow": 9,
	&"claypits": 22,
	&"old_crypt": 30,
	&"ember_deep": 45,
}

# --- Helpers -------------------------------------------------------------------


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null


## Steps [param sim] until a fight that holds a guardian ends, losing it outright as it starts
## if [param lose]. Returns the events of every tick stepped.
static func _fight_guardian(sim: Simulation, lose: bool) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for i: int in LIMIT_TICKS:
		var guarded: bool = guardian_fought(sim)
		if lose and guarded:
			for fighter: Combatant in sim.expedition.battle.heroes:
				fighter.health = 0
		sim.step()
		var drained: Array[SimEvent] = sim.drain_events()
		events.append_array(drained)
		if guarded and not _of_kind(drained, SimEvent.Kind.ENCOUNTER_ENDED).is_empty():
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


## Steps [param sim] once and checks the wariness ended then, told by WARY_ENDED of stage 5.
func _ends_on_next_step(sim: Simulation, why: String) -> void:
	assert_true(sim.expedition.wariness.is_wary(), "wary before: " + why)
	var ended: Array[SimEvent] = _of_kind(run_ticks(sim, 1), SimEvent.Kind.WARY_ENDED)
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
		var ended: Array[SimEvent] = _of_kind(events, SimEvent.Kind.ENCOUNTER_ENDED)
		var won: bool = not ended.is_empty() and ended[-1].flag
		var slain: bool = not _of_kind(events, SimEvent.Kind.GUARDIAN_SLAIN).is_empty()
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
		if not _of_kind(events, SimEvent.Kind.ENCOUNTER_STARTED).is_empty():
			fights += 1 if guardian_fought(sim) else 0
		deepest = maxi(deepest, e.depth)
	assert_eq(fights, 0, "no fight holds the guardian in ten game minutes")
	assert_eq(deepest, KING_STAGE, "the party stays on the guardian's stage")
	assert_true(e.wariness.is_wary(), "still wary at the end")
	assert_true(e.is_holding(), "and holding")

	# Sent up through the guardian from the stage below it, beaten there: it stands up on the near
	# side of it (spec 384), and goes on up.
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
	var at_king: Callable = func() -> bool: return guardian_fought(sim)
	assert_true(step_until(sim, at_king, LIMIT_TICKS), "meets the guardian on the way up")
	_fight_guardian(sim, true)
	assert_true(e.wariness.is_wary(), "wary after losing on the way up")
	sim.set_target_depth(KING_STAGE - 1)
	run_ticks(sim, 1)
	# A lambda keeps the values it was made with: this one asks the second run.
	var up: Callable = func() -> bool: return e.state != Expedition.State.REVIVING
	assert_true(step_until(sim, up, LIMIT_TICKS), "revived")
	assert_eq(e.depth, KING_STAGE, "on the guardian's stage")
	var highest: int = e.depth
	for i: int in ticks_in(120.0):
		_step_level_held(sim, 1)
		highest = mini(highest, e.depth)
		fights += 1 if guardian_fought(sim) else 0  # ticks of a fight, here
	assert_eq(highest, KING_STAGE - 1, "it gets where it was sent")
	assert_eq(fights, 0, "and does not fight it again")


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

	# Another area: kept from nothing there, even before the step that ends it.
	sim = _beaten()
	sim.expedition.area = &"claypits"
	assert_false(sim.expedition.wariness.keeps_from(sim.expedition, KING_STAGE), "not there")
	sim.expedition.area = &"mossy_hollow"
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
	var began: Array[SimEvent] = _of_kind(_events, SimEvent.Kind.WARY_BEGAN)
	assert_eq(began.size(), 1, "WARY_BEGAN once")
	if began.size() == 1:
		assert_eq(began[0].amount, KING_STAGE, "with the guardian's stage")
		assert_eq(began[0].source_id, -1, "and no source")
	assert_true(_hud.goals.lines().has(WARY_AT_LOSS), "the goal: %s" % [_hud.goals.lines()])
	# A real minute on, by the wall clock.
	_step_until(func() -> bool: return false, GamePace.ticks_in(60.0))
	var later: String = WARY_AT_LOSS.replace("6:40", "5:40")
	assert_true(_hud.goals.lines().has(later), "a minute later: %s" % [_hud.goals.lines()])
	# The wipe's own line says what beat the party; one more line says it is wary.
	var beaten: int = 0
	var wary: int = 0
	for i: int in _hud.journal.count():
		var said: String = _hud.journal.sentence_of(i)
		beaten += 1 if said.begins_with("Beaten by the Slime King") else 0
		wary += 1 if said == WARY_LINE else 0
	var text: String = "\n".join(_hud.journal.lines())
	assert_eq(beaten, 1, "the wipe's line, once:\n" + text)
	assert_eq(wary, 1, "the loss noted once:\n" + text)
	_events.clear()
	_sim.set_guardian_order(CHALLENGE)
	_step_until(func() -> bool: return true, 1)
	var ended: Array[SimEvent] = _of_kind(_events, SimEvent.Kind.WARY_ENDED)
	assert_eq(ended.size(), 1, "WARY_ENDED once")
	if ended.size() == 1:
		assert_eq(ended[0].amount, KING_STAGE, "with the guardian's stage")
	assert_true(_hud.goals.lines().has("Beat the Slime King"), "the goal as it was")


# --- R4b -----------------------------------------------------------------------


func test_r4b_the_level_a_guardian_wants_is_true() -> void:
	for id: StringName in GUARDIAN_LEVELS:
		var area: AreaDef = Content.area(id)
		assert_eq(area.guardian_level, GUARDIAN_LEVELS[id], "%s names its level" % id)
		assert_eq(
			StageGoals.guardian_level(area, area.guardian_stage),
			GUARDIAN_LEVELS[id],
			"%s's first guardian wants it" % id
		)
	var mossy: AreaDef = Content.area(&"mossy_hollow")
	var later: int = mossy.guardian_stage + Expedition.GUARDIAN_EVERY
	assert_eq(
		StageGoals.guardian_level(mossy, later),
		GUARDIAN_LEVELS[&"mossy_hollow"] + Expedition.GUARDIAN_EVERY,
		"a later guardian adds the stages between"
	)
	var unnamed: AreaDef = mossy.duplicate() as AreaDef
	unnamed.guardian_level = 0
	assert_true(
		"\n".join(unnamed.validate()).contains("guardian_level"), "validate wants it above 0"
	)
	# The goal's count and the defeat note's reason say it.
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK_LEVEL)
	_make_hud(sim, false)
	assert_true(_guardian_wipe(KING_STAGE), "beaten by the Slime King")
	var wanted: int = GUARDIAN_LEVELS[&"mossy_hollow"]
	var line: int = _hud.goals.lines().find(WARY_AT_LOSS)
	assert_ne(line, -1, "the guardian's goal: %s" % [_hud.goals.lines()])
	assert_eq(_hud.goals.detail(line), "level %d of about %d" % [WEAK_LEVEL, wanted], "its count")
	var reason: String = "Heroes are level %d: about level %d can win" % [WEAK_LEVEL, wanted]
	assert_true(_hud.defeat_note.lines().has(reason), "the note: %s" % [_hud.defeat_note.lines()])


# --- R5 ------------------------------------------------------------------------


func test_r5_old_saves_load() -> void:
	var sim := Simulation.new(SEED)
	for id: StringName in Content.area_ids():
		sim.expedition.travel.open[id] = true
		sim.expedition.travel.guardians_beaten[id] = true
	var loaded: Simulation = Simulation.from_save(_through_json(sim.to_save()))
	assert_not_null(loaded, "the save loads")
	assert_eq(loaded.expedition.travel.open_ids(), Content.area_ids(), "every area is still open")
