extends MainFixture
## Acceptance tests for specs/305-the-journal-remembers/spec.md, one per requirement (a sleep with
## the game open has its own, under R3). R6 is the wiki's.

const HOUR: float = 3600.0
const SECOND: int = 1_000_000
## Ten minutes of the seed's new game: levels gained and stages reached.
const PLAYED_TICKS: int = 9000


## A [Main] of the test before saves again as GUT frees it, after that test's own clearing.
func before_each() -> void:
	super()
	for suffix: String in ["", SaveStore.BACKUP_SUFFIX]:
		_forget(_save_path + suffix)


func after_each() -> void:
	_forget(_save_path + SaveStore.REFUSED_SUFFIX)
	super()


func _forget(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


# --- Helpers -------------------------------------------------------------------


static func _saved_line(time: String, words: String, tone: String) -> Dictionary:
	return {"time": time, "words": words, "tone": tone}


static func _part_of_line(lines: Array, index: int, key: String) -> String:
	var line: Dictionary = lines[index]
	return str(line.get(key))


## Three lines, one of each tone, the first naming a class.
static func _three() -> Array:
	return [
		_saved_line("9:03", "Knight reached level 4", "gold"),
		_saved_line("8:01", "Wiped on Mossy Hollow 3, regrouping there", "soft"),
		_saved_line("7:00", "Ordered a Bold pace", "bone"),
	]


## Writes a save of a new game with [param journal] under the journal's key.
func _write_save(journal: Variant) -> void:
	var data: Dictionary = Simulation.new(Main.SIMULATION_SEED).to_save()
	data[Main.SAVED_AT_KEY] = Time.get_unix_time_from_system()
	data[Main.JOURNAL_KEY] = journal
	assert_true(SaveStore.new(_save_path).write(data), "setup: the save is written")


func _read_save() -> Dictionary:
	return SaveStore.new(_save_path).read_accepted(Main._is_good_save)


## The main scene on this test's file, with no time away.
func _open_with_no_time_away() -> Main:
	var main: Main = make_main()
	main.save_store = SaveStore.new(_save_path)
	main.away_seconds_override = 0.0
	return _laid_out(main, ROOM_LARGE)


## The main scene on this test's file after [param seconds] away, played to the replay's end.
func _open_after(seconds: float) -> Main:
	var main: Main = make_main()
	main.save_store = SaveStore.new(_save_path)
	main.away_seconds_override = seconds
	add_child_autofree(main)
	assert_true(main.is_catching_up(), "setup: time away to play")
	await _until_caught_up(main)
	return main


## Waits for [param main]'s replay to end, then stops it.
func _until_caught_up(main: Main) -> void:
	await wait_until(func() -> bool: return not main.is_catching_up(), 60.0, "the replay ends")
	main.driver.set_process(false)
	main.hud.set_process(false)
	main.world.set_process(false)


## [param main]'s machine sleeps [param seconds], and the hours are played.
func _sleep_through(main: Main, seconds: float) -> void:
	main.driver.advance(roundi(seconds * SECOND))
	await get_tree().process_frame
	assert_true(main.is_catching_up(), "setup: the sleep is being played")
	await _until_caught_up(main)


func _journal_view_of(main: Main) -> JournalView:
	main.ui.windows.open_window(UiRoot.JOURNAL)
	var view: JournalView = main.ui.windows.window(UiRoot.JOURNAL).content as JournalView
	view.refresh()
	return view


## What the line of [param report] is to say, worked out from the report's numbers.
static func _expected_away(report: AwayReport) -> String:
	var parts: PackedStringArray = []
	var before: Array = [report.area_before, report.depth_before]
	if before != [report.area_after, report.depth_after]:
		parts.append(AwayStory.where(report))
	if report.guardians_slain > 0:
		var many: String = "" if report.guardians_slain == 1 else "s"
		parts.append("%d guardian%s" % [report.guardians_slain, many])
	var levels: int = 0
	for id: int in report.levels_gained:
		levels += report.levels_gained[id]
	if levels > 0:
		parts.append("%d level%s" % [levels, "" if levels == 1 else "s"])
	var away: String = "Away " + AwayStory.duration(report.seconds)
	return away if parts.is_empty() else "%s: %s" % [away, ", ".join(parts)]


## How many of [param main]'s lines tell of time away.
static func _aways(main: Main) -> int:
	var found: int = 0
	for i: int in main.hud.journal.count():
		found += 1 if main.hud.journal.sentence_of(i).begins_with("Away ") else 0
	return found


# --- R1 ------------------------------------------------------------------------


func test_r1_the_journal_is_kept() -> void:
	var main: Main = _open_with_no_time_away()
	var beside := Simulation.new(Main.SIMULATION_SEED, Main.STAGE_SHAPE)
	var keys: Array = beside.to_save().keys()
	var limit: int = 0
	while main.hud.journal.count() < 5 and limit < PLAYED_TICKS:
		_frame(main)
		beside.step()
		limit += 1
	var journal: Journal = main.hud.journal
	assert_gte(journal.count(), 5, "setup: things happened")
	main.save_now()
	var kept: Array = _read_save().get(Main.JOURNAL_KEY, [])
	assert_eq(kept.size(), journal.count(), "every line")
	var view: JournalView = _journal_view_of(main)
	for i: int in kept.size():
		var line: Dictionary = kept[i]
		assert_eq(line.size(), 3, "%d: three things a line" % i)
		assert_eq(_part_of_line(kept, i, "time"), view.time_label(i).text, "%d: its clock" % i)
		assert_eq(_part_of_line(kept, i, "words"), view.sentence_label(i).text, "%d: its words" % i)
		assert_eq(_part_of_line(kept, i, "tone"), String(journal.tone_of(i)), "%d: its tone" % i)
	# The simulation knows nothing of it.
	assert_eq(main.simulation.to_save().keys(), keys, "the simulation's save has the keys it had")
	assert_eq(main.simulation.state_hash(), beside.state_hash(), "and plays as it did")
	# No more than the journal holds.
	for i: int in Journal.CAPACITY + 5:
		journal.write("Line %d" % i)
	main.save_now()
	kept = _read_save().get(Main.JOURNAL_KEY, [])
	assert_eq(kept.size(), Journal.CAPACITY, "at most fifty")
	assert_eq(
		_part_of_line(kept, 0, "words"), "Line %d" % (Journal.CAPACITY + 4), "the newest first"
	)


# --- R2 ------------------------------------------------------------------------


func test_r2_it_comes_back() -> void:
	_write_save([])
	var first: Main = _open_with_no_time_away()
	var knight: Hero = first.simulation.party.heroes[0]
	var tick: int = first.simulation.tick
	first.world.sim_event.emit(SimEvent.new(SimEvent.Kind.LEVEL_UP, tick, -1, knight.id, 9))
	first.world.sim_event.emit(SimEvent.new(SimEvent.Kind.PARTY_WIPED, tick))
	first.hud.journal.announce("The party looks about")
	assert_ne(first.hud.journal.ticker_text(), "", "setup: the ticker told of them")
	var lines: Array[String] = first.hud.journal.lines()
	assert_eq(lines.size(), 3, "setup: three lines")
	first.save_now()
	first.free()

	var main: Main = _open_with_no_time_away()
	var journal: Journal = main.hud.journal
	assert_eq(journal.lines(), lines, "the lines, in order")
	if journal.count() == 3:
		var tones: Array[StringName] = [&"bone", &"soft", &"gold"]
		for i: int in 3:
			assert_eq(journal.tone_of(i), tones[i], "%d: its tone" % i)
		var view: JournalView = _journal_view_of(main)
		assert_eq(view.shown_lines(), lines, "the window shows them")
		assert_eq(
			view.marker(2).color,
			UiColours.colour(ClassTint.of(knight)),
			"the hero's mark in its class's colour"
		)
	main.hud.advance(STEP)
	assert_eq(journal.ticker_text(), "", "the ticker is quiet")
	main.free()

	# Saves with something else there.
	var good: Array = _three()
	var no_words: Dictionary = {"time": "1:00", "tone": "gold"}
	var number: Dictionary = {"time": 100, "words": "x", "tone": "gold"}
	var bad: Array = [
		"a line",
		null,
		4.0,
		[],
		{},
		no_words,
		number,
		_saved_line("1:00", "x", "magenta"),
		_saved_line("1:00", "", "gold")
	]
	var mixed: Array = good.duplicate()
	for i: int in bad.size():
		mixed.insert(i % 3 + 1, bad[i])
	var cases: Array[Array] = [["a story", 0], [{"a": 1}, 0], [null, 0], [7, 0], [mixed, 3]]
	for case: Array in cases:
		_write_save(case[0])
		var other: Main = _open_with_no_time_away()
		assert_true(other._loaded_save, "%s: the save is taken" % str(case[0]))
		var expected: int = case[1]
		assert_eq(other.hud.journal.count(), expected, "%s: the good lines" % str(case[0]))
		if expected == 3 and other.hud.journal.count() == 3:
			for i: int in 3:
				assert_eq(
					other.hud.journal.sentence_of(i),
					_part_of_line(good, i, "words"),
					"in their order"
				)
		other.free()
	var plain: Dictionary = Simulation.new(Main.SIMULATION_SEED).to_save()
	assert_true(SaveStore.new(_save_path).write(plain), "setup: a save with no journal")
	var older: Main = _open_with_no_time_away()
	assert_true(older._loaded_save, "no journal: the save is taken")
	assert_eq(older.hud.journal.count(), 0, "and the journal is empty")
	assert_true(_journal_view_of(older).empty_label().visible, "with its first words")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_time_away_is_one_line() -> void:
	# The words, a part at a time.
	var report := AwayReport.new()
	report.seconds = 3.0 * HOUR + 12.0 * 60.0
	report.area_before = &"mossy_hollow"
	report.area_after = &"mossy_hollow"
	report.depth_before = 3
	report.depth_after = 3
	report.levels_gained = {0: 0, 1: 0}
	report.kills = 40
	assert_eq(AwayLine.words(report), "Away 3h 12m", "nothing counted")
	report.levels_gained = {0: 1, 1: 0}
	assert_eq(AwayLine.words(report), "Away 3h 12m: 1 level", "one level")
	report.levels_gained = {0: 1, 1: 1}
	report.guardians_slain = 1
	report.depth_after = 17
	var all: String = "Away 3h 12m: Mossy Hollow 3 to 17, 1 guardian, 2 levels"
	assert_eq(AwayLine.words(report), all, "the place, the guardians, the levels")
	report.guardians_slain = 2
	report.area_after = &"claypits"
	report.depth_after = 3
	var moved: String = "Away 3h 12m: %s, 2 guardians, 2 levels" % AwayStory.where(report)
	assert_eq(AwayLine.words(report), moved, "another area at the same stage is a move")

	# A load after an hour.
	_write_save(_three())
	var main: Main = await _open_after(HOUR)
	var journal: Journal = main.hud.journal
	assert_eq(journal.count(), 4, "one line more")
	assert_string_starts_with(journal.sentence_of(0), "Away 1h 0m")
	assert_eq(journal.sentence_of(0), _expected_away(main.away_report), "the report's numbers")
	assert_eq(journal.time_of(0), Journal.clock(main.simulation.tick), "when it ended")
	assert_eq(journal.sentence_of(1), "Knight reached level 4", "above the kept lines")
	assert_eq(journal.older_from(), 1, "which are the kept ones")
	assert_eq(journal.ticker_text(), "", "the ticker is quiet")
	journal.write("Something new")
	assert_eq(journal.sentence_of(1), _expected_away(main.away_report), "below anything new")
	main.free()

	# No time away.
	_write_save(_three())
	assert_eq(_open_with_no_time_away().hud.journal.count(), 3, "no time away, no line")


func test_r3_asleep_with_the_game_open() -> void:
	var main: Main = _open_with_no_time_away()
	main.hud.journal.write("Before the sleep")
	var before: String = main.hud.journal.lines()[0]
	await _sleep_through(main, HOUR)
	var journal: Journal = main.hud.journal
	assert_eq(journal.count(), 2, "the line of before and the sleep's")
	assert_eq(journal.sentence_of(0), _expected_away(main.away_report), "the sleep")
	assert_eq(journal.lines()[1], before, "the line of before, carried across")
	assert_eq(journal.older_from(), 1, "as a kept one")
	# The report still open: the totals in place of the line before.
	assert_true(main.away_window.is_open(), "setup: the report is open")
	journal.write("Between the two")
	await _sleep_through(main, HOUR)
	journal = main.hud.journal
	assert_almost_eq(main.away_report.seconds, 2.0 * HOUR, 0.001, "setup: one report of both")
	assert_eq(_aways(main), 1, "nothing is told twice")
	assert_eq(journal.sentence_of(0), _expected_away(main.away_report), "the totals, newest")
	assert_eq(journal.sentence_of(1), "Between the two", "over what came between")
	assert_eq(journal.lines()[journal.count() - 1], before)
	# The report closed: the next sleep is another.
	main.away_window.close()
	await _sleep_through(main, 0.5 * HOUR)
	assert_almost_eq(main.away_report.seconds, 0.5 * HOUR, 0.001, "setup: a report of its own")
	assert_eq(_aways(main), 2, "each its own line")


# --- R4 ------------------------------------------------------------------------


func test_r4_an_older_day_reads_as_older() -> void:
	var kept: Array = _three()
	kept.append(_saved_line("6:00", "First glowcaps, from Mossy Hollow", "gold"))
	kept.append(_saved_line("131:12:40", "Passed a Rune Stone: " + "needs ".repeat(12), "soft"))
	_write_save(kept)
	var main: Main = _open_with_no_time_away()
	var view: JournalView = _journal_view_of(main)
	assert_eq(main.hud.journal.count(), 5, "setup: kept lines")
	assert_false(view.earlier.visible, "only kept lines: no rule")
	var sentences: Array[StringName] = [&"soft", &"faint", &"soft"]
	for i: int in 3:
		assert_eq(_colour(view.sentence_label(i)), UiColours.colour(sentences[i]), "%d: dim" % i)
	assert_eq(view.marker(0).color, UiColours.colour(&"knight"), "a class keeps its colour")
	assert_eq(view.marker(1).color, UiColours.colour(&"faint"), "a loss's mark, dim")
	assert_eq(view.marker(2).color, UiColours.colour(&"soft"), "any other's, dim")
	assert_eq(view.marker(3).color, UiColours.colour(&"gold_dim"), "a gain's mark, dim gold")

	var journal: Journal = main.hud.journal
	journal.announce("The party looks about")
	view.refresh()
	assert_true(view.earlier.visible, "one new line: the rule already")
	journal.write("The party found a thing")
	view.refresh()
	await _frames()
	await _frames()
	assert_eq(_colour(view.sentence_label(1)), UiColours.colour(&"bone"), "a new line is bone")
	assert_eq(view.marker(0).color, UiColours.colour(&"gold"), "its mark gold")
	assert_eq(_colour(view.sentence_label(2)), UiColours.colour(&"soft"), "a kept one is not")
	assert_true(view.earlier.is_visible_in_tree(), "both: the rule")
	assert_eq(view.earlier_word.text, "Earlier", "and its word")
	var rules: Array[Node] = view.earlier.find_children("*", "ColorRect", true, false)
	assert_gt(rules.size(), 0, "a thin rule beside it")
	for rule: ColorRect in rules:
		assert_eq(rule.size.y, 1.0, "a pixel tall")
		assert_gt(rule.size.x, 0.0, "and seen")
	var between: Rect2 = view.earlier.get_global_rect()
	assert_gte(between.position.y, view.row(1).get_global_rect().end.y, "under the new lines")
	assert_lte(between.end.y, view.row(2).get_global_rect().position.y, "over the kept ones")
	assert_false(view.rule_above(2).visible, "in the hairline's place")
	for i: int in journal.count():
		var time: Label = view.time_label(i)
		var said: Label = view.sentence_label(i)
		var clock_from: float = time.get_global_rect().end.x - WindowText.ink(time)
		for line: String in said.text.split("\n"):  # a long sentence goes on to further lines
			var end: float = said.global_position.x + UiText.width(line) - UiText.SPACING
			assert_gte(clock_from - end, float(JournalView.TIME_GAP), "%d: a gap to its time" % i)
	# The wheel stops at rows' tops.
	var fall: float = view.row(4).global_position.y - view.row(0).global_position.y
	assert_eq(fall, 5.0 * JournalView.ROW_PITCH, "the word takes a whole row")
	# The kept lines pushed out: no rule.
	for i: int in Journal.CAPACITY:
		journal.write("Line %d" % i)
	view.refresh()
	assert_false(view.earlier.visible, "no kept line left: no rule")
	assert_eq(_colour(view.sentence_label(49)), UiColours.colour(&"bone"), "all of them new")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_new_game_starts_clean() -> void:
	var fresh: Main = _open_with_no_time_away()
	assert_false(fresh._loaded_save, "setup: no save")
	assert_eq(fresh.hud.journal.count(), 0, "a new game: no lines")
	assert_true(_journal_view_of(fresh).empty_label().visible, "today's first words")
	fresh.save_store = null
	fresh.free()

	var data: Dictionary = Simulation.new(Main.SIMULATION_SEED).to_save()
	data[Main.JOURNAL_KEY] = _three()
	data["version"] = "none"
	assert_gt(Simulation.save_problems(data).size(), 0, "setup: a save the game refuses")
	assert_true(SaveStore.new(_save_path).write(data))
	var main: Main = _open_with_no_time_away()
	assert_false(main._loaded_save, "setup: it is refused")
	assert_eq(main.hud.journal.count(), 0, "a refused save: none of its lines")
	assert_true(_journal_view_of(main).empty_label().visible, "today's first words")
