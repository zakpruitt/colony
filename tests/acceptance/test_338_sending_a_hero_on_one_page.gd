extends CampFixture
## Acceptance tests for specs/338-sending-a-hero-on-one-page/spec.md, one per requirement (R1's in
## two parts). R5 is the older suites', 254 and 267 among them.

const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const CRYPT: StringName = &"old_crypt"
const TRIP: StringName = &"short_trip"
const BENCH: Array[StringName] = [&"ranger", &"bard", &"tinker", &"witch_doctor"]
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const CRYPT_KNACK: String = "The Witch Doctor has a knack for the Old Crypt: a quarter more."
## Real seconds left that read [constant LEFT_WORDS].
const LEFT: float = 4365.0
const LEFT_WORDS: String = "1 h 13 min"
## Real seconds left whose words are the widest a trip has: 10 h 59 min.
const LONGEST: float = 39540.0

# --- Helpers -------------------------------------------------------------------


## The Heroes tab in [param room] with [constant BENCH] at Camp and every area open but
## [param closed].
func _four_at_camp(room: Vector2i, closed: StringName = &"") -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		if area != closed:
			sim.expedition.travel.open[area] = true
	_bench_classes(sim, BENCH)
	for class_id: StringName in BENCH:
		sim.party.artifacts.append(class_id)
	await _camp_on(main, ShopWindow.Page.HEROES)
	return main


## Presses the trip button of the hero at [param place] on the bench, laid out after.
func _press_send(main: Main, place: int) -> void:
	main.hud.shop.heroes.bench_cards[place].trip_button.pressed.emit()
	await _play_still(main)


func _going_shows(tab: RosterTab, shows: bool, what: String) -> void:
	assert_eq(tab.going_heading.is_visible_in_tree(), shows, "%s: the heading" % what)
	assert_eq(tab.field_cards.size(), 4, "%s: setup: four going down" % what)
	for card: RosterCard in tab.field_cards:
		assert_eq(card.is_visible_in_tree(), shows, "%s: %s" % [what, card.class_id])


## Every control on show under [param node] lies inside [param page].
func _all_inside(node: Control, page: Rect2, what: String) -> void:
	var parts: Array[Control] = [node]
	_controls(node, parts)
	for part: Control in parts:
		if part.is_visible_in_tree():
			var at: Rect2 = part.get_global_rect()
			assert_true(page.grow(0.01).encloses(at), "%s: %s %s in %s" % [what, part, at, page])


# --- R1 ------------------------------------------------------------------------


func test_r1_the_bench_and_the_panel_fit() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = await _four_at_camp(room)
		var shop: ShopWindow = main.hud.shop
		var tab: RosterTab = shop.heroes
		_going_shows(tab, true, "%s, closed" % room)
		var places: Array[int] = [0, 1, 2, 3, 3]
		for turn: int in places.size():
			var place: int = places[turn]
			var what: String = "%s, the %s" % [room, BENCH[place]]
			if turn == BENCH.size():
				tab.drop_choice()
				# The others out, the lines on their cards at their longest: the tallest the bench is.
				what += " with the others out"
				for id: int in [10, 11, 12]:
					var ticks: int = GamePace.ticks_in(LONGEST)
					main.simulation.gathering.restore(id, CRYPT, TRIP, ticks, 60, false)
				await _play_still(main)
				assert_string_contains(tab.bench_cards[0].trip_label.text, "\n", "setup: folded")
			await _press_send(main, place)
			assert_true(tab.trip_panel.is_visible_in_tree(), "%s: the panel" % what)
			assert_true(tab.bench_heading.is_visible_in_tree(), "%s: At Camp" % what)
			_going_shows(tab, false, what)
			assert_eq(tab.bench_cards.size(), BENCH.size(), "%s: four at Camp" % what)
			var bar: VScrollBar = shop.heroes_scroll.get_v_scroll_bar()
			assert_lte(bar.max_value, bar.page, "%s: nothing to scroll" % what)
			assert_false(bar.visible, "%s: no scroll bar" % what)
			var page: Rect2 = shop.heroes_scroll.get_global_rect()
			for card: RosterCard in tab.bench_cards:
				_all_inside(card, page, what)
			_all_inside(tab.trip_panel, page, what)
		main.free()


