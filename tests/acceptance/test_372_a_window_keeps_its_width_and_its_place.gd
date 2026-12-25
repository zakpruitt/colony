extends "res://tests/support/main_fixture.gd"
## Spec 372: the Journal is one width whatever its lines say, a long sentence going on to further
## lines of its row, and a window closed while its title bar is held stays where it was dragged.

const TRIP_LINE: String = (
	"The Witch Doctor came back muddy to the ears and would not say why. "
	+ "+48 glowcaps, +2,240 gold"
)
const SHORT_LINE: String = "The party did a thing"
## How far the title bar is dragged, in UI pixels.
const DRAG: Vector2 = Vector2(-90, 60)

# --- Helpers -------------------------------------------------------------------


## [param main]'s Journal, open and laid out, with [param sentences] written to it in turn.
func _journal_with(main: Main, sentences: Array[String]) -> JournalView:
	for sentence: String in sentences:
		main.hud.journal.write(sentence)
	main.ui.windows.open_window(UiRoot.JOURNAL)
	await _refit_journal(main)
	return main.ui.windows.window(UiRoot.JOURNAL).content as JournalView


## The Journal's rows brought up to date, and the frames its window takes to refit.
func _refit_journal(main: Main) -> void:
	for i: int in 3:
		main.ui.advance(0.0)
		await get_tree().process_frame


## Asserts that sentence [param index] of [param view] is whole, each of its lines inside its room
## and clear of its time, which stands level with the first; answers how many lines it takes.
func _check_sentence(view: JournalView, index: int, sentence: String, what: String) -> int:
	var label: Label = view.sentence_label(index)
	var time: Label = view.time_label(index)
	var lines: PackedStringArray = label.text.split("\n")
	assert_eq(" ".join(lines), sentence, "%s: the whole sentence" % what)
	assert_eq(label.get_line_count(), lines.size(), "%s: broken nowhere else" % what)
	assert_eq(label.get_visible_line_count(), lines.size(), "%s: every line is seen" % what)
	var clock_from: float = time.get_global_rect().end.x - WindowText.ink(time)
	for line: String in lines:
		var end: float = label.global_position.x + UiText.width(line) - UiText.SPACING
		assert_lte(end + JournalView.TIME_GAP, clock_from, "%s: '%s' by its time" % [what, line])
	assert_eq(time.global_position.y, label.global_position.y, "%s: level with line 1" % what)
	assert_eq(time.vertical_alignment, VERTICAL_ALIGNMENT_TOP, "%s: at its label's top" % what)
	assert_eq(label.vertical_alignment, VERTICAL_ALIGNMENT_TOP, "%s: as the words are" % what)
	var row: Rect2 = view.row(index).get_global_rect()
	assert_true(row.encloses(label.get_global_rect()), "%s: inside its row" % what)
	return lines.size()


## Takes hold of [param window]'s title bar and moves it by [constant DRAG], the button still down.
func _hold_and_drag(ui: UiRoot, window: UiWindow) -> void:
	var grip: Vector2 = window.title_bar.get_global_rect().position + Vector2(12, 6)
	mouse_move(ui.ui_to_world(grip))
	mouse_button(ui.ui_to_world(grip), true)
	for step: int in range(1, 5):
		mouse_move(ui.ui_to_world(grip + DRAG * step / 4.0), true)


# --- R1 ------------------------------------------------------------------------


func test_r1_the_journal_is_one_width() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _main(room)
		var view: JournalView = await _journal_with(main, [SHORT_LINE])
		var window: UiWindow = view.window()
		var wide: float = window.size.x
		main.hud.journal.write(TRIP_LINE)
		main.hud.journal.write(SHORT_LINE)
		await _refit_journal(main)
		assert_eq(window.size.x, wide, "%s: as wide with the trip's line" % room)
		assert_eq(_check_sentence(view, 0, SHORT_LINE, "%s: short" % room), 1, "one line")
		assert_eq(_check_sentence(view, 1, TRIP_LINE, "%s: trip" % room), 2, "two lines")
		var under: Rect2 = view.row(2).get_global_rect()
		assert_gt(under.position.y, view.row(1).get_global_rect().end.y, "%s: rows apart" % room)
		assert_eq(view.shown_lines(), main.hud.journal.lines(), "%s: read as written" % room)

		# Full of long lines, it scrolls to the last one's last line.
		for i: int in Journal.CAPACITY:
			main.hud.journal.write("%s %d" % [TRIP_LINE, i] if i % 2 == 0 else SHORT_LINE)
		await _refit_journal(main)
		assert_eq(window.size.x, wide, "%s: as wide while it scrolls" % room)
		view.scroll.scroll_vertical = 100_000
		await _refit_journal(main)
		assert_gt(view.scroll.scroll_vertical, 0, "%s: setup: it scrolls" % room)
		var last: int = Journal.CAPACITY - 1
		assert_eq(_check_sentence(view, last, TRIP_LINE + " 0", "%s: last" % room), 2)
		var shown: Rect2 = view.scroll.get_global_rect()
		var oldest: Rect2 = view.row(last).get_global_rect()
		assert_true(shown.encloses(oldest), "%s: the last line in view, whole" % room)

		# The long lines gone, as wide as ever.
		for i: int in Journal.CAPACITY:
			main.hud.journal.write(SHORT_LINE)
		await _refit_journal(main)
		assert_eq(window.size.x, wide, "%s: as wide once they have gone" % room)
		main.free()


