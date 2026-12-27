extends CampFixture
## Acceptance tests for specs/277-the-camps-panels/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const BREW: StringName = &"apothecary"

var _panel_draws: int = 0


func _panels_at(room: Vector2i) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	sim.expedition.travel.guardians_beaten[sim.expedition.place] = true
	sim.requests.restore(0, &"cull_the_nests", sim.expedition.place, 3, 0)
	sim.requests.restore(1, &"thin_the_hordes", sim.expedition.place, 300, 0)
	sim.pets.restore(Content.pet_ids(), &"")
	_bench_classes(sim, [&"tinker", &"mage"])
	sim.gathering.restore(
		hero_of(sim.party, &"tinker").id, &"claypits", &"short_trip", 1000, 60, false
	)
	for id: StringName in [KILN, BREW]:
		sim.works.restore_workshop(id, 2, 2, 1000, 10)
	sim.works.great.restore(BEACON, 2)
	sim.works.restore_material(&"firebrick", 150)
	await _opened_camp(main)
	return main


func _see_work(main: Main, id: StringName) -> void:
	main.hud.shop.show_work(id)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	await _frames()


func test_r1_the_beacon_has_one_track_of_four() -> void:
	var main: Main = await _panels_at(ROOM_SMALL)
	await _see_work(main, BEACON)
	var panel: GreatWorkPanel = main.hud.shop.works.great_work_panel(BEACON)
	var steps: Array[UiBar] = []
	for node: Node in panel.find_children("*", "Control", true, false):
		if node is UiBar and (node as UiBar).is_visible_in_tree():
			steps.append(node as UiBar)
	assert_eq(steps.size(), 4)
	if steps.size() != 4:
		return
	var shares: Array[float] = [1.0, 1.0, 0.5, 0.0]
	for i: int in steps.size():
		assert_gt(steps[i].draws, 0)
		assert_almost_eq(steps[i].fraction, shares[i], 0.01)
		assert_eq(steps[i].global_position.y, steps[0].global_position.y)
		if i < 2:
			assert_eq(steps[i].fill, UiColours.BONE)
		if i == 2:
			assert_eq(steps[i].fill, UiColours.GOLD)
		if i > 0:
			var gap: float = steps[i].global_position.x - steps[i - 1].get_global_rect().end.x
			assert_between(gap, 1.0, 6.0)
		var words := panel.stage_rows[i].get_node("Line") as Label
		assert_eq(words.text, Content.great_work(BEACON).stage_lines[i])
		assert_true(words.is_visible_in_tree())
	main.simulation.works.great.restore(BEACON, 4)
	_frame(main, 0)
	for step: UiBar in steps:
		assert_eq(step.fraction, 1.0)


func test_r2_queue_slots_are_legible_in_both_rooms() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = await _panels_at(room)
		await _see_work(main, KILN)
		var panel: WorkshopPanel = main.hud.shop.works.workshop_panel(KILN)
		var slots: QueueSlots = panel.slots
		assert_gt(slots.draws, 0)
		assert_gte(slots.size.x, 4.0 * 26.0)
		assert_gte(slots.size.y, 18.0)
		assert_eq(slots.look_of(0), QueueSlots.Look.IN_HAND)
		assert_eq(slots.look_of(1), QueueSlots.Look.WAITING)
		assert_eq(slots.look_of(2), QueueSlots.Look.LATER)
		main.simulation.works.restore_workshop(KILN, 4, 0, 0, 10)
		_frame(main, 0)
		await _frames()
		assert_eq(slots.look_of(1), QueueSlots.Look.EMPTY)
		var held: Label = panel.rows.held_label
		assert_true(held.is_visible_in_tree())
		assert_gte(held.global_position.x, slots.get_global_rect().end.x)
		main.free()


