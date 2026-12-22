extends CampFixture
## Acceptance tests for specs/283-the-camp-before-it-is-built/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"


func _on_page(main: Main, page: ShopWindow.Page) -> ShopWindow:
	var shop: ShopWindow = main.hud.shop
	main.ui.windows.open_window(ShopWindow.ID)
	shop.set_page(page)
	for i: int in 3:
		_frame(main, 0, TraderTab.READ_EVERY)
		await _frames()
	return shop


## The tiles of [param strip] a player sees, by id.
func _seen_tiles(strip: CampStrip) -> Array[StringName]:
	var ids: Array[StringName] = []
	for tile: CampTile in strip.tiles:
		if tile.is_visible_in_tree():
			ids.append(tile.id)
	return ids


## Checks that [param coming] shows a picture beside [param says], inside [param shop].
func _check_coming(coming: ComingCard, says: String, shop: ShopWindow, what: String) -> void:
	assert_true(coming.is_visible_in_tree(), "%s: it shows" % what)
	assert_eq(coming.says.text, says, what)
	assert_true(coming.picture.is_visible_in_tree(), "%s: with its picture" % what)
	var words: Rect2 = coming.says.get_global_rect()
	assert_gte(words.position.x, coming.picture.get_global_rect().end.x, "%s: beside it" % what)
	assert_true(shop.get_global_rect().grow(1.0).encloses(coming.get_global_rect()), what)


func test_r1_the_strip_grows_with_the_camp() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _main(room)
		var sim: Simulation = main.simulation
		var strip: CampStrip = main.hud.shop.strip
		var shop: ShopWindow = await _on_page(main, ShopWindow.Page.UPGRADES)
		assert_false(strip.is_visible_in_tree(), "%s: nothing yet, no strip" % room)
		var bottom: float = main.ui.windows.window(ShopWindow.ID).get_global_rect().end.y
		sim.expedition.travel.open[Content.workshop(KILN).opened_by] = true
		await _on_page(main, ShopWindow.Page.UPGRADES)
		assert_eq(_seen_tiles(strip), [KILN] as Array[StringName], "%s: its area open" % room)
		assert_false(strip.button.is_visible_in_tree(), "%s: nothing to collect" % room)
		var now: float = main.ui.windows.window(ShopWindow.ID).get_global_rect().end.y
		assert_eq(now, bottom, "%s: the window as tall with it as without" % room)
		var bar_top: float = main.ui.bar.rect_in(main.ui.room()).position.y
		assert_almost_eq(now, bar_top - HudFrame.FRAME_GAP, 1.0, "%s: down to the bar" % room)
		var alone: float = strip.tile_of(KILN).size.x
		_bench_classes(sim, [&"ranger"] as Array[StringName])
		await _on_page(main, ShopWindow.Page.UPGRADES)
		assert_eq(_seen_tiles(strip), [KILN, CampStrip.GATHERING] as Array[StringName])
		assert_true(strip.button.is_visible_in_tree(), "%s: someone to send" % room)
		for area: StringName in Content.area_ids():
			sim.expedition.travel.open[area] = true
		sim.works.restore_workshop(KILN, 1, 0, 0, 0)
		sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
		sim.requests.open_board()
		await _on_page(main, ShopWindow.Page.UPGRADES)
		assert_eq(_seen_tiles(strip), CampStrip.TILES, "%s: all six" % room)
		assert_almost_eq(strip.tile_of(KILN).size.x, alone, 2.0, "%s: as wide as ever" % room)
		assert_true(shop.get_global_rect().encloses(strip.get_global_rect()), "%s" % room)
		main.free()


func test_r1_the_board_brings_the_button() -> void:
	var main: Main = _main(ROOM_LARGE)
	main.simulation.requests.open_board()
	var shop: ShopWindow = await _on_page(main, ShopWindow.Page.UPGRADES)
	assert_eq(_seen_tiles(shop.strip), [CampStrip.BOARD] as Array[StringName])
	assert_true(shop.strip.button.is_visible_in_tree())


