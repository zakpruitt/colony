extends MainFixture
## Spec 214, the reading windows: the journal as rows of one sentence with a marker, the orders as
## rows whose meaning follows the mouse, help's keys in caps, the away report's gains counting up;
## each sized to what it holds, and still when nothing changes.
##
## Each test runs the main scene with its processing off and the UI layer laid out for a chosen
## room (MainFixture), and opens the window it reads.

## A point in the world's pixels that is on no window.
const NOWHERE_WORLD: Vector2 = Vector2(-50, -50)
const GLOWCAPS: StringName = &"glowcaps"
const CLAY: StringName = &"clay"

## The UI font's bold weight, which a label in bold reads in.
var _bold_font: Font = UiText.font(true)

# --- Helpers -------------------------------------------------------------------


func _ui(colour_name: StringName) -> Color:
	return UiColours.colour(colour_name)


## What choice [param value] of [param order] means, as the panel words it.
static func _meaning(order: int, value: int) -> String:
	var said: String = OrdersPanel.LINES[order][value]
	return said


func _held(main: Main, id: StringName) -> UiWindow:
	return main.ui.windows.window(id)


## Opens window [param id] of [param main] alone and lets it lay out and draw.
func _open_alone(main: Main, id: StringName) -> UiWindow:
	for other: StringName in main.ui.windows.ids():
		main.ui.windows.close_window(other)
	main.ui.windows.open_window(id)
	await _lay_out(main)
	return _held(main, id)


## A frame of [param main] with nothing stepped, then two drawn frames, twice: windows refit a
## frame after their content changes.
func _lay_out(main: Main) -> void:
	for i: int in 2:
		_frame(main, 0)
		await _frames()


## [param count] frames of [param main] in which nothing happens, each drawn.
func _idle_frames(main: Main, count: int) -> void:
	for i: int in count:
		_frame(main, 0)
		await get_tree().process_frame


## The top of the button bar, less the frame's gap: where a window must end.
func _floor(main: Main) -> float:
	return main.ui.bar.rect_in(main.ui.room()).position.y - HudFrame.FRAME_GAP


## Every label on show under [param node].
func _words_under(node: Node) -> Array[Label]:
	var found: Array[Label] = []
	_labels(node, found)
	var with_text: Array[Label] = []
	for label: Label in found:
		if not label.text.is_empty():
			with_text.append(label)
	return with_text


## True when a vertical scroll bar shows anywhere in [param window].
func _scrolls(window: UiWindow) -> bool:
	for found: Node in window.find_children("*", "ScrollContainer", true, false):
		if (found as ScrollContainer).get_v_scroll_bar().visible:
			return true
	return false


## A report with something in every row, and gold and two resources gathered.
func _report(party: Party) -> AwayReport:
	var report := AwayReport.new()
	report.seconds = 7200.0
	report.gold_gained = 1234
	report.resources_gained = {GLOWCAPS: 12, CLAY: 30} as Dictionary[StringName, int]
	report.area_before = &"mossy_hollow"
	report.area_after = &"mossy_hollow"
	report.depth_before = 3
	report.depth_after = 6
	report.kills = 210
	report.wipes = 1
	report.guardians_slain = 2
	report.deepest_guardian = &"slime_king"
	report.quests_done = 4
	report.quests_missed = 2
	report.most_needed_microskill = &"trapspotter"
	report.upgrades_bought = 3
	for hero: Hero in party.heroes:
		report.levels_gained[hero.id] = 2
	return report


## Where [param label]'s text inks, in global pixels.
static func _ink_rect(label: Label) -> Rect2:
	var at: Rect2 = label.get_global_rect()
	var wide: float = WindowText.ink(label)
	var left: float = at.position.x
	if label.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		left = at.end.x - wide
	return Rect2(left, at.position.y, wide, UiText.LINE_HEIGHT)


## The number a gain's label shows: "+1,234" is 1234.
static func _count_of(label: Label) -> int:
	return label.text.trim_prefix("+").replace(",", "").to_int()


# --- R1 ------------------------------------------------------------------------


