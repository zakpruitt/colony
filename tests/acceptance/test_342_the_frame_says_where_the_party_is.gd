extends HudFixture
## Acceptance tests for specs/342-the-frame-says-where-the-party-is/spec.md, one per requirement:
## what the frame words, and what a click on it does, is the state the simulation is in.

const SEED: int = 342
const AWAY: StringName = &"claypits"
const SAFE_STAGE: int = 7
const ASKED: int = 9
const GUARDIAN_STAGE: int = 5
## Strong enough for the stages played here, and gaining no level in the time.
const STRONG: int = 60
## R5's run: the frames played, and the most of them that may remake the words. A second of a
## countdown is one, so most of these are the seconds of the run.
const PLAYED_FRAMES: int = 3600
const MOST_WORDED: int = 120
## What [method Countdown.show_road] is given for a note that counts.
const COUNTS: String = " in "


func before_each() -> void:
	super()
	_make_hud(Simulation.new(SEED))
	raise_party(_sim, STRONG)


# --- Helpers -------------------------------------------------------------------


## Plays until the party is in [param state]; false if it never is.
func _reaches(state: Expedition.State) -> bool:
	return _step_until(func() -> bool: return _sim.expedition.state == state)


## Sends the party from the stage it is on to stage 1 of another area, and plays until it is on
## its way.
func _set_out() -> void:
	_sim.expedition.travel.open[AWAY] = true
	_sim.set_destination(AWAY, 1)
	assert_true(_reaches(Expedition.State.JOURNEYING), "setup: on its way")


func _road_tip() -> String:
	return _hud.frame_tip.text_for(_hud.countdown)


## The row of the goal to reach the next stage, as painted, or null.
func _reach_row() -> GoalRow:
	for row: GoalRow in _hud.goals_view.rows:
		if row.visible and row.sentence_label.text.begins_with("Reach "):
			return row
	fail_test("no Reach goal: %s" % [_hud.goals.lines()])
	return null


## True, or a failed test, as the goal of reaching stage [constant SAFE_STAGE] + 1 counts nothing:
## its words and its bar, as decided and as painted.
func _is_not_counting(what: String) -> bool:
	var line: int = _line("Reach Mossy Hollow %d" % (SAFE_STAGE + 1))
	var row: GoalRow = _reach_row()
	if line < 0 or row == null:
		fail_test("%s: %s" % [what, _hud.goals.lines()])
		return false
	var share: float = float(SAFE_STAGE) / (SAFE_STAGE + 1)
	var words: String = "stage %d of %d" % [SAFE_STAGE, SAFE_STAGE + 1]
	var filled: float = row.fill_rect().size.x / maxf(row.track_rect().size.x, 1.0)
	if (
		row.detail_label.text == words
		and is_equal_approx(_hud.goals.progress(line), share)
		and absf(filled - share) < 0.01
	):
		return true
	fail_test("%s: '%s', %.2f painted" % [what, row.detail_label.text, filled])
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_a_target_is_not_chosen_for_the_wrong_area() -> void:
	var e: Expedition = _sim.expedition
	_hunting_on(SAFE_STAGE, SAFE_STAGE)
	_settle()
	var row: Vector2 = _ladder().layout.rung_rect(ASKED).get_center()
	assert_string_contains(_ladder().hover_text(ASKED), DepthLadder.CLICK_HINT, "before it leaves")
	_set_out()
	var shown: String = _hud.place_panel.target_label.text
	for depth: int in range(1, ASKED + 1):
		assert_false(_ladder().hover_text(depth).contains(DepthLadder.CLICK_HINT), "row %d" % depth)
	_click_ladder(row)
	_hud.advance(STEP)
	assert_eq(_hud.place_panel.target_label.text, shown, "a click on row 9 changes nothing")
	_hud.place_panel.plus_button.pressed.emit()
	_hud.place_panel.minus_button.pressed.emit()
	_hud.place_panel.plus_button.pressed.emit()
	assert_eq(_hud.place_panel.target_label.text, shown, "nor + and -")
	_frame()
	assert_false(e.travel.target_chosen, "the simulation was asked for nothing")
	assert_true(_reaches(Expedition.State.TRAVELLING), "it arrives")
	assert_eq(e.place, AWAY, "elsewhere")
	assert_eq(e.target_depth, 1, "with the target the journey gave it")

	assert_string_contains(_ladder().hover_text(3), DepthLadder.CLICK_HINT, "a click works again")
	_hud.place_panel.plus_button.pressed.emit()
	_frame()
	assert_eq(e.target_depth, 2, "and so does +")
	_settle()
	_click_ladder(_ladder().layout.rung_rect(3).get_center())
	_frame()
	assert_eq(e.target_depth, 3, "and the row")