func test_r1_the_party_is_back_however_it_closes() -> void:
	var main: Main = await _four_at_camp(ROOM_SMALL)
	var shop: ShopWindow = main.hud.shop
	var tab: RosterTab = shop.heroes
	var sim: Simulation = main.simulation
	# The Bard collected from its card, so the round's button can send it where it was.
	sim.gathering.restore(11, CLAYPITS, TRIP, 0, 60, true)
	await _play_still(main)
	tab.bench_cards[1].trip_button.pressed.emit()
	_frame(main, 1)
	var again: UiButton = shop.tabs.round_button.button
	var ways: Dictionary[String, Callable] = {
		"Cancel": func() -> void: tab.bench_cards[0].trip_button.pressed.emit(),
		"Esc": func() -> void: _press(main, KEY_ESCAPE),
		"another tab": func() -> void: shop.set_page(ShopWindow.Page.PETS),
		"the window closed": func() -> void: main.ui.windows.close_window(ShopWindow.ID),
		"a swap begun": func() -> void: tab.bench_cards[1].swap_button.pressed.emit(),
		"the colony changed": func() -> void: main.simulation.party.bench.pop_back(),
		"sent": func() -> void: tab.trip_panel.send_buttons[0].pressed.emit(),
		"Send again": func() -> void: again.pressed.emit(),
		"a swap waiting": func() -> void: sim.roster.swap(12, sim.party.heroes[0].id),
	}
	# Whom the panel is open for, by place on the bench: the first but where the way needs another.
	var places: Dictionary[String, int] = {"Send again": 1, "a swap waiting": 2}
	for way: String in ways:
		await _press_send(main, places.get(way, 0) as int)
		_going_shows(tab, false, "%s, before" % way)
		if way == "Send again":
			assert_eq(again.text, CampRound.AGAIN, "setup: the round sends again")
		ways[way].call()
		if way == "Send again":
			_frame(main, 1)
			assert_eq(sim.gathering.state_of(11), Gathering.State.OUT, "setup: the Bard is out")
		await _play_still(main)
		assert_false(tab.trip_panel.is_visible_in_tree(), "%s: closes the panel" % way)
		if shop.is_open() and shop.page() == ShopWindow.Page.HEROES:
			_going_shows(tab, true, "%s, at once" % way)
		await _camp_on(main, ShopWindow.Page.HEROES)
		assert_false(tab.trip_panel.visible, "%s: it stays closed" % way)
		_going_shows(tab, true, way)
		tab.drop_choice()
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_knack_is_its_star() -> void:
	var main: Main = await _four_at_camp(ROOM_SMALL)
	var shop: ShopWindow = main.hud.shop
	var panel: TripPanel = shop.heroes.trip_panel
	await _press_send(main, 3)
	var labels: Array[Label] = []
	_labels(panel, labels)
	assert_gt(labels.size(), 0, "setup: the panel's words")
	for label: Label in labels:
		assert_false(label.text.contains("knack"), "no line of it: %s" % label.text)
	var crypt: int = Content.area_ids().find(CRYPT)
	assert_gt(crypt, 0, "setup: not the first area")
	assert_eq(panel.star_on, crypt, "the star on the Old Crypt")
	assert_true(panel.star_drawn.has_area(), "drawn")
	for i: int in panel.area_buttons.size():
		var button: UiButton = panel.area_buttons[i]
		assert_eq(button.lit, i == crypt, "%s: opens on the knack's area" % button.text)
		var said: String = _camp_tip(main, button)[1]
		assert_eq(said, CRYPT_KNACK if i == crypt else "", "%s: its tip" % button.text)
	var haul: int = main.simulation.gathering.haul_for(13, TRIP, CRYPT)
	assert_eq(
		panel.haul_labels[0].text,
		"about %d %s" % [haul, ResourceIcon.named(&"old_bones", haul)],
		"the hauls are the Old Crypt's"
	)
	main.free()
	# Its area closed: the first open one, and no star.
	main = await _four_at_camp(ROOM_SMALL, CRYPT)
	panel = main.hud.shop.heroes.trip_panel
	await _press_send(main, 3)
	assert_eq(panel.star_on, -1, "no star on a closed area")
	assert_eq(panel.area_buttons.size(), Content.area_ids().size() - 1, "setup: one closed")
	for i: int in panel.area_buttons.size():
		assert_eq(panel.area_buttons[i].lit, i == 0, "the first area chosen")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_a_chance_says_its_number() -> void:
	assert_eq(TripTale.chance_text(0.33), "a find: 33%")
	var main: Main = await _four_at_camp(ROOM_SMALL)
	var panel: TripPanel = main.hud.shop.heroes.trip_panel
	await _press_send(main, 0)
	var chances: Dictionary[String, float] = {}
	var trips: Array[StringName] = Content.trip_ids()
	assert_eq(panel.chance_labels.size(), trips.size(), "a chance a trip")
	for i: int in trips.size():
		var chance: float = Content.trip(trips[i]).find_chance
		var said: String = panel.chance_labels[i].text
		assert_eq(said, "a find: %d%%" % roundi(chance * 100.0), "%s: its percent" % trips[i])
		assert_almost_eq(chance * 100.0, roundf(chance * 100.0), 0.001, "%s: whole" % trips[i])
		assert_false(chances.has(said) and chances[said] != chance, "%s: its own words" % trips[i])
		chances[said] = chance
	main.free()


# --- R4 ------------------------------------------------------------------------


func test_r4_no_loose_times_under_the_fire() -> void:
	var main: Main = await _four_at_camp(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var scene: CampScene = main.hud.shop.campsite
	var ticks: int = GamePace.ticks_in(LEFT)
	sim.gathering.restore(10, CLAYPITS, TRIP, ticks, 60, false)
	sim.gathering.restore(11, CLAYPITS, TRIP, ticks, 60, false)
	sim.gathering.restore(12, CLAYPITS, TRIP, 0, 60, true)
	await _play_still(main)
	var time := RegEx.create_from_string("\\d+ (h|min|s)\\b|\\d:\\d")
	assert_not_null(time.search(LEFT_WORDS), "setup: it finds a time")
	var labels: Array[Label] = []
	_labels(scene, labels)
	assert_gt(labels.size(), 0, "setup: the scene's words")
	for label: Label in labels:
		assert_null(time.search(label.text), "no time in the scene: %s" % label.text)
	for seat: int in 2:
		assert_not_null(scene.pennants[seat], "setup: a pennant at seat %d" % seat)
		assert_eq(scene.names[seat].text, "", "seat %d: nothing under it" % seat)
		assert_true(scene.bars.seats[seat].is_visible_in_tree(), "seat %d: its bar" % seat)
		assert_eq(
			_camp_tip(main, scene.figure_boxes[seat])[1],
			"Gathering in the Claypits. Back in %s." % LEFT_WORDS,
			"seat %d: its tip" % seat
		)
		var card: RosterCard = main.hud.shop.heroes.bench_cards[seat]
		assert_string_ends_with(card.trip_label.text.replace("\n", " "), "back in " + LEFT_WORDS)
	_says(scene.names[2], "60 clay", UiColours.GOLD, "a sack's haul")
	assert_eq(scene.names[3].text, "Witch Doctor", "a figure's name")
	main.free()
