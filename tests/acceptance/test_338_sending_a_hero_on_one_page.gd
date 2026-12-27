extends CampFixture
## Acceptance tests for specs/338-sending-a-hero-on-one-page/spec.md, one per requirement (R1's in
## two parts). R5 is the older suites', 254 and 267 among them.

const CRYPT: StringName = &"old_crypt"
const TRIP: StringName = &"short_trip"
const BENCH: Array[StringName] = [&"tinker", &"mage", &"witch_doctor"]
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
func _all_at_camp(room: Vector2i, closed: StringName = &"") -> Main:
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


## Every row of [param tab] shows, or only the one [param sent] stands in while it is not null.
func _rows_show(tab: RosterTab, sent: RosterCard, what: String) -> void:
	assert_true(tab.going_heading.is_visible_in_tree(), "%s: the heading" % what)
	assert_eq(tab.rows.size(), 4, "%s: setup: four rows" % what)
	for row: RosterRow in tab.rows:
		var shows: bool = sent == null or row.beside.has(sent)
		assert_eq(row.is_visible_in_tree(), shows, "%s: %s" % [what, row.name])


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
		var main: Main = await _all_at_camp(room)
		var shop: ShopWindow = main.hud.shop
		var tab: RosterTab = shop.heroes
		_rows_show(tab, null, "%s, closed" % room)
		var places: Array[int] = [0, 1, 2, 2]
		for turn: int in places.size():
			var place: int = places[turn]
			var what: String = "%s, the %s" % [room, BENCH[place]]
			if turn == BENCH.size():
				tab.close_panel()
				# The others out, the lines on their cards at their longest.
				what += " with the others out"
				for class_id: StringName in BENCH.slice(0, -1):
					give_trip(main.simulation, class_id, GamePace.ticks_in(LONGEST), CRYPT)
				await _play_still(main)
			await _press_send(main, place)
			assert_true(tab.trip_panel.is_visible_in_tree(), "%s: the panel" % what)
			assert_true(tab.bench_heading.is_visible_in_tree(), "%s: At Camp" % what)
			_rows_show(tab, tab.bench_cards[place], what)
			assert_eq(tab.bench_cards.size(), BENCH.size(), "%s: all at Camp" % what)
			var bar: VScrollBar = shop.heroes_scroll.get_v_scroll_bar()
			assert_lte(bar.max_value, bar.page, "%s: nothing to scroll" % what)
			assert_false(bar.visible, "%s: no scroll bar" % what)
			var page: Rect2 = shop.heroes_scroll.get_global_rect()
			for card: RosterCard in tab.bench_cards:
				_all_inside(card, page, what)
			_all_inside(tab.trip_panel, page, what)
		main.free()


func test_r1_the_party_is_back_however_it_closes() -> void:
	var main: Main = await _all_at_camp(ROOM_SMALL)
	var shop: ShopWindow = main.hud.shop
	var tab: RosterTab = shop.heroes
	var sim: Simulation = main.simulation
	# The Mage collected from its card, so the round's button can send it where it was.
	var mage: int = give_trip(sim, &"mage")
	await _play_still(main)
	tab.bench_cards[1].trip_button.pressed.emit()
	_frame(main, 1)
	var again: UiButton = shop.tabs.round_button.button
	var ways: Dictionary[String, Callable] = {
		"Cancel": func() -> void: tab.bench_cards[0].trip_button.pressed.emit(),
		"Esc": func() -> void: _press(main, KEY_ESCAPE),
		"another tab": func() -> void: shop.set_page(ShopWindow.Page.PETS),
		"the window closed": func() -> void: main.ui.windows.close_window(ShopWindow.ID),
		"sent": func() -> void: tab.trip_panel.send_buttons[0].pressed.emit(),
		"Send again": func() -> void: again.pressed.emit(),
		"asked down": func() -> void: tab.bench_cards[2].swap_button.pressed.emit(),
	}
	# Whom the panel is open for, by place on the bench: the first but where the way needs another.
	var places: Dictionary[String, int] = {"Send again": 1, "asked down": 2}
	for way: String in ways:
		var place: int = places.get(way, 0)
		await _press_send(main, place)
		_rows_show(tab, tab.bench_cards[place], "%s, before" % way)
		if way == "Send again":
			assert_eq(again.text, CampRound.AGAIN, "setup: the round sends again")
		ways[way].call()
		if way == "Send again":
			_frame(main, 1)
			assert_eq(sim.gathering.state_of(mage), Gathering.State.OUT, "setup: the Mage is out")
		await _play_still(main)
		assert_false(tab.trip_panel.is_visible_in_tree(), "%s: closes the panel" % way)
		if shop.is_open() and shop.page() == ShopWindow.Page.HEROES:
			_rows_show(tab, null, "%s, at once" % way)
		await _camp_on(main, ShopWindow.Page.HEROES)
		assert_false(tab.trip_panel.visible, "%s: it stays closed" % way)
		_rows_show(tab, null, way)
	main.free()


