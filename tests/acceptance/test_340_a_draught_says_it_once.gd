extends WorksFixture
## Acceptance tests for specs/340-a-draught-says-it-once/spec.md, one per requirement.

const ROOMS: Array[Vector2i] = [ROOM_LARGE, ROOM_SMALL]
const APOTHECARY: StringName = &"apothecary"
const OLD_CRYPT: StringName = &"old_crypt"
const TONIC: StringName = &"tonic"
const KEEN: StringName = &"keen_draught"
const GIVES: Array[String] = [
	"Damage and healing +10% for 2 h 40 min",
	"Maximum health +10% for 2 h 40 min",
	"Gold +5% for 2 h 40 min",
	"XP +15% for 2 h 40 min",
]
## A batch in hand no test plays through.
const BATCH_LONG: int = 1_000_000


## The Draughts panel open in [param main] with [param tonics] in store and none poured, its
## apothecary's batch [param batch_ticks] ticks from done.
func _panel_open(main: Main, tonics: int, batch_ticks: int = BATCH_LONG) -> DraughtsPanel:
	main.simulation.works.restore_workshop(APOTHECARY, 1, 1, batch_ticks, 0)
	main.simulation.works.restore_material(TONIC, tonics)
	var tab: WorksTab = await _open_tab(main)
	tab.choose(DraughtsPanel.ID)
	await _shown_still(main)
	return tab.draughts_panel()


func _shown_still(main: Main) -> void:
	for i: int in 2:
		_frame(main, 0)
		await _frames()


func _store_tonics(main: Main, tonics: int) -> void:
	main.simulation.works.restore_material(TONIC, tonics)
	await _shown_still(main)


func _run_keen(main: Main, real_seconds: float) -> void:
	main.simulation.draughts.restore(KEEN, GamePace.ticks_in(real_seconds))
	await _shown_still(main)


func _seen_words(panel: DraughtsPanel) -> Array[String]:
	var labels: Array[Label] = []
	_labels(panel, labels)
	var said: Array[String] = []
	for label: Label in labels:
		said.append(label.text)
	return said


func _none_begins(panel: DraughtsPanel, start: String, what: String) -> void:
	var said: Array[String] = _seen_words(panel)
	assert_gt(said.size(), 8, "(%s: the panel's words)" % what)
	for words: String in said:
		assert_false(words.begins_with(start), "%s: '%s'" % [what, words])


# --- R1 ------------------------------------------------------------------------


