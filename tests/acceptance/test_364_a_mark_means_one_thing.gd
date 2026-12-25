extends "res://tests/acceptance/hero_windows_test_base.gd"
## Acceptance tests for specs/364-a-mark-means-one-thing/spec.md: a hero's tag counts points to
## spend, a missing skill is said only when somebody could take it up, the place panel has no
## count, and a level the whole party gains is one line of the journal.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const HEROES_LINE: String = "A gold tag on a hero's frame counts points to spend: click the hero."
## A level past every class's skill, and the last that pays a talent point.
const GROWN: int = 5
const LAST_PAYING: int = 24

# --- Helpers -------------------------------------------------------------------


## Gives each of [param heroes] the XP to reach [param level], as one reward would, and plays a
## frame of one tick, which tells of it.
func _earn(main: Main, heroes: Array[Hero], level: int) -> void:
	for hero: Hero in heroes:
		main.simulation.expedition.bench.give(hero, Hero.xp_for_level(level) - hero.xp)
	_frame(main)


## The journal's sentences written since it had [param before], oldest first.
static func _written(main: Main, before: int) -> Array[String]:
	var said: Array[String] = []
	for i: int in range(main.hud.journal.fresh - before - 1, -1, -1):
		said.append(main.hud.journal.sentence_of(i))
	return said


## The kind of gate [param skill] opens.
static func _gate_of(skill: StringName) -> StringName:
	for id: StringName in Content.gate_ids():
		if Content.gate(id).microskill == skill:
			return id
	return &""


## The lines a hero going from the level under [param level] to it writes by itself.
static func _alone(hero: Hero, level: int) -> Array[String]:
	var who: String = hero.def().display_name
	return ["%s reached level %d" % [who, level], "The %s has a talent point to spend" % who]


# --- R1 ------------------------------------------------------------------------


func test_r1_the_tag_counts_points_to_spend() -> void:
	var main: Main = _main(ROOM_LARGE)
	var rogue: Hero = _hero(main, &"rogue")
	var frame: HeroFrameView = _frame_of(main, rogue)
	_frame(main, 0)
	assert_false(frame.marker.visible, "setup: nothing to spend")

	# A skill just learned, and its level's point still to spend: the point alone.
	_earn(main, [rogue], 2)
	assert_eq(rogue.microskills().size(), 1, "setup: a skill learned")
	assert_eq(HeroWindow.unspent(rogue), 1, "setup: a point")
	assert_true(frame.marker.is_visible_in_tree(), "a point to spend")
	assert_eq(frame.marker.count, 1, "the point, not the skill")

	# The point spent, the skill not looked at: no tag.
	rogue.set_talents(AbilityTree.open(rogue.def(), rogue.talents()).slice(0, 1))
	assert_eq(HeroWindow.unspent(rogue), 0, "setup: spent")
	_frame(main, 0)
	assert_false(frame.marker.visible, "nothing to spend, no tag")

	# Nor for a rank reached in work it led.
	var lockpicker: int = Content.microskill_ids().find(&"lockpicker")
	var ranked := SimEvent.new(
		SimEvent.Kind.SKILL_RANKED, main.simulation.tick, rogue.id, lockpicker, 2
	)
	main.world.sim_event.emit(ranked)
	_frame(main, 0)
	assert_false(frame.marker.visible, "a rank is no point")
	assert_has(_written(main, 0), "Lockpicker reached Apprentice", "the journal tells it")
	assert_has(_written(main, 0), "Rogue learned Lockpicker", "and the skill")

	# A paragon point counts as a talent point does.
	set_level_keeping_health(rogue, LAST_PAYING + 1)
	_frame(main, 0)
	assert_eq(rogue.paragon.points(), 1, "setup: a paragon point")
	assert_eq(frame.marker.count, HeroWindow.unspent(rogue), "both kinds of point")


func test_r1_help_says_what_the_tag_is() -> void:
	var main: Main = _main(ROOM_SMALL)
	main.ui.windows.open_window(UiRoot.HELP)
	for i: int in 2:
		_frame(main, 0)
		await _frames()
	var window: UiWindow = main.ui.windows.window(UiRoot.HELP)
	var help := window.content as HelpPanel
	var line: Label = help.idea_labels[HelpPanel.TOPICS.find("Heroes")]
	assert_eq(line.text, HEROES_LINE, "its line")
	assert_eq(line.get_line_count(), 1, "on one line")
	assert_lte(float(UiText.width(line.text)), line.size.x, "not cut")
	assert_true(window.get_global_rect().encloses(line.get_global_rect()), "in the window")
	assert_true(
		Rect2(Vector2.ZERO, main.ui.room()).encloses(window.get_global_rect()), "in the room"
	)
	assert_false(help.scroll.get_v_scroll_bar().visible, "with no scroll bar")