func test_r1_the_journal() -> void:
	var main: Main = _main(ROOM_LARGE)
	var journal: Journal = main.hud.journal
	assert_eq(journal.count(), 0, "setup: nothing written yet")
	var window: UiWindow = await _open_alone(main, UiRoot.JOURNAL)
	var view: JournalView = window.content as JournalView
	# Empty: an illustrated book and a soft line, and the window no taller than it with its chrome.
	var empty: Label = view.empty_label()
	assert_true(empty.is_visible_in_tree(), "the empty line shows")
	assert_eq(empty.text, "Your party's story begins with its first adventure.", "its words")
	assert_eq(_colour(empty), _ui(&"soft"), "in soft")
	assert_eq(view.size.y, float(44 + JournalView.RULE_GAP + UiText.LINE_HEIGHT), "book and line")
	assert_eq(window.size.y, ceilf(window.get_combined_minimum_size().y), "the window no taller")
	assert_false(_scrolls(window), "no scroll bar")
	var empty_tall: float = window.size.y
	# Four entries, one of each colour.
	var knight: Hero = main.simulation.party.heroes[0]
	var tick: int = main.simulation.tick
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.LEVEL_UP, tick, -1, knight.id, 9))
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.PARTY_WIPED, tick, -1, -1, 0))
	journal.write("The party found a thing")
	journal.announce("The party looks about")
	await _lay_out(main)
	assert_eq(journal.count(), 4, "setup: four entries")
	assert_eq(view.shown_lines(), journal.lines(), "newest first, as the journal keeps them")
	assert_false(empty.is_visible_in_tree(), "the empty line goes")
	# Newest first: the announcement, the find, the wipe, the level.
	var markers: Array[StringName] = [&"bone", &"gold", &"soft", ClassTint.of(knight)]
	var sentences: Array[StringName] = [&"bone", &"bone", &"soft", &"bone"]
	for i: int in 4:
		var what: String = journal.sentence_of(i)
		var row: Control = view.row(i)
		var marker: JournalView.StoryIcon = view.marker(i)
		assert_not_null(marker, "%s: a marker" % what)
		if marker == null:
			continue
		assert_true(marker.is_visible_in_tree(), "%s: the marker shows" % what)
		assert_eq(marker.size, Vector2(9, 9), "%s: story icon" % what)
		assert_eq(marker.color, _ui(markers[i]), "%s: the marker %s" % [what, markers[i]])
		var sentence: Label = view.sentence_label(i)
		assert_eq(sentence.text, journal.sentence_of(i), "%s: the sentence" % what)
		assert_eq(
			_colour(sentence), _ui(sentences[i]), "%s: the sentence %s" % [what, sentences[i]]
		)
		assert_ne(sentence.get_theme_font(&"font"), _bold_font, "%s: plain" % what)
		assert_eq(_words_under(sentence), [] as Array[Label], "%s: nothing over it" % what)
		assert_lt(
			marker.get_global_rect().end.x,
			sentence.get_global_rect().position.x,
			"%s: the marker at its left" % what
		)
		var time: Label = view.time_label(i)
		assert_eq(time.text, journal.time_of(i), "%s: when" % what)
		assert_eq(_colour(time), _ui(&"faint"), "%s: when, faint" % what)
		var when: Rect2 = _ink_rect(time)
		assert_almost_eq(
			when.end.x, row.get_global_rect().end.x, 1.5, "%s: when, at the right" % what
		)
		assert_gt(when.position.x, _ink_rect(sentence).end.x, "%s: after the sentence" % what)
	# A hairline between entries, none over the first.
	var first_rule: ColorRect = view.rule_above(0)
	assert_true(first_rule == null or not first_rule.is_visible_in_tree(), "none over the newest")
	for i: int in range(1, 4):
		var rule: ColorRect = view.rule_above(i)
		assert_not_null(rule, "a hairline over entry %d" % i)
		if rule == null:
			continue
		assert_true(rule.is_visible_in_tree(), "%d: it shows" % i)
		assert_eq(rule.color, _ui(&"edge"), "%d: edge" % i)
		assert_eq(rule.size.y, 1.0, "%d: a pixel tall" % i)
		assert_gte(rule.get_global_rect().position.y, view.row(i - 1).get_global_rect().end.y)
		assert_lte(rule.get_global_rect().end.y, view.row(i).get_global_rect().position.y)
	assert_gt(window.size.y, empty_tall, "the window grew with its entries")
	assert_false(_scrolls(window), "four entries: no scroll bar")
	# Many entries: it grows to the bar, then scrolls.
	for i: int in Journal.CAPACITY:
		journal.write("Line number %d" % i)
	await _lay_out(main)
	assert_true(_scrolls(window), "a full journal scrolls")
	var bottom: float = window.get_global_rect().end.y
	assert_lte(bottom, _floor(main) + 0.5, "the window ends above the bar")
	assert_gt(bottom, _floor(main) - UiText.LINE_HEIGHT, "having grown to it")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_orders() -> void:
	var main: Main = _main(ROOM_LARGE)
	mouse_move(NOWHERE_WORLD)
	var window: UiWindow = await _open_alone(main, UiRoot.ORDERS)
	var orders: OrdersPanel = window.content as OrdersPanel
	var expedition: Expedition = main.simulation.expedition
	var current: Array[int] = [expedition.pace, expedition.guardian_order, expedition.side_paths]
	for order: int in OrdersPanel.ORDER_NAMES.size():
		var name_label: Label = orders.name_labels[order]
		var what: String = name_label.text
		assert_eq(name_label.get_theme_font(&"font"), _bold_font, "%s: the name bold" % what)
		assert_eq(_colour(name_label), _ui(&"bone"), "%s: the name bone" % what)
		var buttons: Array = orders.choice_buttons[order]
		for value: int in buttons.size():
			var button: UiButton = buttons[value]
			assert_eq(button.lit, value == current[order], "%s: only the chosen lit" % button.text)
			if value == current[order]:
				assert_eq(button.look(), &"chosen", "%s: drawn chosen" % button.text)
			# What every choice does is on its card, chosen or not; the chosen one is framed.
			var card: OrdersPanel.OrderCard = button as OrdersPanel.OrderCard
			var does: String = OrdersPanel.DOES[order][value]
			assert_eq(card.does, does, "%s: what it does" % button.text)
			var under: Rect2 = card.does_rect()
			assert_true(Rect2(Vector2.ZERO, card.size).encloses(under), "%s: on it" % button.text)
			assert_gt(
				under.position.y, card.name_rect().position.y, "%s: under its name" % card.text
			)
			var framed: Rect2 = Rect2(Vector2.ZERO, card.size) if card.lit else Rect2()
			assert_eq(card.frame_drawn, framed, "%s: framed only when chosen" % button.text)
		var meaning: Label = orders.line_labels[order]
		assert_eq(meaning.text, OrdersPanel.ASKS[order], "%s: what the row decides" % what)
		assert_eq(_colour(meaning), _ui(&"soft"), "%s: the meaning soft" % what)
		assert_ne(meaning.get_theme_font(&"font"), _bold_font, "%s: plain" % what)
		var last: Control = buttons[buttons.size() - 1]
		assert_gt(
			last.get_global_rect().position.y,
			meaning.get_global_rect().end.y,
			"%s: the explanation above the illustrated choices" % what
		)
	# A hairline between each two rows.
	assert_eq(orders.rules.size(), OrdersPanel.ORDER_NAMES.size() - 1, "a hairline between rows")
	for i: int in orders.rules.size():
		var rule: ColorRect = orders.rules[i]
		assert_eq(rule.color, _ui(&"edge"), "edge")
		assert_eq(rule.size.y, 1.0, "a pixel tall")
		assert_gte(rule.get_global_rect().position.y, orders.name_labels[i].get_global_rect().end.y)
		assert_lte(
			rule.get_global_rect().end.y, orders.name_labels[i + 1].get_global_rect().position.y
		)
	# The meaning follows the mouse to the choice it points at, and back.
	var pace: int = PartyOrders.PACE
	var other: int = (current[pace] + 1) % OrdersPanel.PACE_NAMES.size()
	var pointed: UiButton = orders.choice_buttons[pace][other]
	mouse_move(main.ui.ui_to_world(pointed.get_global_rect().get_center()))
	await _lay_out(main)
	assert_eq(orders.line_labels[pace].text, _meaning(pace, other), "the pointed one's")
	assert_false(pointed.lit, "pointing chooses nothing")
	mouse_move(NOWHERE_WORLD)
	await _lay_out(main)
	assert_eq(orders.line_labels[pace].text, OrdersPanel.ASKS[pace], "and back")
	# A change presses the button; nothing else moves.
	var placed: Array[Rect2] = []
	var controls: Array[Control] = []
	_controls(orders, controls)
	for control: Control in controls:
		placed.append(control.get_global_rect())
	_click_on(main, pointed)
	_frame(main, 1)
	mouse_move(NOWHERE_WORLD)
	await _lay_out(main)
	assert_eq(main.simulation.expedition.pace, other, "the order changed")
	assert_true(pointed.lit, "its button lit")
	assert_false((orders.choice_buttons[pace][current[pace]] as UiButton).lit, "the old one not")
	assert_eq(orders.line(pace), _meaning(pace, other), "its meaning")
	for i: int in controls.size():
		assert_eq(controls[i].get_global_rect(), placed[i], "%s stays put" % controls[i].name)