# --- R2 ------------------------------------------------------------------------


func test_r2_holding_names_its_reason() -> void:
	var e: Expedition = _sim.expedition
	assert_eq(e.guardian_order, Expedition.GuardianOrder.CHALLENGE, "setup: no Hold order")
	assert_true(_guardian_wipe(GUARDIAN_STAGE), "setup: beaten by the guardian")
	assert_true(_until_standing(), "setup: on its feet")
	_sim.set_target_depth(GUARDIAN_STAGE + 1)
	assert_true(_step_until(func() -> bool: return e.is_holding()), "setup: it keeps away")
	assert_true(e.wariness.is_wary(), "setup: as it is wary")
	assert_eq(_hud.countdown.note_label.text, "Holding", "the note")
	assert_eq(_road_tip(), Goals.wary_hint(), "beaten: what the goal row says")
	assert_false(_road_tip().contains("Hold order"), "and nothing of the order")

	_sim.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_frame()
	assert_true(e.is_holding() and not e.wariness.is_wary(), "setup: now on the order")
	assert_eq(_hud.countdown.note_label.text, "Holding", "the same note")
	assert_eq(_road_tip(), HudFrame.holding_tip(), "the order, said once")
	for tip: String in [Goals.wary_hint(), HudFrame.holding_tip()]:
		assert_eq(tip.count("Orders (O)"), 1, "one sentence sends it in: %s" % tip)


# --- R3 ------------------------------------------------------------------------


func test_r3_here_is_said_where_it_is_true() -> void:
	var e: Expedition = _sim.expedition
	_hunting_on(SAFE_STAGE, SAFE_STAGE)
	e.target_depth = SAFE_STAGE + 1
	_hud.advance(STEP)
	assert_eq(_hud.countdown.note_label.text, "Stable", "setup: on the safe stage")
	assert_eq(
		_road_tip(), "This stage is safe: a wipe comes back here.", "the stage a wipe comes to"
	)

	_hunting_on(SAFE_STAGE - 3, SAFE_STAGE)
	e.target_depth = SAFE_STAGE + 1
	_hud.advance(STEP)
	assert_eq(_hud.countdown.note_label.text, "Stable", "setup: stable all the same")
	var said: String = _road_tip()
	assert_true(_lose_next_fight(), "setup: a wipe")
	assert_eq(_hud.countdown.note_label.text, "", "no note while reviving")
	assert_false(_hud.countdown.visible, "as on a journey")
	assert_eq(_hud.stable_text(), "", "nor any road to stable")
	assert_true(_reaches(Expedition.State.TRAVELLING), "setup: it revives")
	assert_eq(said, "A wipe comes back to stage %d." % e.depth, "the stage it was put on")
	assert_eq(e.depth, SAFE_STAGE, "which is the safe one")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_goal_does_not_count_down_a_push_that_is_not_coming() -> void:
	var e: Expedition = _sim.expedition
	_hunting_on(SAFE_STAGE, SAFE_STAGE)
	_sim.set_auto_push(true)
	_hud.advance(STEP)
	_hud.advance(Goals.CELEBRATE_SECONDS)  # the stages the setup reached
	_hud.advance(STEP)
	assert_string_starts_with(_reach_row().detail_label.text, "in ", "setup: it counts")
	assert_true(_lose_next_fight(), "setup: a wipe")
	while e.state == Expedition.State.REVIVING and _is_not_counting("reviving"):
		_frame()
	assert_true(_reaches(Expedition.State.TRAVELLING), "setup: it revives")
	assert_string_starts_with(_reach_row().detail_label.text, "in ", "it counts again")

	# Down with its target further on: no push is coming then either.
	_sim.set_target_depth(SAFE_STAGE + 1)
	_frame()
	assert_eq(_reach_row().detail_label.text, "on the way", "setup: heading on")
	assert_true(_lose_next_fight(), "setup: another wipe")
	assert_true(_is_not_counting("down with a target further on"), "nor then")
	assert_true(_reaches(Expedition.State.TRAVELLING), "setup: it revives")

	_set_out()
	var ticks: int = 0
	while e.state == Expedition.State.JOURNEYING and _is_not_counting("on a journey"):
		_frame()
		ticks += 1
	assert_gt(ticks, 50, "setup: a whole journey")
	assert_eq(_reach_row().sentence_label.text, "Reach The Claypits 2", "arrived")
	assert_string_starts_with(_reach_row().detail_label.text, "in ", "and counting there")


