extends HudFixture
## Acceptance tests for specs/365-goals-that-come-true/spec.md, one per requirement. R5 is the
## wiki's, and R6 is the older specs' tests and `perf`'s.

const SEED: int = 365
const KING_STAGE: int = 5
const LATER_STAGE: int = 10
const WEAK_LEVEL: int = 6
const CLAYPITS: StringName = &"claypits"
## A guardian no blow can dent, for a fight lost to the clock.
const VAST: int = 100_000_000
const WARY: String = "Slime King: next try in 6:40, or at level 7"
const REACH: String = "Reach Mossy Hollow 6"
const AFTER: String = "after the Slime King"


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null
	_ui = null


# --- Helpers -------------------------------------------------------------------


## A HUD over a new game whose heroes are of [param level], in the UI's smallest room.
func _hud_over_a_party(level: int = WEAK_LEVEL) -> void:
	_step_limit = LIMIT_TICKS_5_MIN
	var sim := Simulation.new(SEED)
	set_party_level(sim, level)
	_make_hud(sim, true, UiRoot.MIN_ROOM, true)


## Rides to the Slime King and loses to the limit with [param left] of its health left, a share.
func _guardian_time_out(left: float) -> bool:
	_sim.set_guardian_order(_sim.expedition.guardian_order)
	before_guardian(_sim, KING_STAGE, 0.0, true, true)
	if not _step_until(_fighting):
		return false
	var battle: Battle = _sim.expedition.battle
	for monster: Combatant in battle.monsters:
		monster.max_health = VAST
		monster.health = roundi(VAST * left)
	battle.tick = Combatant.seconds_to_ticks(Expedition.BATTLE_LIMIT_SECONDS) - 1
	return _step_until(func() -> bool: return _sim.expedition.state == Expedition.State.REVIVING)


## The row on screen whose sentence is [param sentence], or null (a failed test).
func _row_of(sentence: String) -> GoalRow:
	for row: GoalRow in _hud.goals_view.rows:
		if row.visible and row.sentence_label.text == sentence:
			return row
	fail_test("no '%s': %s" % [sentence, _hud.goals.lines()])
	return null


## The party hunting on the Slime King's stage, reached and the target, with auto-push on.
func _hunting_at_the_king() -> void:
	_hunting_on(KING_STAGE, KING_STAGE)
	_sim.set_auto_push(true)
	_frame()


## The first goal's sentence with the deepest stage at [param stage].
func _guardian_goal_at(stage: int) -> String:
	_hunting_on(stage, stage - 1)
	_frame()
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)
	_frame()
	return _hud.goals.lines()[0]


## The wary goal for the Slime King, the party at [param level] when it lost.
func _wary_goal_at(level: int, stage: int = KING_STAGE) -> String:
	set_party_level(_sim, level)
	_sim.expedition.wariness.begin(_sim.expedition, stage)
	_hud.advance(0.0)
	return _hud.goals.lines()[0]


# --- R1 ------------------------------------------------------------------------


func test_r1_a_guardians_goal_keeps_its_name() -> void:
	_hud_over_a_party()
	assert_true(_guardian_time_out(0.51), "setup: out of time")
	assert_not_null(_row_of(WARY), "after the time ran out")
	var note: String = "\n".join(_hud.defeat_note.lines())
	assert_string_contains(note, "Ran out of time against the Slime King", "the note says how")
	assert_string_contains(note, "51%", "and by how much")
	assert_true(_until_standing())

	assert_true(_guardian_wipe(KING_STAGE), "setup: a wipe")
	assert_not_null(_row_of(WARY), "after the heroes fell")
	note = "\n".join(_hud.defeat_note.lines())
	assert_string_contains(note, "Beaten by the Slime King", "the note says how")


func test_r1_the_level_is_the_one_that_ends_the_wait() -> void:
	_hud_over_a_party()
	assert_true(_guardian_wipe(KING_STAGE), "setup: beaten")
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)  # the stages the setup reached
	# One who joins below the level of the loss does not bring the end nearer.
	set_level_keeping_health(_sim.party.heroes[0], WEAK_LEVEL - 2)
	_frame()
	assert_string_ends_with(_hud.goals.lines()[0], "or at level 7", "still the loss's")
	set_party_level(_sim, WEAK_LEVEL)
	_frame()
	assert_true(_sim.expedition.wariness.is_wary(), "at level 6 it waits")
	set_party_level(_sim, WEAK_LEVEL + 1)
	_frame()
	assert_false(_sim.expedition.wariness.is_wary(), "at level 7 it does not")
	assert_not_null(_row_of("Beat the Slime King"), "the goal without its wait")