# --- R3 ------------------------------------------------------------------------


func test_r3_help() -> void:
	var main: Main = _main(ROOM_LARGE)
	var window: UiWindow = await _open_alone(main, UiRoot.HELP)
	var help: HelpPanel = window.content as HelpPanel
	for text: String in ["The idea", "Keys"]:
		var heading: Label = help.heading(text)
		assert_not_null(heading, "a heading %s" % text)
		if heading == null:
			continue
		assert_eq(heading.get_theme_font(&"font"), _bold_font, "%s: bold" % text)
		assert_eq(_colour(heading), _ui(&"soft"), "%s: soft" % text)
		var rule: ColorRect = help.rule_after(heading)
		assert_not_null(rule, "%s: a hairline after it" % text)
		if rule == null:
			continue
		assert_eq(rule.color, _ui(&"edge"), "%s: edge" % text)
		assert_eq(rule.size.y, 1.0, "%s: a pixel tall" % text)
		assert_gte(rule.get_global_rect().position.y, heading.get_global_rect().end.y - 1.0)
	assert_eq(help.idea_labels.size(), HelpPanel.IDEA.size(), "a label a line of the idea")
	for i: int in help.idea_labels.size():
		var line: Label = help.idea_labels[i]
		assert_eq(line.text, HelpPanel.IDEA[i], "the idea's line")
		assert_eq(_colour(line), _ui(&"bone"), "bone")
		assert_ne(line.get_theme_font(&"font"), _bold_font, "plain")
	assert_not_null(help.footer_label, "the closing line")
	if help.footer_label != null:
		assert_eq(help.footer_label.text, HelpPanel.FOOTER, "its words")
		assert_eq(_colour(help.footer_label), _ui(&"soft"), "soft")
		assert_ne(help.footer_label.get_theme_font(&"font"), _bold_font, "plain")
	# Every key, as its list gives them: a cap with its key, then what it does.
	var entries: Array[Array] = KeyBook.entries()
	var keys: Array[String] = []
	for entry: Array in entries:
		keys.append(str(entry[0]))
	assert_eq(help.keys_drawn, keys, "a cap drawn for every key, in the list's order")
	assert_eq(help.caps_drawn.size(), entries.size(), "and only those")
	assert_eq(help.does_labels.size(), entries.size(), "what each does")
	assert_eq(help.key_rows.size(), entries.size(), "a row each")
	if help.caps_drawn.size() != entries.size() or help.key_rows.size() != entries.size():
		return
	var columns: Dictionary[float, bool] = {}
	var drawn_on: Control = help.get_node(^"Scroll/Body/Keys") as Control
	for i: int in entries.size():
		var what: String = keys[i]
		var row: Control = help.key_rows[i]
		assert_eq(row.size.y, float(UiTheme.BUTTON_HEIGHT - 4), "%s: the row's height" % what)
		columns[row.get_global_rect().position.x] = true
		var cap: Rect2 = help.caps_drawn[i]
		cap.position += drawn_on.get_global_rect().position
		var wide: float = UiText.width(keys[i]) - UiText.SPACING + 2.0 * (UiButton.CAP_PAD + 1)
		assert_eq(cap.size, Vector2(wide, UiText.LINE_HEIGHT + 2), "%s: a cap round its key" % what)
		assert_true(row.get_global_rect().grow(0.5).encloses(cap), "%s: the cap in its row" % what)
		var does: Label = help.does_labels[i]
		assert_eq(does.text, str(entries[i][1]), "%s: what it does" % what)
		assert_eq(_colour(does), _ui(&"bone"), "%s: in bone" % what)
		assert_ne(does.get_theme_font(&"font"), _bold_font, "%s: plain" % what)
		assert_gt(does.get_global_rect().position.x, cap.end.x, "%s: after its cap" % what)
		assert_true(row.get_global_rect().grow(0.5).encloses(does.get_global_rect()), "in the row")
	assert_eq(columns.size(), 2, "two columns")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_away_report_counts_up() -> void:
	var party: Party = Simulation.new(Main.SIMULATION_SEED).party
	var report: AwayReport = _report(party)
	# The story hands the gains over as numbers, in the purse's order; they leave its rows.
	var expected_ids: Array[StringName] = [AwayStory.GOLD]
	var expected_counts: Array[int] = [1234]
	for id: StringName in Content.resource_ids():
		if report.resources_gained.get(id, 0) > 0:
			expected_ids.append(id)
			expected_counts.append(report.resources_gained[id])
	var ids: Array[StringName] = []
	var counts: Array[int] = []
	for gain: AwayStory.Gain in AwayStory.gains(report):
		ids.append(gain.id)
		counts.append(gain.count)
	assert_eq(ids, expected_ids, "gold, then each resource gathered")
	assert_eq(counts, expected_counts, "their counts")
	for row: AwayStory.Row in AwayStory.rows(report, party):
		assert_false(row.label in ["Gold", "Gathered"], "%s: not among the rows" % row.label)
	# The window: the headline, the rows, the gains counting up as it opens.
	UiWindow.eases = true
	var away := AwayWindow.new(report, party)
	add_child_autofree(away)
	away.open()
	assert_not_null(away.headline, "a headline")
	if away.headline != null:
		assert_eq(away.headline.text, "Away 2h 0m", "how long away")
		assert_eq(away.headline.get_theme_font(&"font"), _bold_font, "bold")
		assert_eq(_colour(away.headline), _ui(&"bone"), "bone")
	assert_gt(away.labels.size(), 5, "setup: the rows")
	for i: int in away.labels.size():
		assert_eq(_colour(away.labels[i]), _ui(&"soft"), "%s: soft" % away.labels[i].text)
		if not away.values[i].text.is_empty():
			assert_eq(_colour(away.values[i]), _ui(&"bone"), "%s: bone" % away.values[i].text)
	assert_eq(away.gain_labels.size(), expected_ids.size(), "a count a gain")
	assert_eq(away.gain_icons.size(), expected_ids.size(), "an icon a gain")
	if away.gain_labels.size() != expected_ids.size() or away.gain_icons.size() != ids.size():
		return
	var coin: Texture2D = PixelSheet.load_sheet(HudFrame.ICONS_PATH).part(&"coin")
	assert_eq(away.gain_icons[0].texture, coin, "the gold's coin")
	for i: int in range(1, expected_ids.size()):
		assert_eq(away.gain_icons[i].texture, ResourceIcon.texture(expected_ids[i]), "its icon")
	for label: Label in away.gain_labels:
		assert_eq(_count_of(label), 0, "from zero")
	for i: int in 3:
		away.advance(0.1)
	for i: int in expected_ids.size():
		var shown: int = _count_of(away.gain_labels[i])
		assert_between(shown, 1, expected_counts[i] - 1, "%s: a middle value" % expected_ids[i])
	for i: int in 3:
		away.advance(0.1)
	for i: int in expected_ids.size():
		assert_eq(_count_of(away.gain_labels[i]), expected_counts[i], "%s: in full" % ids[i])
	assert_eq(away.gain_labels[0].text, "+1,234", "as the story words gold")
	assert_true(away.close_button_bottom.offers, "the button offers")
	assert_eq(away.close_button_bottom.look(), &"offers", "drawn offering")
	# Closed halfway, it snaps to rest.
	var halted := AwayWindow.new(report, party)
	add_child_autofree(halted)
	halted.open()
	halted.advance(0.1)
	halted.close()
	halted.ease_by(1.0)
	for i: int in expected_ids.size():
		assert_eq(_count_of(halted.gain_labels[i]), expected_counts[i], "hidden: at rest")
	# With eases off, at once.
	UiWindow.eases = false
	var still := AwayWindow.new(report, party)
	add_child_autofree(still)
	still.open()
	for i: int in expected_ids.size():
		assert_eq(_count_of(still.gain_labels[i]), expected_counts[i], "eases off: at once")


