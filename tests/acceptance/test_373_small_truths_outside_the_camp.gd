extends HudFixture
## Acceptance tests for specs/373-small-truths-outside-the-camp/spec.md, one per requirement. R7 is
## the wiki's, and R8 is the older specs' tests.

const SEED: int = 373
const KING_STAGE: int = 5
const LATER_STAGE: int = 10
const WEAK_LEVEL: int = 6
const STATUS_SENTENCE: String = "What the party is doing right now, and why."
const HOLDING: String = "Holding"
const GO_IN: String = "Orders (O) to go in"
const SETTINGS: StringName = &"settings"
## The key [AwayReport] no longer has.
const DROPPED: StringName = &"most_needed_microskill"


func after_each() -> void:
	super()
	_sim = null
	_world = null
	_fx = null
	_hud = null
	_ui = null


# --- Helpers -------------------------------------------------------------------


## A HUD over a new game whose heroes are of [constant WEAK_LEVEL], in the UI's smallest room.
func _hud_in_the_small_room() -> void:
	_step_limit = LIMIT_TICKS_5_MIN
	var sim := Simulation.new(SEED)
	set_party_level(sim, WEAK_LEVEL)
	_make_hud(sim, true, UiRoot.MIN_ROOM, true)


## The party on [param stage], its target and safe, with auto-push counting.
func _counting_on(stage: int) -> void:
	_hunting_on(stage, stage)
	_sim.set_auto_push(true)
	_frame()


func _road_tip() -> String:
	return _hud.frame_tip.text_for(_hud.countdown)


## The road to stable as painted: the note and what comes next.
func _reads_holding(what: String) -> void:
	var e: Expedition = _sim.expedition
	assert_eq(e.depth, e.target_depth, "%s: setup: on its target" % what)
	assert_false(e.is_holding(), "%s: setup: the target has not risen" % what)
	assert_gt(e.seconds_to_push(), 0.0, "%s: setup: the push is counted" % what)
	assert_eq(_hud.countdown.note_label.text, HOLDING, "%s: the note" % what)
	assert_eq(_hud.countdown.next_text, GO_IN, "%s: what comes next" % what)
	assert_eq(_hud.stable_text(), "%s, %s" % [HOLDING, GO_IN], "%s: in one line" % what)
	assert_false(_hud.countdown.time_label.visible, "%s: no time" % what)
	assert_false(_hud.countdown.bar.visible, "%s: no bar filling" % what)


## Presses and releases [param keycode] with the modifier [param held] names down.
func _press_with(held: String, keycode: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		event.ctrl_pressed = held == "Ctrl"
		event.alt_pressed = held == "Alt"
		event.meta_pressed = held == "Meta"
		event.pressed = pressed
		get_viewport().push_input(event)


## Opens window [param id] with its top left corner at [param at].
func _open_at(id: StringName, at: Vector2) -> UiWindow:
	_ui.windows.open_window(id)
	await get_tree().process_frame
	var opened: UiWindow = _ui.windows.window(id)
	opened.place_at(at, Vector2(UiRoot.MIN_ROOM))
	return opened


## Clicks the goal to reach a stage, and says which stage.
func _click_reach() -> int:
	for i: int in _hud.goals.count():
		var goal: Goals.Goal = _hud.goals.goal_at(i)
		if goal.kind == Goals.Kind.DEPTH:
			await _click(_hud.goals_view.rows[i])
			return goal.target
	fail_test("no Reach goal: %s" % [_hud.goals.lines()])
	return 0


func _over_the_list(shown: UiWindow) -> bool:
	return shown.get_global_rect().intersects(_ladder().get_global_rect())


## The journal's line for the guardian of [param stage] once its goal, seen first, is reached.
func _journal_line_for(stage: int) -> String:
	_hunting_on(stage, stage - 1)
	_frame()
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)
	_frame()
	assert_eq(_hud.goals.goal_at(0).kind, Goals.Kind.GUARDIAN, "setup: its goal shows")
	assert_eq(_hud.goals.goal_at(0).target, stage, "setup: stage %d's" % stage)
	_sim.expedition.deepest_depth = stage + 1
	_frame()
	for i: int in _hud.journal.count():
		if _hud.journal.sentence_of(i).begins_with("Goal: beat"):
			return _hud.journal.sentence_of(i)
	return ""