func test_r1_a_testing_key_is_left_out_by_its_action() -> void:
	var letters: String = KeyBook.label(&"clock")
	var rows: Array[Array] = KeyBook.ROWS.duplicate()
	rows.append([&"made_up", letters, "Do a made-up thing", "Made-up window"])
	var listed: Array[Array] = KeyBook.help_entries(rows)
	assert_has(listed, [letters, "Made-up window: Do a made-up thing"], "it shares the letters")
	assert_eq(listed.size(), KeyBook.help_entries().size() + 1, "and is the one line more")
	for entry: Array in listed:
		assert_false(str(entry[1]).contains("testing"), "no testing key: %s" % [entry])


# --- R2 ------------------------------------------------------------------------


func test_r2_a_missing_skill_is_said_when_it_can_be_put_right() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var sim: Simulation = main.simulation
		raise_party(sim, GROWN)
		var shown: HeroWindow = _open(main, _hero(main, &"knight"), HeroWindow.Page.HERO)
		_frame(main, 0)
		await _frames()
		var line: Label = shown.skills.nobody_label
		var tall: float = shown.skills.size.y
		assert_eq(line.text, "", "%s: four heroes, four skills: nothing to put right" % room)
		sim.set_skill(_hero(main, &"rogue").id, &"mender")
		_frame(main, 0)
		var said: String = "Nobody carries: Lockpicker, Trapspotter"
		assert_true(line.is_visible_in_tree(), "%s: two heroes on one skill" % room)
		assert_eq(line.text, said, "%s: what the party lacks" % room)
		assert_eq(_colour(line), UiColours.colour(&"gold"), "%s: in gold" % room)
		assert_eq(shown.skills.size.y, tall, "%s: the section no taller" % room)
		sim.set_skill(_hero(main, &"rogue").id, &"trapspotter")
		_frame(main, 0)
		assert_eq(line.text, "", "%s: each their own again" % room)
		main.free()


func test_r2_the_line_and_the_goal_agree() -> void:
	# Two heroes holding a skill neither has learned yet: no goal is offered, so no line.
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	var knight: Hero = _hero(main, &"knight")
	var rogue: Hero = _hero(main, &"rogue")
	sim.set_skill(rogue.id, &"strongarm")
	var shown: HeroWindow = _open(main, knight, HeroWindow.Page.HERO)
	_frame(main, 0)
	assert_eq(shown.skills.nobody_label.text, "", "neither has learned it")
	set_level_keeping_health(rogue, GROWN)
	_frame(main, 0)
	assert_eq(shown.skills.nobody_label.text, "", "one has")
	set_level_keeping_health(knight, GROWN)
	_frame(main, 0)
	assert_eq(
		shown.skills.nobody_label.text, "Nobody carries: Lockpicker, Trapspotter", "both have"
	)


func test_r2_the_away_report_says_it_no_more() -> void:
	var party: Party = Simulation.new(364).party
	var report := AwayReport.new()
	report.seconds = 3600.0
	report.quests_missed = 4
	report.most_needed_microskill = &"trapspotter"
	report.gates_sealed = 2
	report.most_sealed_gate = _gate_of(&"lockpicker")
	var said: Array[String] = []
	for row: AwayStory.Row in AwayStory.rows(report, party):
		said.append(row.text())
	assert_has(said, "Quests missed 4", "the quests missed stay")
	assert_has(said, SidePathWords.passed(Content.gate(report.most_sealed_gate), 2), "and the gate")
	for text: String in said:
		assert_false(text.contains("Most needed"), "no such row: %s" % text)
		assert_false(text.contains("Trapspotter"), "nor the skill's name: %s" % text)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_place_panel_carries_no_count() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var panel: PlacePanel = main.hud.place_panel
		_frame(main, 0)
		var width: float = panel.size.x
		var safe: Vector2 = panel.safe_label.position
		var opened: StringName = Content.area_ids()[1]
		main.simulation.expedition.travel.open[opened] = true
		main.world.sim_event.emit(
			SimEvent.new(SimEvent.Kind.AREA_OPENED, main.simulation.tick, -1, 1, 0)
		)
		_frame(main, 0)
		assert_eq(main.hud.area_map.badge(), 1, "%s: the Map's button is marked" % room)
		for child: Node in panel.get_children():
			assert_false(child is UiBadge, "%s: no count on the panel" % room)
		assert_eq(panel.size.x, width, "%s: as wide as it was" % room)
		assert_eq(panel.safe_label.position, safe, "%s: Safe N where it was" % room)
		_click(main, panel.area_button)
		assert_true(main.hud.area_map.is_open(), "%s: the name still opens the map" % room)
		assert_true(panel.area_button.lit, "%s: and is lit while it is" % room)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_a_level_the_whole_party_gains_is_one_line() -> void:
	var main: Main = _main(ROOM_LARGE)
	var heroes: Array[Hero] = main.simulation.party.heroes
	raise_party(main.simulation, GROWN)
	_frame(main, 0)
	var journal: Journal = main.hud.journal
	var before: int = journal.fresh
	_earn(main, heroes, GROWN + 1)
	var line: String = "The party reached level 6: a talent point each"
	assert_eq(_written(main, before), [line] as Array[String], "one line for the four")
	assert_eq(journal.tone_of(0), &"gold", "a gain")
	assert_eq(journal.ticker_text(), line, "the ticker's too")

	# Two levels in one reward: a line each, in order.
	before = journal.fresh
	_earn(main, heroes, GROWN + 3)
	var two: Array[String] = [
		"The party reached level 7: a talent point each",
		"The party reached level 8: a talent point each"
	]
	assert_eq(_written(main, before), two, "a line a level")

	# A level that pays no talent point promises none.
	raise_party(main.simulation, LAST_PAYING)
	_frame(main, 0)
	before = journal.fresh
	_earn(main, heroes, LAST_PAYING + 1)
	assert_eq(_written(main, before), ["The party reached level 25"] as Array[String], "no point")