# --- R5 ------------------------------------------------------------------------


func test_r5_sized_to_what_they_hold() -> void:
	for room: Vector2i in [ROOM_LARGE, ROOM_SMALL]:
		var main: Main = _main(room)
		for i: int in 6:
			main.hud.journal.write("The party did thing %d" % i)
		for id: StringName in [UiRoot.JOURNAL, UiRoot.ORDERS, UiRoot.HELP]:
			var window: UiWindow = await _open_alone(main, id)
			var what: String = "%s, %s" % [room, id]
			_check_fit(main, window, _last_row(window), room, what)
			assert_lte(
				window.get_global_rect().end.y, _floor(main) + 0.5, "%s: above the bar" % what
			)
		# The journal full: it scrolls, above the bar.
		for i: int in Journal.CAPACITY:
			main.hud.journal.write("Line %d" % i)
		var journal: UiWindow = await _open_alone(main, UiRoot.JOURNAL)
		assert_true(_scrolls(journal), "%s: a full journal scrolls" % room)
		assert_lte(journal.get_global_rect().end.y, _floor(main) + 0.5, "%s: above the bar" % room)
		# The away report.
		for other: StringName in main.ui.windows.ids():
			main.ui.windows.close_window(other)
		var away: AwayWindow = main.ui.show_away(
			_report(main.simulation.party), main.simulation.party
		)
		await _lay_out(main)
		_check_fit(main, away, away.close_button_bottom, room, "%s, away" % room)
		main.free()