func test_r3_works_fill_the_large_room_and_fit_the_small() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = await _panels_at(room)
		var shop: ShopWindow = main.hud.shop
		# The draughts' bar and foot show only while one runs.
		main.simulation.draughts.restore(&"keen_draught", 1000)
		for id: StringName in [KILN, BREW, DraughtsPanel.ID, BEACON]:
			await _see_work(main, id)
			var last: Control
			var bar: UiBar
			if id == BEACON:
				var beacon: GreatWorkPanel = shop.works.great_work_panel(id)
				last = beacon.line
				bar = beacon.bar
			elif id == DraughtsPanel.ID:
				var drinks: DraughtsPanel = shop.works.draughts_panel()
				last = drinks.ends_label
				bar = drinks.bar
				if room == ROOM_LARGE:
					assert_gte(drinks.pictures[0].size.y, 48.0)
			else:
				var panel: WorkshopPanel = shop.works.workshop_panel(id)
				last = panel.rows.made_label
				bar = panel.bar
			var page: Rect2 = shop.works_scroll.get_global_rect()
			assert_false(shop.works_scroll.get_v_scroll_bar().visible, String(id))
			assert_true(last.is_visible_in_tree() and page.encloses(last.get_global_rect()))
			if room == ROOM_LARGE:
				assert_lte(page.end.y - last.get_global_rect().end.y, 18.0, String(id))
				assert_gte(bar.size.y, 10.0, String(id))
		main.free()


## A batch in hand fills its bar the first time its panel is seen.
func test_r3_a_bar_is_right_when_first_seen() -> void:
	var main: Main = await _panels_at(ROOM_LARGE)
	var whole: int = Content.workshop(KILN).batch_ticks(2)
	main.simulation.works.restore_workshop(KILN, 2, 1, floori(whole / 2.0), 10)
	main.hud.shop.show_work(KILN)
	for i: int in 3:
		_frame(main, 0)
	var bar: UiBar = main.hud.shop.works.workshop_panel(KILN).bar
	assert_almost_eq(bar.fraction, 0.5, 0.02)


func test_r4_gold_is_a_gain_a_choice_is_plain_and_what_is_built_ticked() -> void:
	var main: Main = await _panels_at(ROOM_LARGE)
	var shop: ShopWindow = main.hud.shop
	for page: ShopWindow.Page in [ShopWindow.Page.UPGRADES, ShopWindow.Page.COLONY]:
		shop.set_page(page)
		_frame(main, 0)
		for row: ShopRow in shop.rows:
			if row.buy_button.is_visible_in_tree():
				assert_eq(row.buy_button.look(), &"offers" if row.affordable() else &"off")
	shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	assert_true(shop.heroes.bench_cards[1].swap_button.visible, "setup: one who can go down")
	assert_ne(shop.heroes.bench_cards[1].swap_button.look(), &"offers", "a swap is a choice")
	assert_ne(shop.heroes.bench_cards[1].trip_button.look(), &"offers", "so is Send")
	main.simulation.gathering.restore(
		hero_of(main.simulation.party, &"tinker").id, &"claypits", &"short_trip", 0, 60, true
	)
	_frame(main, 0)
	assert_eq(shop.heroes.bench_cards[0].trip_button.look(), &"offers", "Collect is a gain")
	shop.set_page(ShopWindow.Page.PETS)
	_frame(main, 0)
	assert_ne(shop.pets.rows[0].button.look(), &"offers")
	shop.set_page(ShopWindow.Page.REQUESTS)
	_frame(main, 0)
	var done: BoardNote = shop.board.notes[1]
	assert_eq(done.button.look(), &"offers")
	assert_ne(shop.board.notes[0].button.look(), &"offers", "Take down")
	assert_true((done.find_child("Check", true, false) as CheckMark).is_visible_in_tree())
	await _see_work(main, BEACON)
	var beacon: GreatWorkPanel = shop.works.great_work_panel(BEACON)
	assert_eq(beacon.stage_buttons[2].look(), &"off")
	assert_true((beacon.stage_rows[0].get_node("Right/Check") as CheckMark).is_visible_in_tree())
	main.simulation.works.restore_material(&"firebrick", 300)
	_frame(main, 0)
	assert_eq(beacon.stage_buttons[2].look(), &"offers")