func test_r1_your_tonics_are_in_the_heading() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _works_game(room, [OLD_CRYPT])
		var sim: Simulation = main.simulation
		var panel: DraughtsPanel = await _panel_open(main, 1, 2)
		assert_not_null(panel.store_icon, "%s: a picture" % room)
		if panel.store_icon == null:
			return
		var row: WorkshopRows = main.hud.shop.works.workshop_panel(APOTHECARY).rows
		assert_true(panel.store_icon.is_visible_in_tree(), "the picture shows")
		assert_same(panel.store_icon.texture, TradeWords.icon(TONIC), "the tonic's")
		assert_eq(
			panel.store_icon.custom_minimum_size,
			row.store_icon.custom_minimum_size,
			"the row's size"
		)
		_says(panel.store_label, "1 tonic", UiColours.BONE, "one in store")
		var heading: Rect2 = panel.heading.get_global_rect()
		var icon: Rect2 = panel.store_icon.get_global_rect()
		var number: Rect2 = panel.store_label.get_global_rect()
		assert_between(icon.position.x - heading.end.x, 0.0, 16.0, "the picture beside Draughts")
		assert_between(number.position.x - icon.end.x, 0.0, 12.0, "and its number after it")
		for part: Rect2 in [icon, number]:
			assert_almost_eq(part.get_center().y, heading.get_center().y, 1.5, "on its line")
		_none_begins(panel, "In store", "%s" % room)
		# Brewed, then poured.
		_frame(main, 3)
		var brewed: int = 1 + Content.workshop(APOTHECARY).amount
		assert_eq(sim.works.material(TONIC), brewed, "(a batch brewed)")
		assert_eq(panel.store_label.text, "%d tonics" % brewed, "brewed: the number moves")
		await _store_tonics(main, 18)
		_click(main, panel.pour_buttons[0])
		_frame(main, 1)
		assert_eq(sim.draughts.running(), KEEN, "(poured)")
		assert_eq(panel.store_label.text, "6 tonics", "poured: the number moves")
		_none_begins(panel, "In store", "%s, one running" % room)
		main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_a_price_is_a_price() -> void:
	var bone: Color = UiColours.colour(UiColours.BONE)
	for room: Vector2i in ROOMS:
		var main: Main = _works_game(room, [OLD_CRYPT])
		var panel: DraughtsPanel = await _panel_open(main, 0)
		var tips: UiTip = main.hud.shop.tip
		for held: int in [0, 3, 12]:
			await _store_tonics(main, held)
			var short: bool = held < 12
			for i: int in 4:
				var button: DraughtsPanel.PourButton = panel.pour_buttons[i]
				var what: String = "%s, %d held, draught %d" % [room, held, i]
				assert_eq(button.words_drawn, "%d/12" % held if short else "12", what)
				assert_eq(button.text, "", "%s: no words beside the price" % what)
				assert_eq(button.disabled, short, "%s: off while short" % what)
				assert_eq(button.offers, not short, "%s: gold once it can be paid" % what)
				var ink: Color = bone if short else UiColours.colour(UiColours.GOLD)
				assert_eq(button.part.ink_drawn, ink, "%s: its tone" % what)
				assert_eq(button.part.tint_drawn, Color.WHITE, "%s: its picture whole" % what)
				assert_true(button.part.picture_drawn.has_area(), "%s: the tonic's picture" % what)
				assert_true(
					Rect2(Vector2.ZERO, button.size).grow(-1.0).encloses(button.part.picture_drawn),
					"%s: inside" % what
				)
				tips.point_at(button.get_global_rect().get_center())
				tips.advance(UiTip.DELAY + 0.05)
				var said: String = tips.shown_text().replace("\n", " ")
				assert_string_contains(said, "for 12 tonics")
				var note: String = tips.note_label.text if tips.note_label.visible else ""
				var missing: String = "Needs %d more tonics." % (12 - held) if short else ""
				assert_eq(note, missing, "%s: the tooltip says what is missing" % what)
				tips.point_at(UiTip.NOWHERE)
				tips.advance(0.0)
			_none_begins(panel, "Needs", "%s, %d held" % [room, held])
		main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_no_bar_with_nothing_running() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _works_game(room, [OLD_CRYPT])
		var panel: DraughtsPanel = await _panel_open(main, 30)
		_says(panel.running_label, "None poured", UiColours.SOFT, "none")
		assert_false(panel.bar.is_visible_in_tree(), "%s: no bar" % room)
		var right: float = panel.running_label.get_global_rect().end.x
		assert_almost_eq(right, panel.get_global_rect().end.x, 1.0, "at the right")
		main.simulation.draughts.restore(KEEN, floori(Content.draught(KEEN).ticks() / 2.0))
		_frame(main, 0)
		await _frames()
		assert_almost_eq(panel.bar.fraction, 0.5, 0.01, "right as it is first seen")
		await _shown_still(main)
		assert_true(panel.bar.is_visible_in_tree(), "%s: one running: its bar" % room)
		assert_gt(panel.bar.size.x, 100.0, "with its room")
		assert_eq(panel.bar.fill, &"ember", "in its colour")
		assert_string_starts_with(panel.running_label.text, "Keen draught, ")
		assert_gte(
			panel.running_label.get_global_rect().position.x,
			panel.bar.get_global_rect().end.x,
			"before its words"
		)
		main.simulation.draughts.restore(&"", 0)
		await _shown_still(main)
		assert_false(panel.bar.is_visible_in_tree(), "%s: over: no bar" % room)
		main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_the_warning_comes_when_it_applies() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _works_game(room, [OLD_CRYPT])
		var panel: DraughtsPanel = await _panel_open(main, 30)
		assert_does_not_have(_seen_words(panel), DraughtsPanel.ENDS, "none poured: no warning")
		_click(main, panel.pour_buttons[0])
		_frame(main, 1)
		await _shown_still(main)
		assert_eq(main.simulation.draughts.running(), KEEN, "(poured)")
		_says(panel.ends_label, DraughtsPanel.ENDS, UiColours.SOFT, "one running")
		main.simulation.draughts.restore(KEEN, 1)
		_frame(main, 1)
		await _shown_still(main)
		assert_eq(main.simulation.draughts.running(), &"", "(run out)")
		assert_does_not_have(_seen_words(panel), DraughtsPanel.ENDS, "run out: no warning")
		main.free()


# --- R5 ------------------------------------------------------------------------


func test_r5_nothing_else_moves() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _works_game(room, [OLD_CRYPT])
		var panel: DraughtsPanel = await _panel_open(main, 30)
		var places: Array[Rect2] = _row_places(panel)
		_whole(main, panel, "%s, none poured" % room)
		await _store_tonics(main, 3)
		assert_eq(_row_places(panel), places, "%s: short: no row moves" % room)
		_whole(main, panel, "%s, short" % room)
		await _run_keen(main, 159.0 * 60.0)
		assert_eq(_row_places(panel), places, "%s: one running: no row moves" % room)
		_whole(main, panel, "%s, short, one running" % room)
		await _store_tonics(main, 12_345)
		assert_eq(_row_places(panel), places, "%s: a full store: no row moves" % room)
		_whole(main, panel, "%s, a full store, one running" % room)
		for i: int in 4:
			assert_eq(panel.gives_labels[i].text, GIVES[i], "what it does and how long")
		main.free()


## Where every draught's picture, name, effect and button stand.
func _row_places(panel: DraughtsPanel) -> Array[Rect2]:
	var places: Array[Rect2] = []
	for i: int in 4:
		for part: Control in [
			panel.pictures[i], panel.name_labels[i], panel.gives_labels[i], panel.pour_buttons[i]
		]:
			places.append(part.get_global_rect())
	return places


## Every word of [param panel] and every button is inside the page, which does not scroll, and no
## two words meet.
func _whole(main: Main, panel: DraughtsPanel, what: String) -> void:
	var scroll: ScrollContainer = main.hud.shop.works_scroll
	assert_false(scroll.get_v_scroll_bar().visible, "%s: no scroll" % what)
	var page: Rect2 = scroll.get_global_rect().grow(0.01)
	for button: DraughtsPanel.PourButton in panel.pour_buttons:
		assert_true(page.encloses(button.get_global_rect()), "%s: a button whole" % what)
	var labels: Array[Label] = []
	_labels(panel, labels)
	for i: int in labels.size():
		var ink: Rect2 = _ink_rect(labels[i])
		assert_true(page.encloses(ink), "%s: '%s' whole" % [what, labels[i].text])
		for j: int in i:
			assert_false(
				ink.intersects(_ink_rect(labels[j])),
				"%s: '%s' over '%s'" % [what, labels[i].text, labels[j].text]
			)