func test_r4_a_skill_learned_with_it_is_still_told() -> void:
	var main: Main = _main(ROOM_LARGE)
	var before: int = main.hud.journal.fresh
	_earn(main, main.simulation.party.heroes, 2)
	var said: Array[String] = _written(main, before)
	assert_has(said, "Rogue learned Lockpicker", "the skill")
	assert_has(said, "The party reached level 2: a talent point each", "the level")
	for text: String in said:
		assert_false(text.ends_with("has a talent point to spend"), "no point alone: %s" % text)
		assert_false(text.begins_with("Rogue reached"), "nor a level: %s" % text)


func test_r4_heroes_who_level_apart_are_told_as_ever() -> void:
	var main: Main = _main(ROOM_LARGE)
	var heroes: Array[Hero] = main.simulation.party.heroes
	raise_party(main.simulation, GROWN)
	_frame(main, 0)
	var before: int = main.hud.journal.fresh
	_earn(main, [heroes[0]], GROWN + 1)
	assert_eq(_written(main, before), _alone(heroes[0], 6), "one hero alone")
	# The other three a tick later: all four have the level, but did not gain it at one moment.
	before = main.hud.journal.fresh
	_earn(main, [heroes[1], heroes[2], heroes[3]], GROWN + 1)
	var three: Array[String] = []
	for hero: Hero in heroes.slice(1):
		three.append_array(_alone(hero, 6))
	assert_eq(_written(main, before), three, "three of the four")


func test_r4_a_full_journal_loses_one_line_for_it() -> void:
	var main: Main = _main(ROOM_LARGE)
	raise_party(main.simulation, GROWN)
	_frame(main, 0)
	var journal: Journal = main.hud.journal
	for i: int in Journal.CAPACITY:
		journal.write("Line %d" % i)
	_earn(main, main.simulation.party.heroes, GROWN + 1)
	assert_eq(journal.count(), Journal.CAPACITY, "still full")
	assert_eq(journal.lines().size(), Journal.CAPACITY, "in its lines")
	assert_eq(journal.to_save().size(), Journal.CAPACITY, "and in the save")
	assert_eq(journal.sentence_of(Journal.CAPACITY - 1), "Line 1", "the oldest alone made room")


# --- R5 ------------------------------------------------------------------------


func test_r5_the_wiki_agrees() -> void:
	var index: String = FileAccess.get_file_as_string("res://docs/wiki/index.html")
	assert_true(index.contains("Heroes: " + HEROES_LINE), "help's line")
	assert_true(index.contains("The party reached level 7: a talent point each"), "the journal")
	assert_false(index.contains("points to spend or a new microskill"), "the frame's tag")
	var heroes: String = FileAccess.get_file_as_string("res://docs/wiki/heroes.html")
	assert_false(heroes.contains("The tag on the hero's frame counts both"), "the frame's tag")
	assert_false(heroes.contains("so there is always one to go without"), "the page's line")
	var levels: String = FileAccess.get_file_as_string("res://docs/wiki/levels.html")
	assert_false(levels.contains("puts a gold tag on the hero's frame"), "a skill learned")