# --- R1 ------------------------------------------------------------------------


func test_r1_wary_of_the_guardian_nothing_counts() -> void:
	_hud_in_the_small_room()
	var e: Expedition = _sim.expedition
	assert_true(_guardian_wipe(KING_STAGE), "setup: the guardian beats the party")
	assert_true(_until_standing(), "setup: on its feet")
	_counting_on(KING_STAGE)
	assert_true(e.wariness.is_wary(), "setup: wary of it")
	_reads_holding("wary")
	assert_eq(_road_tip(), Goals.wary_hint(), "and why, as once the target has risen")

	# The guardian order given ends the wariness, and the count is back.
	_sim.set_guardian_order(Expedition.GuardianOrder.CHALLENGE)
	_frame()
	assert_false(e.wariness.is_wary(), "setup: sent in")
	assert_string_starts_with(_hud.countdown.note_label.text, "Further in ", "it counts again")
	assert_eq(_hud.countdown.next_text, "then stage %d" % (KING_STAGE + 1))


func test_r1_under_the_hold_order_nothing_counts() -> void:
	_hud_in_the_small_room()
	_sim.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_counting_on(KING_STAGE)
	assert_false(_sim.expedition.wariness.is_wary(), "setup: on the order alone")
	_reads_holding("the order")
	assert_eq(_road_tip(), HudFrame.holding_tip(), "and why")


func test_r1_with_no_guardian_kept_from_it_counts() -> void:
	_hud_in_the_small_room()
	_sim.set_guardian_order(Expedition.GuardianOrder.HOLD)
	_counting_on(KING_STAGE - 1)
	var left: float = GamePace.real(_sim.expedition.seconds_to_push())
	var note: String = "Further in %s" % UiFormat.clock(left)
	assert_eq(_hud.countdown.note_label.text, note, "no guardian on the stage")
	assert_eq(_hud.countdown.next_text, "then stage %d" % KING_STAGE, "what comes next")
	assert_true(_hud.countdown.bar.visible, "with its bar")


# --- R2 ------------------------------------------------------------------------