func test_r5_help_whole_at_the_smaller_room() -> void:
	var main: Main = _main(ROOM_SMALL)
	var window: UiWindow = await _open_alone(main, UiRoot.HELP)
	var help: HelpPanel = window.content as HelpPanel
	assert_false(_scrolls(window), "help whole, no scroll bar")
	var foot: Rect2 = help.footer_label.get_global_rect()
	assert_true(window.get_global_rect().encloses(foot), "its closing line whole")
	assert_lte(window.get_global_rect().end.y, _floor(main) + 0.5, "above the bar")
	main.free()


func test_r5_a_window_dragged_low_keeps_its_rows() -> void:
	var main: Main = _main(ROOM_LARGE)
	for i: int in 20:
		main.hud.journal.write("The party did thing %d" % i)
	for id: StringName in [UiRoot.JOURNAL, UiRoot.HELP]:
		var window: UiWindow = await _open_alone(main, id)
		var scroll: ScrollContainer = _scroll_of(window)
		var at_home: float = scroll.size.y
		assert_gt(at_home, 3.0 * UiText.LINE_HEIGHT, "%s: setup: taller than three lines" % id)
		# Dragged to the middle: it refits to the room left above the bar as the drag ends.
		var middle: float = _floor(main) - window.size.y / 2.0 - window.position.y
		_drag(main.ui, window, Vector2(0.0, middle))
		await _lay_out(main)
		assert_lte(
			window.get_global_rect().end.y, _floor(main) + 0.5, "%s: refits above the bar" % id
		)
		assert_true(_scrolls(window), "%s: and scrolls" % id)
		# Dragged lower than three lines above the bar: as tall as at its default place.
		var low: float = _floor(main) - 20.0 - window.position.y
		_drag(main.ui, window, Vector2(0.0, low))
		await _lay_out(main)
		window.close()
		await _lay_out(main)
		if id == UiRoot.JOURNAL:
			main.hud.journal.write("The party did one thing more")
		main.ui.windows.open_window(id)
		await _lay_out(main)
		assert_gt(window.position.y, _floor(main) - 3.0 * UiText.LINE_HEIGHT, "%s: setup: low" % id)
		var near_home: float = at_home + (16.0 if id == UiRoot.JOURNAL else 0.0)
		assert_almost_eq(scroll.size.y, near_home, 0.5, "%s: low, as tall as at home" % id)
	main.free()