func test_r5_cards_share_the_action_corner_and_bar_height() -> void:
	var main: Main = await _panels_at(ROOM_LARGE)
	var shop: ShopWindow = main.hud.shop
	shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	await _frames()
	var hero: RosterCard = shop.heroes.bench_cards[0]
	# At the top of its card's right end: the hero's line runs under it.
	var inset: float = hero.get_global_rect().end.x - hero.trip_button.get_global_rect().end.x
	assert_gte(inset, 4.0)
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	UiBar.recording = true
	hero.queue_redraw()
	await _frames()
	UiBar.recording = false
	var trip := Rect2()
	for stroke: Rect2 in UiBar.painted:
		if stroke.end.y == hero.size.y and stroke.end.x == hero.size.x - inset:
			trip = stroke
	assert_eq(trip.size.y, UiBar.THIN_HEIGHT)
	UiBar.painted.clear()
	UiBar.painted_colours.clear()
	shop.set_page(ShopWindow.Page.PETS)
	_frame(main, 0)
	await _frames()
	var pet: PetRow = shop.pets.rows[0]
	assert_eq(pet.get_global_rect().end.x - pet.button.get_global_rect().end.x, inset)
	var found := shop.pets.foot.get_parent().get_node("Bar") as UiBar
	assert_eq(found.size.y, trip.size.y)
	shop.set_page(ShopWindow.Page.REQUESTS)
	_frame(main, 0)
	await _frames()
	var note: BoardNote = shop.board.notes[0]
	assert_eq(note.get_global_rect().end - note.button.get_global_rect().end, Vector2.ONE * inset)
	assert_eq(note.bar.size.y, trip.size.y)


func _watch_panel(item: CanvasItem) -> void:
	item.draw.connect(func() -> void: _panel_draws += 1)
	for child: Node in item.get_children():
		if child is CanvasItem:
			_watch_panel(child as CanvasItem)


func test_r6_still_panels_neither_word_nor_draw() -> void:
	var main: Main = await _panels_at(ROOM_LARGE)
	var shop: ShopWindow = main.hud.shop
	for tab: Control in [
		shop.upgrades_scroll, shop.colony_scroll, shop.heroes, shop.pets, shop.board, shop.works
	]:
		_watch_panel(tab)
	shop.upgrades_scroll.queue_redraw()
	for page: int in CampTabs.NAMES.size():
		shop.set_page(page as ShopWindow.Page)
		_frame(main, 0)
		await _frames()
		_frame(main, 0)
		await _frames()
		await _still_panel(main)
	for id: StringName in [KILN, BREW, DraughtsPanel.ID, BEACON]:
		await _see_work(main, id)
		await _still_panel(main)
	# A finished Beacon no longer shows the store.
	main.simulation.works.great.restore(BEACON, 4)
	_frame(main, 0, 0.5)  # the camp's rank is worked out a few times a second
	await _see_work(main, BEACON)
	main.simulation.works.restore_material(&"firebrick", 160)
	await _still_panel(main)


func _still_panel(main: Main) -> void:
	assert_gt(_panel_draws, 0)
	var draws: int = _panel_draws
	var changes: int = WindowText.changes
	var works: WorksTab = main.hud.shop.works
	var worded: int = works.worded
	var notes: int = main.hud.shop.board.worded
	for i: int in 12:
		_frame(main, 0)
	await _frames()
	assert_eq(WindowText.changes, changes)
	assert_eq(works.worded, worded)
	assert_eq(main.hud.shop.board.worded, notes)
	assert_eq(_panel_draws, draws, CampTabs.NAMES[main.hud.shop.page()])