## Someone found, joining or gone down meanwhile closes nothing while the hero can still be sent.
func test_r1_it_stays_open_as_the_colony_changes() -> void:
	var main: Main = await _heroes_on(ROOM_SMALL, [&"tinker"])
	var sim: Simulation = main.simulation
	var tab: RosterTab = main.hud.shop.heroes
	await _press_send(main, 0)
	var def: HeroClassDef = Content.hero_class(&"mage")
	sim.party.gold = def.recruit_gold
	sim.party.set_resource(def.recruit_resource, def.recruit_resource_count)
	var changes: Dictionary[String, Callable] = {
		"a find": func() -> void: ArtifactFinds._find(sim.expedition, def.id, 1),
		"a recruit": func() -> void: sim.roster.recruit(def.id),
		"a swap": func() -> void: sim.roster.swap(hero_of(sim.party, def.id).id),
	}
	for change: String in changes:
		changes[change].call()
		if change == "a swap":
			sim.expedition._start_rest()
		_frame(main)
		await _play_still(main)
		assert_true(tab.trip_panel.is_visible_in_tree(), "%s: still open" % change)
		_rows_show(tab, tab.rows[HeroClassDef.Role.SUPPORT].beside[0], change)
	assert_true(sim.party.heroes.has(hero_of(sim.party, def.id)), "setup: the Mage went down")
	tab.trip_panel.send_buttons[0].pressed.emit()
	_frame(main)
	var tinker: int = hero_of(sim.party, &"tinker").id
	assert_eq(sim.gathering.state_of(tinker), Gathering.State.OUT, "and it is sent")
	main.free()


# --- R2 ------------------------------------------------------------------------


func test_r2_the_knack_is_its_star() -> void:
	var main: Main = await _all_at_camp(ROOM_SMALL)
	var shop: ShopWindow = main.hud.shop
	var panel: TripPanel = shop.heroes.trip_panel
	await _press_send(main, 2)
	var labels: Array[Label] = _shown_labels(panel)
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
	var doctor: Hero = hero_of(main.simulation.party, &"witch_doctor")
	var haul: int = main.simulation.gathering.haul_for(doctor.id, TRIP, CRYPT)
	assert_eq(
		panel.haul_labels[0].text,
		"about %d %s" % [haul, ResourceIcon.named(&"old_bones", haul)],
		"the hauls are the Old Crypt's"
	)
	main.free()
	# Its area closed: the first open one, and no star.
	main = await _all_at_camp(ROOM_SMALL, CRYPT)
	panel = main.hud.shop.heroes.trip_panel
	await _press_send(main, 2)
	assert_eq(panel.star_on, -1, "no star on a closed area")
	assert_eq(panel.area_buttons.size(), Content.area_ids().size() - 1, "setup: one closed")
	for i: int in panel.area_buttons.size():
		assert_eq(panel.area_buttons[i].lit, i == 0, "the first area chosen")
	main.free()


# --- R3 ------------------------------------------------------------------------


func test_r3_a_chance_says_its_number() -> void:
	assert_eq(TripTale.chance_text(0.33), "a find: 33%")
	var main: Main = await _all_at_camp(ROOM_SMALL)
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
	var main: Main = await _all_at_camp(ROOM_SMALL)
	var sim: Simulation = main.simulation
	var scene: CampScene = main.hud.shop.campsite
	var ticks: int = GamePace.ticks_in(LEFT)
	give_trip(sim, BENCH[0], ticks)
	give_trip(sim, BENCH[1])
	await _play_still(main)
	var time := RegEx.create_from_string("\\d+ (h|min|s)\\b|\\d:\\d")
	assert_not_null(time.search(LEFT_WORDS), "setup: it finds a time")
	var labels: Array[Label] = _shown_labels(scene)
	assert_gt(labels.size(), 0, "setup: the scene's words")
	for label: Label in labels:
		assert_null(time.search(label.text), "no time in the scene: %s" % label.text)
	assert_not_null(scene.pennants[0], "setup: a pennant at the seat of the one out")
	assert_eq(scene.names[0].text, "", "nothing under it")
	assert_true(scene.bars.seats[0].is_visible_in_tree(), "its bar")
	assert_eq(
		_camp_tip(main, scene.figure_boxes[0])[1],
		"Gathering in the Claypits. Back in %s." % LEFT_WORDS,
		"its tip"
	)
	var card: RosterCard = main.hud.shop.heroes.bench_cards[0]
	assert_string_ends_with(card.trip_label.text, "back in " + LEFT_WORDS)
	_says(scene.names[1], "60 clay", UiColours.GOLD, "a sack's haul")
	assert_eq(scene.names[2].text, "Witch Doctor", "a figure's name")
	main.free()