func test_r5_a_smaller_room_refits_them() -> void:
	var main: Main = _main(ROOM_LARGE)
	for i: int in Journal.CAPACITY:
		main.hud.journal.write("The party did thing %d" % i)
	main.ui.windows.open_window(UiRoot.JOURNAL)
	main.ui.windows.open_window(UiRoot.HELP)
	await _lay_out(main)
	main.ui.set_room_for_test(ROOM_SMALL)
	await _lay_out(main)
	for id: StringName in [UiRoot.JOURNAL, UiRoot.HELP]:
		var window: UiWindow = _held(main, id)
		assert_true(window.is_open(), "%s: setup: open" % id)
		assert_lte(window.get_global_rect().end.y, _floor(main) + 0.5, "%s: above the bar" % id)
		_check_fit(main, window, _last_row(window), ROOM_SMALL, "%s after the room shrank" % id)
	main.free()


func test_r5_a_long_time_fits_its_column() -> void:
	var main: Main = _main(ROOM_LARGE)
	var knight: Hero = main.simulation.party.heroes[0]
	var long_ago: int = GamePace.ticks_in(123.0 * 3600.0 + 4.0 * 60.0 + 5.0)
	main.world.sim_event.emit(SimEvent.new(SimEvent.Kind.LEVEL_UP, long_ago, -1, knight.id, 9))
	var window: UiWindow = await _open_alone(main, UiRoot.JOURNAL)
	var view: JournalView = window.content as JournalView
	var time: Label = view.time_label(0)
	assert_eq(time.text, "123:04:05", "setup: past a hundred hours")
	var when: Rect2 = _ink_rect(time)
	var sentence: Rect2 = view.sentence_label(0).get_global_rect()
	assert_gte(when.position.x - sentence.end.x, 4.0, "a gap before the time")
	assert_lte(when.end.x, view.row(0).get_global_rect().end.x + 0.5, "the time inside its row")
	assert_true(window.get_global_rect().encloses(when), "and on the window")
	main.free()