func test_r2_a_cut_status_line_is_whole_in_its_tooltip() -> void:
	_hud_in_the_small_room()
	var place: PlacePanel = _hud.place_panel
	var whole: String = "Working: grand Locked Chest"
	for wide: bool in [false, true]:
		# The same words, with a note's room beside them and with none.
		var note: float = 0.0 if wide else PlacePanel.MAX_WIDTH / 2.0
		place.show_place(
			"Mossy Hollow", 35, UiColours.BONE, 0.0, 3, 4, true, whole, UiColours.BONE, note
		)
		var said: String = _hud.frame_tip.text_for(place.status_label)
		if wide:
			assert_eq(place.status_label.text, whole, "setup: whole")
			assert_eq(said, STATUS_SENTENCE, "whole: today's sentence alone")
		else:
			assert_true(place.status_label.text.ends_with(PlacePanel.CUT), "setup: cut")
			assert_string_starts_with(said, whole, "cut: the whole line first")
			assert_string_ends_with(said, STATUS_SENTENCE, "then today's sentence")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_reach_goals_click_shows_the_stage_list() -> void:
	_hud_in_the_small_room()
	_hunting_on(2, 2)
	_frame()
	_hud.advance(Goals.CELEBRATE_SECONDS + 0.1)  # stage 2's own goal, reached, does nothing
	_frame()
	var list: Rect2 = _ladder().get_global_rect()
	var over: Vector2 = list.position - Vector2(60, 0)
	for ids: Array in [[AreaMapWindow.ID], [ShopWindow.ID], [AreaMapWindow.ID, ShopWindow.ID]]:
		_hud.advance(StageList.FLASH_SECONDS + 1.0)
		for id: StringName in ids:
			var opened: UiWindow = await _open_at(id, over)
			assert_true(opened.is_open() and _over_the_list(opened), "setup: %s over it" % id)
		var stage: int = await _click_reach()
		for id: StringName in ids:
			assert_false(_ui.windows.is_open(id), "%s: closed" % [ids])
		assert_true(_ladder().is_flashing(stage), "%s: the rung flashes" % [ids])

	# One clear of the list stays, beside one that goes.
	_hud.advance(StageList.FLASH_SECONDS + 1.0)
	var clear: UiWindow = await _open_at(UiRoot.JOURNAL, Vector2(300, 260))
	assert_false(_over_the_list(clear), "setup: clear of the list")
	await _open_at(AreaMapWindow.ID, over)
	var asked: int = await _click_reach()
	assert_true(clear.is_open(), "the journal stays")
	assert_false(_ui.windows.is_open(AreaMapWindow.ID), "the map goes")
	assert_true(_ladder().is_flashing(asked), "and the rung flashes")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_key_with_ctrl_alt_or_meta_is_not_the_games() -> void:
	_hud_in_the_small_room()
	for held: String in ["Ctrl", "Alt", "Meta"]:
		_press_with(held, KEY_S)
		assert_false(_ui.windows.is_open(SETTINGS), "%s+S opens nothing" % held)
		_press_with(held, KEY_J)
		assert_false(_ui.windows.is_open(UiRoot.JOURNAL), "%s+J opens nothing" % held)
		_press_with(held, KEY_L)
		_press_with(held, KEY_G)
		_hud.advance(STEP)
		assert_true(_ladder().is_shown(), "%s+L hides nothing" % held)
		assert_true(_hud.goals.is_shown(), "%s+G hides nothing" % held)
	press(KEY_S)
	assert_true(_ui.windows.is_open(SETTINGS), "a plain S opens Settings")
	_press_with("Ctrl", KEY_ESCAPE)
	assert_true(_ui.windows.is_open(SETTINGS), "Ctrl+Esc closes nothing")
	press(KEY_ESCAPE)
	assert_false(_ui.windows.is_open(SETTINGS), "Esc does")

	press(KEY_TAB)
	assert_not_null(_ui.windows.front() as HeroWindow, "Tab opens a hero's window")
	press(KEY_TAB, true)
	assert_null(_ui.windows.front(), "Shift+Tab closes it")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_journal_says_which_guardian() -> void:
	_hud_in_the_small_room()
	assert_eq(_journal_line_for(KING_STAGE), "Goal: beat the Slime King", "the area's first")
	assert_eq(
		_journal_line_for(LATER_STAGE), "Goal: beat the Slime King on stage 10", "a later one"
	)


# --- R6 ------------------------------------------------------------------------


func test_r6_nothing_is_worked_out_for_nobody() -> void:
	var fields: Array[String] = []
	for property: Dictionary in AwayReport.new().get_property_list():
		fields.append(str(property["name"]))
	assert_has(fields, "quests_missed", "setup: the report's fields")
	assert_does_not_have(fields, String(DROPPED), "the skill most missed is not one")

	# A save and its line for a time away, with the field beside them.
	var line: Dictionary = {"time": "9:03", "words": "Away 3h 12m: 2 levels", "tone": "bone"}
	var data: Dictionary = Simulation.new(SEED).to_save()
	data[Main.JOURNAL_KEY] = [line]
	data[String(DROPPED)] = "trapspotter"
	var path: String = save_path()
	assert_true(SaveStore.new(path).write(data), "setup: written")
	var main: Main = make_main()
	main.save_store = SaveStore.new(path)
	main.away_seconds_override = 0.0
	add_child_autofree(main)
	main.driver.set_process(false)
	assert_eq(main.simulation.labyrinth.seed_value, SEED, "the saved game loads")
	assert_eq(main.hud.journal.sentence_of(0), "Away 3h 12m: 2 levels", "with its line")