# --- R5 ------------------------------------------------------------------------


## What the plate shows is what the words would be if made now.
func _assert_up_to_date(what: String) -> bool:
	var status: String = _hud._status
	var road: String = _hud.countdown.note_label.text
	if not _hud.countdown.next_text.is_empty():
		road = "%s, %s" % [road, _hud.countdown.next_text]
	var right: bool = status == _hud.status_text() and road == _hud.stable_text()
	right = right and _hud.countdown.reason == HudFrame.road_reason(_sim.expedition)
	if road.contains(COUNTS):
		right = right and is_equal_approx(_hud.countdown.progress(), _hud.stable_progress())
	if not right:
		fail_test(
			(
				"%s, tick %d: shows '%s' and '%s' for '%s' and '%s'"
				% [what, _sim.tick, status, road, _hud.status_text(), _hud.stable_text()]
			)
		)
	return right


## Plays [param ticks] ticks, a frame each, until the words shown are not up to date; notes each
## state met in [param met].
func _follow(ticks: int, what: String, met: Dictionary[Expedition.State, bool]) -> void:
	for i: int in ticks:
		_sim.step()
		_hud.advance(STEP)
		met[_sim.expedition.state] = true
		if not _assert_up_to_date(what):
			return


func test_r5_the_places_words_are_made_when_they_change() -> void:
	var worded: int = _hud.worded
	var owed: float = 0.0
	for i: int in PLAYED_FRAMES:
		owed += STEP * GamePace.TICKS_A_SECOND
		while owed >= 1.0:
			owed -= 1.0
			_sim.step()
		_hud.advance(STEP)
		if not _assert_up_to_date("frame %d" % i):
			break
	var made: int = _hud.worded - worded
	assert_between(made, 1, MOST_WORDED, "words made in %d frames" % PLAYED_FRAMES)


func test_r5_nothing_on_screen_changes_by_it() -> void:
	var met: Dictionary[Expedition.State, bool] = {}
	# Weak enough to be hurt, rest and fall, on stages with quests and a guardian.
	_make_hud(Simulation.new(SEED))
	set_party_level(_sim, 4)
	_hunting_on(3, 3)
	_sim.set_auto_push(true)
	_follow(4000, "a weak party", met)
	assert_true(_guardian_wipe(GUARDIAN_STAGE), "setup: beaten by the guardian")
	_sim.set_target_depth(GUARDIAN_STAGE + 1)
	_follow(1500, "a wary party", met)
	_sim.expedition.travel.open[AWAY] = true
	_sim.set_destination(AWAY, 1)
	_follow(1000, "a journey", met)
	for state: String in Expedition.State:
		var which: Expedition.State = Expedition.State[state]
		assert_true(met.has(which), "the run meets %s" % state)


# --- R6 ------------------------------------------------------------------------


func test_r6_nothing_nothing_reads() -> void:
	var names: Array[String] = []
	for property: Dictionary in _hud.frames[0].get_property_list():
		names.append(property["name"])
	assert_true(names.has("recovery"), "the frame's own properties are listed")
	assert_false(names.has("gold"), "no gold nothing reads")
	var script: GDScript = HeroWindows
	for method: Dictionary in script.get_script_method_list():
		if method["name"] == "frame_tip":
			var taken: Array = method["args"]
			assert_eq(taken.size(), 1, "frame_tip takes the statuses alone")
			return
	fail_test("HeroWindows has no frame_tip")