## The scroll a fitted window's rows are in.
func _scroll_of(window: UiWindow) -> ScrollContainer:
	var journal: JournalView = window.content as JournalView
	if journal != null:
		return journal.scroll
	return (window.content as HelpPanel).scroll


## The last row of the window: the journal's oldest entry, the orders' last line, help's closing
## line.
func _last_row(window: UiWindow) -> Control:
	var journal: JournalView = window.content as JournalView
	if journal != null:
		return journal.row(journal.shown_lines().size() - 1)
	var orders: OrdersPanel = window.content as OrdersPanel
	if orders != null:
		return orders.choice_buttons[orders.choice_buttons.size() - 1][0] as Control
	var help: HelpPanel = window.content as HelpPanel
	return help.footer_label


## At 1280x720 no more than a line of empty space under [param last]; in either room every word
## whole in [param window], or a scroll bar.
func _check_fit(main: Main, window: UiWindow, last: Control, room: Vector2i, what: String) -> void:
	var rect: Rect2 = window.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, main.ui.room()).encloses(rect), "%s: in the room" % what)
	if room == ROOM_LARGE and last != null:
		var under: float = rect.end.y - last.get_global_rect().end.y
		assert_lte(
			under, float(UiText.LINE_HEIGHT), "%s: %d pixels under its last row" % [what, under]
		)
		assert_false(_scrolls(window), "%s: room enough, no scroll bar" % what)
	var cut: Array[String] = []
	for label: Label in _words_under(window.content):
		if not rect.grow(0.5).encloses(label.get_global_rect()):
			cut.append(label.text)
	assert_true(cut.is_empty() or _scrolls(window), "%s: cut with no scroll bar: %s" % [what, cut])


# --- R6 ------------------------------------------------------------------------


func test_r6_still_windows_draw_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	mouse_move(NOWHERE_WORLD)
	for i: int in 5:
		main.hud.journal.write("The party did thing %d" % i)
	for id: StringName in [UiRoot.JOURNAL, UiRoot.ORDERS, UiRoot.HELP]:
		var window: UiWindow = await _open_alone(main, id)
		await _idle_frames(main, 5)
		var drawn: Array[int] = [0]
		var counted: int = _count_draws(window, drawn)
		await _idle_frames(main, 60)
		assert_gt(counted, 5, "%s: setup: its pieces counted" % id)
		assert_eq(drawn[0], 0, "%s: 60 quiet frames draw nothing" % id)
	for other: StringName in main.ui.windows.ids():
		main.ui.windows.close_window(other)
	var away: AwayWindow = main.ui.show_away(_report(main.simulation.party), main.simulation.party)
	await _lay_out(main)
	await _idle_frames(main, 5)
	var away_drawn: Array[int] = [0]
	_count_draws(away, away_drawn)
	await _idle_frames(main, 60)
	assert_true(away.is_open(), "setup: the report still up")
	assert_eq(away_drawn[0], 0, "the away report: 60 quiet frames draw nothing")


## Counts into [param drawn] every draw of [param window] and of everything in it; returns how
## many pieces it counts.
func _count_draws(window: UiWindow, drawn: Array[int]) -> int:
	var items: Array[Node] = window.find_children("*", "CanvasItem", true, false)
	items.append(window)
	for item: Node in items:
		(item as CanvasItem).draw.connect(func() -> void: drawn[0] += 1)
	return items.size()
