extends MainFixture
## Acceptance tests for specs/363-help-says-what-to-do-first/spec.md: help's idea as four lines
## a new player can act on (the second, the four roles, is spec 397's R7), no key for testing in its
## list, and the zoom's second choice.

const TOPICS: Array[String] = ["Party", "Roles", "Camp", "Heroes"]
const IDEA: Array[String] = [
	"Explores and fights by itself, even while the game is closed.",
	"One tank, one damage, one support, one healer: swap them at the Camp.",
	"Spend the party's gold there: upgrades first, more as new areas open.",
	"A gold tag on a hero's frame counts points to spend: click the hero.",
]
const FOOTER: String = (
	"Click a hero for its stats and talents, and to pick its skill and looks."
	+ " Point at anything for a hint."
)


## Opens window [param id] of [param main] alone, lays it out and answers its content.
func _content_alone(main: Main, id: StringName) -> WindowContent:
	for other: StringName in main.ui.windows.ids():
		main.ui.windows.close_window(other)
	main.ui.windows.open_window(id)
	for i: int in 2:
		_frame(main, 0)
		await _frames()
	return main.ui.windows.window(id).content


## The words of [param labels], in order.
static func _texts_of(labels: Array[Label]) -> Array[String]:
	var texts: Array[String] = []
	for label: Label in labels:
		texts.append(label.text)
	return texts


func test_r1_four_lines_a_new_player_can_act_on() -> void:
	var main: Main = _main(ROOM_SMALL)
	var help: HelpPanel = await _content_alone(main, UiRoot.HELP) as HelpPanel
	assert_eq(_texts_of(help.topic_labels), TOPICS, "each line's word")
	assert_eq(_texts_of(help.idea_labels), IDEA, "the four lines")
	assert_eq(help.footer_label.text, FOOTER, "the footer stays")
	var window: Rect2 = main.ui.windows.window(UiRoot.HELP).get_global_rect()
	assert_true(Rect2(Vector2.ZERO, main.ui.room()).encloses(window), "help inside the room")
	assert_false(help.scroll.get_v_scroll_bar().visible, "whole, with no scroll bar")
	for i: int in help.idea_labels.size():
		var line: Label = help.idea_labels[i]
		var topic: Label = help.topic_labels[i]
		assert_true(line.is_visible_in_tree(), "'%s' shows" % line.text)
		assert_eq(line.get_line_count(), 1, "'%s' on one line" % line.text)
		assert_lte(float(UiText.width(line.text)), line.size.x, "'%s' not cut" % line.text)
		assert_true(window.encloses(line.get_global_rect()), "'%s' in the window" % line.text)
		assert_eq(topic.global_position.y, line.global_position.y, "%s beside it" % topic.text)
		assert_lt(
			topic.get_global_rect().end.x, line.global_position.x, "%s before it" % topic.text
		)


func test_r2_no_key_for_testing_in_the_list() -> void:
	var main: Main = _main(ROOM_SMALL)
	var help: HelpPanel = await _content_alone(main, UiRoot.HELP) as HelpPanel
	# The game answers F3, and the book has it.
	assert_eq(KeyBook.label(&"clock"), "F3", "in the book")
	var booked: Array[String] = []
	for entry: Array in KeyBook.entries():
		booked.append(str(entry[0]))
	assert_has(booked, "F3", "so the check against the input code finds it")
	var shown: bool = main.hud.clock_label.visible
	_press(main, KEY_F3)
	assert_ne(main.hud.clock_label.visible, shown, "F3 shows the clock")
	# Help lists every other key, in the book's order, and no F3.
	booked.erase("F3")
	assert_eq(help.keys_drawn, booked, "a cap for every key but F3")
	assert_eq(help.key_rows.size(), booked.size(), "and a row")
	for line: String in help.lines():
		assert_false(line.contains("F3") or line.contains("testing"), "not listed: '%s'" % line)
	# Two columns, as even as the count of keys lets them be.
	var rows: Dictionary[float, int] = {}
	for row: Control in help.key_rows:
		var x: float = row.get_global_rect().position.x
		rows[x] = rows.get(x, 0) + 1
	assert_eq(rows.size(), 2, "two columns")
	var counts: Array[int] = rows.values()
	assert_eq(absi(counts[0] - counts[-1]), booked.size() % 2, "even: %s" % [counts])


func test_r3_the_zoom_says_near() -> void:
	var main: Main = _main(ROOM_SMALL)
	var panel: SettingsPanel = await _content_alone(main, SettingsPanel.ID) as SettingsPanel
	assert_eq(panel.whole_button.text, "Whole room", "the first choice stays")
	assert_eq(panel.close_button.text, "Near", "the second")
	_click(main, panel.close_button)
	assert_eq(main.world.camera.zoom_level(), 2, "Near zooms in")


func test_r4_the_wiki_agrees() -> void:
	var wiki: String = FileAccess.get_file_as_string("res://docs/wiki/index.html")
	for i: int in IDEA.size():
		assert_string_contains(wiki, "%s: %s" % [TOPICS[i], IDEA[i]])
	assert_string_contains(wiki, "<em>Whole room</em>, or <em>Near</em>")
	assert_false(wiki.contains("<em>Close</em>"), "no zoom called Close")
	assert_false(wiki.contains("five short lines"), "nor five lines of help")