func test_r2_a_closed_work_says_what_it_is() -> void:
	var says: Dictionary[StringName, String] = {
		KILN: "Fires clay and embers into firebrick.",
		APOTHECARY: "Brews glowcaps and old bones into tonics.",
	}
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _main(room)
		for id: StringName in says:
			var shop: ShopWindow = await _on_page(main, ShopWindow.Page.WORKS)
			shop.works.choose(id)
			await _on_page(main, ShopWindow.Page.WORKS)
			var panel: WorkshopPanel = shop.works.workshop_panel(id)
			_check_coming(panel.coming, says[id], shop, "%s %s" % [room, id])
			var line: Rect2 = panel.state_label.get_global_rect()
			assert_gte(
				line.position.y, panel.coming.get_global_rect().end.y, "what opens it, under"
			)
			main.simulation.expedition.travel.open[Content.workshop(id).opened_by] = true
			await _on_page(main, ShopWindow.Page.WORKS)
			assert_false(panel.coming.is_visible_in_tree(), "%s: open, it goes" % id)
		main.free()


func test_r3_so_does_the_shut_board() -> void:
	var main: Main = _main(ROOM_SMALL)
	var shop: ShopWindow = await _on_page(main, ShopWindow.Page.BOARD)
	var coming: ComingCard = shop.board.coming
	var says: String = (
		"Three requests at a time from the colony," + " paid in gold and in what the works make."
	)
	_check_coming(coming, says, shop, "the board")
	assert_eq(coming.title.text, "The notice board")
	assert_gte(shop.board.shut_label.get_global_rect().position.y, coming.get_global_rect().end.y)
	main.simulation.requests.open_board()
	await _on_page(main, ShopWindow.Page.BOARD)
	assert_false(coming.is_visible_in_tree(), "open, it goes")


func test_r4_so_does_the_traders_tab() -> void:
	var main: Main = _main(ROOM_SMALL)
	var shop: ShopWindow = await _on_page(main, ShopWindow.Page.TRADER)
	var coming: ComingCard = shop.trader.coming
	var says: String = (
		"He gives what the colony is short of for what it has too much of,"
		+ " three offers a visit."
	)
	_check_coming(coming, says, shop, "the trader")
	assert_eq(coming.title.text, "The trader")
	assert_gte(shop.trader.line.get_global_rect().position.y, coming.get_global_rect().end.y)
	var none: Array[StringName] = [&"", &"", &""]
	main.simulation.trader.restore(false, 1000, none, [false, false, false] as Array[bool])
	await _on_page(main, ShopWindow.Page.TRADER)
	assert_false(coming.is_visible_in_tree(), "known, it goes")


func test_r5_still_frames_cost_nothing() -> void:
	var main: Main = _main(ROOM_LARGE)
	main.simulation.expedition.travel.open[Content.workshop(KILN).opened_by] = true
	var shop: ShopWindow = await _on_page(main, ShopWindow.Page.WORKS)
	shop.works.choose(APOTHECARY)
	await _on_page(main, ShopWindow.Page.WORKS)
	var drawn: Array[int] = [0]
	var card: ComingCard = shop.works.workshop_panel(APOTHECARY).coming
	card.picture.draw.connect(func() -> void: drawn[0] += 1)
	shop.strip.sort_children.connect(func() -> void: drawn[0] += 1)
	for tile: CampTile in shop.strip.tiles:
		tile.draw.connect(func() -> void: drawn[0] += 1)
	var changes: int = WindowText.changes
	var worded: int = shop.strip.worded
	for i: int in 5:
		_frame(main, 0)
		await _frames()
	assert_eq(drawn[0], 0, "nothing drawn or laid out")
	assert_eq(WindowText.changes, changes, "nothing worded")
	assert_eq(shop.strip.worded, worded)