func test_r1_no_level_past_the_last() -> void:
	_hud_over_a_party()
	_guardian_goal_at(KING_STAGE)
	assert_string_ends_with(
		_wary_goal_at(Hero.LEVEL_CAP - 1), "in 6:40, or at level %d" % Hero.LEVEL_CAP
	)
	assert_eq(_wary_goal_at(Hero.LEVEL_CAP), "Slime King: next try in 6:40", "none to gain")


# --- R2 ------------------------------------------------------------------------


func test_r2_no_countdown_that_will_not_come_true() -> void:
	_hud_over_a_party()
	_hunting_at_the_king()
	var row: GoalRow = _row_of(REACH)
	assert_string_starts_with(row.detail_label.text, "in ", "setup: it counts")
	_wary_goal_at(WEAK_LEVEL)
	row = _row_of(REACH)
	assert_eq(row.detail_label.text, AFTER, "while the party keeps away")
	var line: int = _line(REACH)
	assert_eq(_hud.goals.hint(line), StageGoals.wary_hint(), "and its tooltip says why")
	var share: float = float(KING_STAGE) / (KING_STAGE + 1)
	for i: int in 30:
		_frame()
		if _hud.goals.progress(line) != share or row.detail_label.text != AFTER:
			fail_test("frame %d: %s, %.3f" % [i, row.detail_label.text, _hud.goals.progress(line)])
			break

	set_party_level(_sim, WEAK_LEVEL + 1)
	_frame()
	assert_false(_sim.expedition.wariness.is_wary(), "setup: it no longer keeps away")
	assert_string_starts_with(_row_of(REACH).detail_label.text, "in ", "it counts again")

	assert_true(_guardian_wipe(KING_STAGE), "setup: a loss")
	assert_eq(_sim.expedition.state, Expedition.State.REVIVING, "setup: down")
	assert_eq(_row_of(REACH).detail_label.text, AFTER, "from the loss on, while it is down")


func test_r2_the_hold_order_keeps_it_away_too() -> void:
	_hud_over_a_party()
	_hunting_at_the_king()
	_sim.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_frame()
	assert_eq(_row_of(REACH).detail_label.text, AFTER, "under Hold")
	assert_eq(_hud.goals.hint(_line(REACH)), StageGoals.holding_hint(), "and why")
	# On a stage with no guardian of its own nothing keeps it from the next.
	_hunting_on(KING_STAGE - 1, KING_STAGE - 1)
	_sim.expedition.deepest_depth = KING_STAGE - 1
	_sim.set_auto_push(true)
	_frame()
	var line: int = _line("Reach Mossy Hollow 5")
	assert_string_starts_with(_hud.goals.detail(line), "in ", "the stage before counts")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_guardian_met_again_is_told_apart() -> void:
	_hud_over_a_party()
	assert_eq(_guardian_goal_at(KING_STAGE), "Beat the Slime King", "the area's first")
	assert_eq(_guardian_goal_at(LATER_STAGE - 1), "Beat the Slime King on stage 10", "its second")
	assert_eq(_guardian_goal_at(LATER_STAGE), "Beat the Slime King on stage 10", "and on it")
	assert_eq(
		_wary_goal_at(WEAK_LEVEL, LATER_STAGE),
		"Slime King on stage 10: next try in 6:40, or at level 7",
		"and beaten by it"
	)


# --- R4 ------------------------------------------------------------------------


func test_r4_a_goal_that_opens_the_map_says_so() -> void:
	var sim := Simulation.new(SEED)
	sim.expedition.travel.open[CLAYPITS] = true
	_make_hud(sim, true, UiRoot.MIN_ROOM, true)
	_settle()
	var row: GoalRow = _row_of("Visit The Claypits")
	assert_eq(row.detail_label.text, "Map", "its own word")
	assert_eq(
		row.detail_label.get_theme_color(&"font_color"), UiColours.colour(UiColours.GOLD), "in gold"
	)
	assert_true(row.arrow_rect().has_area(), "and the >")
	assert_gt(row.arrow_rect().position.x, row.detail_label.position.x, "after it")
	assert_false(row.bar_rect().has_area(), "no bar, as ever")
	assert_false(_hud.area_map.is_open(), "setup")
	await _click(row)
	assert_true(_hud.area_map.is_open(), "a click opens the Map")
	_hud.area_map.close()

	# Achieved, there is nothing left to click.
	_sim.set_destination(CLAYPITS, 1)
	var there: Callable = func() -> bool: return _sim.expedition.place == CLAYPITS
	assert_true(_step_until(there, LIMIT_TICKS_5_MIN), "setup: arrived")
	var line: int = _line("Visit The Claypits")
	assert_true(_hud.goals.is_finished(line), "setup: it celebrates")
	row = _row_of("Visit The Claypits")
	assert_eq(row.detail_label.text, "", "no word")
	assert_false(row.arrow_rect().has_area(), "and no >")
