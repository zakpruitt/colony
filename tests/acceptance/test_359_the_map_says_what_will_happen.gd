extends MainFixture
## Acceptance tests for specs/359-the-map-says-what-will-happen/spec.md, one per requirement:
## what the map, the stage list and the place plate say of a journey is what the journey does.
##
## The main scene runs with its processing off (MainFixture); the party is put in a fight, on a
## quest or down by playing it there.

const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const COLOSSUS_STAGE: int = 5
const STRONG: int = 60
const TARGET: int = 6
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]

# --- Helpers -------------------------------------------------------------------


## A main scene with the Claypits open, the party at [param level] in Mossy Hollow, auto-push off.
func _with_claypits(level: int, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	main.simulation.set_auto_push(false)
	set_party_level(main.simulation, level)
	main.simulation.expedition.travel.open[CLAYPITS] = true
	_frame(main, 0)
	return main


## The map open with [param area]'s stage [param stage] chosen.
func _choosing(main: Main, area: StringName, stage: int) -> AreaMapWindow:
	var map: AreaMapWindow = main.hud.area_map
	map.open()
	map.choose(area)
	map.step_stage(stage - map.stage_shown())
	_frame(main, 0)
	assert_eq(map.stage_shown(), stage, "setup: stage %d of %s" % [stage, area])
	return map


## Plays [param main] a tick a frame until [param done].
func _play_on_until(main: Main, done: Callable) -> void:
	for i: int in LIMIT_TICKS:
		if done.call():
			return
		_frame(main)
	fail_test("never came to it")


func _claypits_tag(main: Main) -> String:
	main.hud.area_map.open()
	_frame(main, 0)
	return main.hud.area_map.row(CLAYPITS).tag_label.text


## How many of the journal's lines end with [param sentence].
func _times_told(main: Main, sentence: String) -> int:
	var count: int = 0
	for line: String in main.hud.journal.lines():
		count += int(line.ends_with(sentence))
	return count


## The stages the list marks as the target, among those it can show.
func _marked(main: Main) -> Array[int]:
	var found: Array[int] = []
	for stage: int in range(1, 20):
		if main.hud.ladder.marks(stage).has(&"target"):
			found.append(stage)
	return found


## The number on the list's row of [param stage] is bold, as the party's and the target's are.
func _row_is_bold(main: Main, stage: int) -> bool:
	for child: Node in main.hud.ladder.get_node("Rungs").get_children():
		var label: Label = child as Label
		if label != null and label.text == str(stage):
			return label.get_theme_font(&"font") == UiText.font(true)
	fail_test("stage %d is not on the list" % stage)
	return false


# --- R1 ------------------------------------------------------------------------


func test_r1_a_guardians_stage_is_judged_by_its_guardian_on_the_map() -> void:
	var main: Main = _with_claypits(10)
	var travel: AreaTravel = main.simulation.expedition.travel
	travel.stages[CLAYPITS] = Vector2i(1, 6)
	var map: AreaMapWindow = _choosing(main, CLAYPITS, COLOSSUS_STAGE)
	var words: Dictionary[int, String] = {10: "Dangerous", 20: "Dangerous", 21: "Within reach"}
	for level: int in words:
		set_party_level(main.simulation, level)
		_frame(main, 0)
		assert_eq(map.risk_label.text, words[level], "level %d" % level)
		var tip: String = "The Clay Colossus on stage 5 is level 22; the heroes are level %d"
		assert_eq(map.tip.text_for(map.risk_label), tip % level + " at the lowest.", "its tip")
	# The stages beside it go by their own levels, and so does its own once the Colossus is beaten.
	set_party_level(main.simulation, 10)
	map.step_stage(1)
	assert_eq(map.risk_label.text, "Within reach", "stage 6 is level 11")
	assert_string_starts_with(map.tip.text_for(map.risk_label), "Stage 6 is level 11;")
	map.step_stage(-1)
	assert_eq(map.risk_label.text, "Dangerous", "the Colossus stands")
	travel.note_beaten(CLAYPITS, COLOSSUS_STAGE)
	_frame(main, 0)
	for level: int in words:
		set_party_level(main.simulation, level)
		_frame(main, 0)
		assert_eq(map.risk_label.text, "Within reach", "beaten, level %d" % level)
	assert_string_starts_with(map.tip.text_for(map.risk_label), "Stage 5 is level 10;")


func test_r1_and_on_the_stage_list() -> void:
	var main: Main = _with_claypits(10)
	var e: Expedition = main.simulation.expedition
	main.simulation.set_destination(CLAYPITS, 1)
	_play_on_until(main, func() -> bool: return e.place == CLAYPITS)
	assert_eq(e.last_stable_depth, 1, "setup: safe at stage 1")
	var words: Dictionary[int, String] = {
		10: "Dangerous: heroes are level 10",
		20: "Dangerous: heroes are level 20",
		21: "Within reach",
	}
	for level: int in words:
		set_party_level(main.simulation, level)
		_frame(main, 0)
		var said: String = main.hud.ladder.hover_text(COLOSSUS_STAGE)
		assert_string_contains(said, "Clay Colossus")
		assert_string_ends_with(said, words[level], "level %d" % level)
		assert_eq(
			main.hud.area_map.risk(CLAYPITS, COLOSSUS_STAGE),
			main.hud.ladder.risk(COLOSSUS_STAGE),
			"level %d: the map agrees" % level
		)
	set_party_level(main.simulation, 10)
	assert_eq(main.hud.ladder.risk(4), DepthLadder.Risk.REACHABLE, "stage 4 by its own level")
	e.travel.note_beaten(CLAYPITS, COLOSSUS_STAGE)
	for level: int in words:
		set_party_level(main.simulation, level)
		_frame(main, 0)
		assert_string_ends_with(main.hud.ladder.hover_text(COLOSSUS_STAGE), "Within reach")
	# The next guardian of the area is not beaten by it.
	assert_eq(main.hud.ladder.risk(10), DepthLadder.Risk.DANGEROUS, "stage 10's stands, level 27")


func test_r1_never_easier_than_the_stages_own_level() -> void:
	var main: Main = _with_claypits(Hero.LEVEL_CAP)
	var past: int = Hero.LEVEL_CAP + 5
	main.simulation.expedition.last_stable_depth = 1
	main.simulation.expedition.deepest_depth = past
	assert_eq(main.hud.ladder.risk(past - 1), DepthLadder.Risk.DANGEROUS, "the stage before it")
	assert_eq(main.hud.ladder.risk(past), DepthLadder.Risk.DANGEROUS, "the guardian's too")
	var map: AreaMapWindow = _choosing(main, MOSSY, past)
	assert_eq(map.risk_label.text, "Dangerous", "and on the map")
	var tip: String = "The Slime King on stage 105 is level 105; the heroes are level 100"
	assert_eq(map.tip.text_for(map.risk_label), tip + " at the lowest.", "the level judged by")


# --- R2 ------------------------------------------------------------------------


func test_r2_go_says_where_the_party_arrives() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	e.travel.stages[CLAYPITS] = Vector2i(3, 6)
	var map: AreaMapWindow = _choosing(main, CLAYPITS, 3)
	var seconds: int = AreaMapRow.journey_seconds()
	var plain: String = "Send the party to The Claypits %d: %d seconds on the way."
	assert_eq(map.tip.text_for(map.go_button), plain % [3, seconds], "at the safe stage")
	map.step_stage(-1)
	assert_eq(map.tip.text_for(map.go_button), plain % [2, seconds], "short of it")
	map.step_stage(3)
	assert_eq(
		map.tip.text_for(map.go_button),
		(
			(
				"Send the party to The Claypits: %d seconds on the way. It arrives at stage 3, "
				+ "its safe stage there, and heads for stage 5."
			)
			% seconds
		),
		"past it"
	)
	map.go()
	_play_on_until(main, func() -> bool: return e.place == CLAYPITS)
	assert_eq(Vector2i(e.depth, e.target_depth), Vector2i(3, 5), "and it does")
	_choosing(main, CLAYPITS, 5)
	assert_eq(map.tip.text_for(map.go_button), "Set the party's target to The Claypits 5.", "here")


# --- R3 ------------------------------------------------------------------------


## Sends [param main]'s party to the Claypits while it is busy: the simulation holds the journey
## past its next step, the row says Leaving [param wait] and the ticker the same, once; then plays
## till the party has left.
func _check_waiting(main: Main, wait: String) -> void:
	var e: Expedition = main.simulation.expedition
	var line: String = "Leaving for The Claypits " + wait
	assert_eq(_claypits_tag(main), AreaMapRow.TRAVEL, "%s: nothing asked yet" % wait)
	for i: int in 2:
		_choosing(main, CLAYPITS, 1).go()
		assert_eq(_times_told(main, line), 1, "%s: told once, Go %d" % [wait, i + 1])
	assert_eq(main.hud.journal.ticker_text(), line, "in the ticker")
	_frame(main)
	assert_ne(e.state, Expedition.State.JOURNEYING, "%s: not left on the next step" % wait)
	assert_eq(e.travel.pending_area, CLAYPITS, "%s: still asked for" % wait)
	assert_eq(_claypits_tag(main), "Leaving " + wait, "the row says so")
	main.simulation.cancel_destination()
	assert_eq(_claypits_tag(main), AreaMapRow.TRAVEL, "%s: called off" % wait)
	# A dangerous choice: one line for both.
	set_party_level(main.simulation, 10)
	main.simulation.expedition.travel.stages[CLAYPITS] = Vector2i(1, 5)
	var before: int = main.hud.journal.lines().size()
	_choosing(main, CLAYPITS, COLOSSUS_STAGE).go()
	var both: String = "Leaving for The Claypits 5 %s: dangerous for level 10 heroes" % wait
	assert_eq(main.hud.journal.ticker_text(), both, "%s: and dangerous" % wait)
	assert_eq(main.hud.journal.lines().size(), before + 1, "%s: in one line" % wait)
	set_party_level(main.simulation, STRONG)
	_play_on_until(main, func() -> bool: return e.state == Expedition.State.JOURNEYING)
	assert_string_starts_with(_claypits_tag(main), "On the way", "%s: it has left" % wait)
	assert_eq(main.hud.area_map.row(MOSSY).tag_label.text, AreaMapRow.TRAVEL, "Travel, back")


func test_r3_a_journey_waits_for_a_fight() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	_play_on_until(main, func() -> bool: return e.state == Expedition.State.FIGHTING)
	_check_waiting(main, "after this fight")


func test_r3_a_journey_waits_for_a_quest() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	_play_on_until(main, func() -> bool: return e.work.quest() != &"")
	assert_eq(e.state, Expedition.State.WORKING, "setup: at work")
	_check_waiting(main, "after this quest")


func test_r3_a_journey_waits_on_the_way_to_a_quest() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	_play_on_until(main, func() -> bool: return e.work.found().y >= 0)
	assert_eq(e.work.quest(), &"", "setup: not at work yet")
	_check_waiting(main, "after this quest")


func test_r3_a_journey_waits_for_a_gate() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	_play_on_until(
		main, func() -> bool: return e.state == Expedition.State.WORKING and e.work.quest() == &""
	)
	assert_gte(e.side_path, 0, "setup: at a side path's gate")
	_check_waiting(main, "after this gate")


func test_r3_a_journey_waits_for_the_party_to_stand() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	_play_on_until(main, func() -> bool: return e.battle != null)
	for fighter: Combatant in e.battle.heroes:
		fighter.health = 0
	_play_on_until(main, func() -> bool: return e.state == Expedition.State.REVIVING)
	_check_waiting(main, "when the party stands")


func test_r3_a_free_party_leaves_on_the_next_step_and_says_nothing() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	assert_eq(e.state, Expedition.State.TRAVELLING, "setup: free")
	_choosing(main, CLAYPITS, 1).go()
	assert_eq(main.hud.journal.ticker_text(), "", "no line")
	assert_eq(_claypits_tag(main), AreaMapRow.TRAVEL, "no word on the row")
	_frame(main)
	assert_eq(e.state, Expedition.State.JOURNEYING, "gone")


## A wait the map has no words for: a won fight ends after its step has taken the commands, so a
## journey is held one step more with the party already free.
func test_r3_a_wait_without_words_is_still_told() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	_play_on_until(main, func() -> bool: return e.state == Expedition.State.FIGHTING)
	_choosing(main, CLAYPITS, 1).go()
	_play_on_until(main, func() -> bool: return e.state != Expedition.State.FIGHTING)
	assert_eq(e.travel.pending_area, CLAYPITS, "setup: won, and still asked for")
	assert_eq(_claypits_tag(main), "Leaving soon")
	_frame(main)
	assert_eq(e.state, Expedition.State.JOURNEYING, "gone on the next step")


func test_r3_the_longest_tag_fits_its_row() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _with_claypits(STRONG, room)
		main.simulation.expedition.state = Expedition.State.REVIVING
		main.simulation.set_destination(CLAYPITS, 1)
		_frame(main, 0)
		main.simulation._tick += 1
		assert_eq(_claypits_tag(main), "Leaving when the party stands", "setup")
		await _frames()
		var row: AreaMapRow = main.hud.area_map.row(CLAYPITS)
		var said: Rect2 = _ink_rect(row.tag_label)
		assert_true(row.get_global_rect().encloses(said), "%s: inside the row" % room)
		var gap: float = said.position.x - _ink_rect(row.name_label).end.x
		assert_gt(gap, 11.0, "%s: clear of the name, with room for the arrow" % room)
		var window: UiWindow = main.ui.windows.window(AreaMapWindow.ID)
		assert_true(Rect2(Vector2.ZERO, room).encloses(window.get_rect()), "%s: whole" % room)


# --- R4 ------------------------------------------------------------------------


func test_r4_the_map_opens_with_nothing_chosen() -> void:
	var main: Main = _with_claypits(STRONG)
	main.simulation.expedition.travel.stages[CLAYPITS] = Vector2i(2, 4)
	for eases: bool in [false, true]:  # shut at once, and opened again while it still eases shut
		UiWindow.eases = eases
		var map: AreaMapWindow = _choosing(main, CLAYPITS, 3)
		assert_true(map.row(CLAYPITS).chosen, "setup: its row chosen")
		map.close()
		_frame(main, 0)
		map.open()
		_frame(main, 0)
		assert_true(map.is_open(), "setup: open again")
		assert_eq(map.chosen(), &"", "no area")
		assert_eq(map.stage_shown(), 0, "no stage")
		assert_false(map.row(CLAYPITS).chosen, "its row at rest")
		assert_true(map.choose_label.visible, "the hint")
		assert_true(map.go_button.disabled, "Go is off")
		assert_eq(map.go_button.text, "Go", "and names no place")
		map.close()
	UiWindow.eases = false


# --- R5 ------------------------------------------------------------------------


func test_r5_no_target_on_the_area_being_left() -> void:
	var main: Main = _with_claypits(STRONG)
	var e: Expedition = main.simulation.expedition
	main.simulation.set_target_depth(TARGET)
	_frame(main)
	assert_eq(_marked(main), [TARGET] as Array[int], "setup: marked before it leaves")
	assert_true(_row_is_bold(main, TARGET), "setup: its number bold")
	var panel: PlacePanel = main.hud.place_panel
	assert_eq(panel.target_label.text, str(TARGET), "setup: and on the plate")
	main.simulation.set_destination(CLAYPITS, TARGET)
	_play_on_until(main, func() -> bool: return e.state == Expedition.State.JOURNEYING)
	var before: Vector2 = panel.minus_button.position
	# What the way there showed: each different sight once.
	var seen: Dictionary[Array, bool] = {}
	while e.state == Expedition.State.JOURNEYING:
		if e.wanted_target != 7:
			main.simulation.set_target_depth(7)
		_frame(main, 0)
		var at: Vector2 = panel.minus_button.position
		seen[[_marked(main), _row_is_bold(main, TARGET), panel.target_label.text, at]] = true
		_frame(main)
	assert_eq(seen.keys(), [[[], false, "", before]], "no mark, none bold, no number, - in place")
	assert_eq(e.place, CLAYPITS, "arrived")
	assert_eq(e.target_depth, 7, "with the number asked for")
	assert_eq(_marked(main), [7] as Array[int], "marked again")
	assert_true(_row_is_bold(main, 7), "bold")
	assert_eq(panel.target_label.text, "7", "and on the plate")


func test_r5_a_plate_made_on_a_journey_keeps_the_numbers_place() -> void:
	var panel := PlacePanel.new()
	add_child_autofree(panel)
	panel.show_place("Mossy Hollow", 3, UiColours.BONE, 0.0, 3, 0, true, "", UiColours.BONE)
	assert_eq(panel.target_label.text, "", "setup: no number yet")
	var gap: float = panel.plus_button.position.x
	gap -= panel.minus_button.position.x + panel.minus_button.size.x
	assert_eq(gap, FrameInk.of("0", true), "a digit's room between - and +")


# --- R6 ------------------------------------------------------------------------


func test_r6_mastery_says_what_it_gives() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _with_claypits(STRONG, room)
		main.hud.area_map.open()
		_frame(main, 0)
		await _frames()
		var row: AreaMapRow = main.hud.area_map.row(CLAYPITS)
		assert_eq(row.mastery_label.text, "Mastery 0: next +4% found", "%s" % room)
		assert_lte(
			WindowText.ink(row.mastery_label), float(AreaMapRow.MASTERY_WIDE), "as wide as its bar"
		)
		assert_true(row.get_global_rect().encloses(_ink_rect(row.mastery_label)), "in its row")