## A time past a hundred hours is wider than its column's least: the room comes from the
## sentence's, not from the window.
func test_r1_a_late_hour_widens_nothing() -> void:
	var main: Main = _main()
	var view: JournalView = await _journal_with(main, [SHORT_LINE])
	var wide: float = view.window().size.x
	var kept: Array = [{"time": "1131:12:40", "words": TRIP_LINE, "tone": "gold"}]
	main.hud.journal.restore(kept)
	main.hud.journal.write(SHORT_LINE)
	await _refit_journal(main)
	assert_eq(view.time_label(1).text, "1131:12:40", "setup: a late hour")
	assert_eq(view.window().size.x, wide, "as wide")
	assert_eq(_check_sentence(view, 1, TRIP_LINE, "late"), 2, "two lines")


## With wrapped lines among them, the wheel still cuts no line of text at either edge, and a
## reader's place still holds as lines are written.
func test_r1_long_lines_scroll_whole_and_hold_still() -> void:
	var main: Main = _main()
	var view: JournalView = await _journal_with(main, [])
	for i: int in Journal.CAPACITY - 5:
		main.hud.journal.write("%s %d" % [TRIP_LINE, i] if i % 3 == 0 else "Line %d" % i)
	await _refit_journal(main)
	var at: Vector2 = main.ui.ui_to_world(view.scroll.get_global_rect().get_center())
	var bar: VScrollBar = view.scroll.get_v_scroll_bar()
	var turns: int = 0
	while view.scroll.scroll_vertical < int(bar.max_value - bar.page) and turns < 100:
		mouse_button(at, true, MOUSE_BUTTON_WHEEL_DOWN)
		mouse_button(at, false, MOUSE_BUTTON_WHEEL_DOWN)
		await get_tree().process_frame
		turns += 1
		_check_no_line_cut(view, "turn %d" % turns)
	assert_between(turns, 5, 99, "the wheel reached the end")

	view.scroll.scroll_vertical = 9 * JournalView.ROW_PITCH
	await _refit_journal(main)
	for sentence: String in [TRIP_LINE, SHORT_LINE]:
		var held: int = _first_in_view(view)
		var words: String = view.sentence_label(held).text
		var place: float = view.row(held).global_position.y
		main.hud.journal.write(sentence)
		await _refit_journal(main)
		assert_eq(view.sentence_label(held + 1).text, words, "setup: a line further down")
		assert_eq(view.row(held + 1).global_position.y, place, "the reader's line holds still")


## Measuring a sentence is slow: a line written measures its own, the rows it moves down keep
## theirs. A column of another width breaks every sentence again, and one that has left the list
## is forgotten.
func test_r1_a_new_line_measures_only_itself() -> void:
	var main: Main = _main()
	var journal: Journal = main.hud.journal
	var view: JournalView = await _journal_with(main, [])
	for i: int in Journal.CAPACITY:
		journal.write("%s %d" % [TRIP_LINE, i] if i % 2 == 0 else "Line %d" % i)
	view.refresh()
	for sentence: String in ["Something new", TRIP_LINE + " more"]:
		var before: int = view.measured
		journal.write(sentence)
		view.refresh()
		assert_eq(view.measured - before, 1, "%s: only itself" % sentence)
		assert_eq(view.shown_lines(), journal.lines(), "%s: every row as written" % sentence)
	await _refit_journal(main)
	assert_eq(_check_sentence(view, 0, TRIP_LINE + " more", "the new line"), 2, "two lines")
	assert_eq(_check_sentence(view, 3, TRIP_LINE + " 48", "one moved down"), 2, "two lines")

	# Pushed out of the list, a sentence is measured again if it comes back.
	for i: int in Journal.CAPACITY:
		journal.write("Later %d" % i)
	view.refresh()
	var before_back: int = view.measured
	journal.write("Something new")
	view.refresh()
	assert_eq(view.measured - before_back, 1, "forgotten once it left")


## A late hour narrows the sentences' column: what was broken for the wider one is broken again.
func test_r1_a_late_hour_breaks_every_sentence_again() -> void:
	var main: Main = _main()
	var fits: String = "Mm"
	while UiText.width(fits + "m") - UiText.SPACING < JournalView.TEXT_WIDTH - 6:
		fits += " m" if fits.length() % 8 == 0 else "m"
	var view: JournalView = await _journal_with(main, [SHORT_LINE, fits])
	assert_eq(_check_sentence(view, 0, fits, "a usual hour"), 1, "one line")
	var before: int = view.measured
	var late: Array = []
	for words: String in [fits, SHORT_LINE]:
		late.append({"time": "1131:12:40", "words": words, "tone": "gold"})
	main.hud.journal.restore(late)
	await _refit_journal(main)
	assert_eq(view.measured - before, 2, "every sentence again")
	assert_eq(_check_sentence(view, 0, fits, "a late hour"), 2, "two lines")


## Asserts that each line of text of [param view] is wholly in view or wholly out of it.
func _check_no_line_cut(view: JournalView, what: String) -> void:
	var shown: Rect2 = view.scroll.get_global_rect()
	for i: int in view.shown_lines().size():
		var label: Label = view.sentence_label(i)
		for line: int in label.get_line_count():
			var top: float = label.global_position.y + line * float(JournalView.ROW_PITCH)
			var foot: float = top + UiText.LINE_HEIGHT
			var out: bool = foot <= shown.position.y or top >= shown.end.y
			var whole: bool = top >= shown.position.y and foot <= shown.end.y
			if not out and not whole:
				fail_test("%s: line %d of row %d is cut" % [what, line, i])


## The first row of [param view] that starts in view.
func _first_in_view(view: JournalView) -> int:
	var index: int = 0
	while view.row(index).global_position.y < view.scroll.global_position.y:
		index += 1
	return index


# --- R2 ------------------------------------------------------------------------


func test_r2_a_window_closed_mid_drag_stays() -> void:
	for easing: bool in [false, true]:
		for key: Key in [KEY_J, KEY_ESCAPE]:
			var what: String = "%s, easing %s" % [OS.get_keycode_string(key), easing]
			UiWindow.eases = easing
			var settings := SoundSettings.new(_settings_path)
			var main: Main = _main(ROOM_LARGE, settings)
			var windows: UiWindows = main.ui.windows
			await _journal_with(main, [SHORT_LINE, SHORT_LINE])
			var window: UiWindow = windows.window(UiRoot.JOURNAL)
			window.ease_by(UiWindow.OPEN_SECONDS)
			var home: Vector2 = window.position
			_hold_and_drag(main.ui, window)
			var dragged: Vector2 = window.position
			assert_eq(dragged, home + DRAG, "%s: setup: dragged" % what)
			assert_true(window.is_dragging(), "%s: setup: still held" % what)
			press(key)
			assert_false(window.is_open(), "%s: closed" % what)
			assert_false(window.is_dragging(), "%s: let go" % what)
			assert_true(window.placed, "%s: a place the player chose" % what)
			main.ui.set_room_for_test(ROOM_LARGE - Vector2i(80, 40))
			await _refit_journal(main)
			assert_eq(window.position, dragged, "%s: kept as the room changes" % what)
			mouse_button(Vector2.ZERO, false)
			windows.open_window(UiRoot.JOURNAL)
			await _refit_journal(main)
			assert_eq(window.position, dragged, "%s: and as it opens again" % what)
			main.free()

			UiWindow.eases = false
			var again: Main = _main(ROOM_LARGE, SoundSettings.new(_settings_path))
			var back: UiWindow = again.ui.windows.window(UiRoot.JOURNAL)
			assert_eq(back.position, dragged, "%s: and the next time the game runs" % what)
			again.free()
			DirAccess.remove_absolute(ProjectSettings.globalize_path(_settings_path))
