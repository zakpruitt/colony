extends CampFixture
## Acceptance tests for specs/286-one-way-to-each-work/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const DRAUGHTS: StringName = DraughtsPanel.ID
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"


func test_r1_no_second_row() -> void:
	var main: Main = _both_built(0, 0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	var works: WorksTab = shop.works
	for id: StringName in [APOTHECARY, DRAUGHTS, BEACON, KILN]:
		_click_on(main, shop.strip.tile_of(id))
		await _play_still(main)
		assert_eq(works.chosen(), id, "%s: its tile opens it" % id)
		var shown: Array[Control] = []
		for part: Node in works.get_children():
			if (part as Control).visible:
				shown.append(part as Control)
		assert_eq(shown.size(), 1, "%s: its panel and nothing else" % id)
		assert_eq(shown[0].position.y, 0.0, "%s: at the top" % id)


func test_r2_a_heading_names_what_has_no_tile() -> void:
	# Both great works seen, the seedling's price in store.
	var main: Main = _both_built(0, 12)
	main.hud.shop._waits_stale = true  # as an event would have it
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	for id: StringName in [KILN, APOTHECARY, DRAUGHTS]:
		assert_eq(shop.works.named_with(id), [] as Array[StringName], "%s: a tile each" % id)
	shop.show_work(KILN)
	await _play_still(main)
	_says(shop.works.workshop_panel(KILN).heading, "Kiln", UiColours.BONE, "one name")
	assert_false(shop.works.names_of(KILN).is_visible_in_tree())
	shop.show_work(BEACON)
	await _play_still(main)
	var names: WorkNames = shop.works.names_of(BEACON)
	assert_true(names.is_visible_in_tree())
	assert_false(shop.works.great_work_panel(BEACON).heading.visible, "said once")
	assert_true(names.buttons[BEACON].lit)
	assert_false(names.buttons[TREE].lit)
	assert_true(names.tags[TREE].is_visible_in_tree(), "the tree waits")
	assert_eq(names.tags[TREE].count, 1)
	assert_false(names.tags[BEACON].visible, "the Beacon does not")
	var pan: float = shop.campsite.pan
	_click_on(main, names.buttons[TREE])
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	await _play_still(main)
	assert_eq(shop.works.chosen(), TREE, "a click shows the other")
	assert_ne(shop.campsite.pan, pan, "and looks along to it")
	names = shop.works.names_of(TREE)
	assert_true(names.buttons[TREE].lit)
	assert_false(names.tags[TREE].visible, "none on the one showing")
	main.free()
	# A closed workshop has no tile.
	main = _main(ROOM_LARGE)
	var open: Dictionary[StringName, bool] = main.simulation.expedition.travel.open
	open[Content.workshop(APOTHECARY).opened_by] = true
	shop = await _camp_on(main, ShopWindow.Page.WORKS)
	names = shop.works.names_of(APOTHECARY)
	assert_true(names.is_visible_in_tree())
	assert_eq(names.buttons[KILN].text_drawn, UiColours.colour(UiColours.FAINT), "closed")
	assert_ne(names.buttons[APOTHECARY].text_drawn, UiColours.colour(UiColours.FAINT))
	_click_on(main, names.buttons[KILN])
	await _play_still(main)
	assert_eq(shop.works.chosen(), KILN, "still to be looked at")
	assert_true(shop.works.names_of(KILN).buttons[APOTHECARY].is_visible_in_tree(), "and back")
	open[Content.workshop(KILN).opened_by] = true
	await _play_still(main)
	assert_true(shop.works.workshop_panel(KILN).heading.is_visible_in_tree(), "both open")
	assert_false(shop.works.names_of(KILN).visible)


func test_r3_the_strip_says_where_you_are() -> void:
	var main: Main = _both_built(0, 0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	for tonics: int in [0, 12]:
		main.simulation.works.restore_material(&"tonic", tonics)
		for id: StringName in [BEACON, TREE]:
			shop.show_work(id)
			await _play_still(main)
			var title: String = shop.strip.tile_of(BEACON).title.text
			assert_eq(_lit_tiles(shop.strip), [BEACON] as Array[StringName], "%s, %s" % [id, title])


func test_r4_the_room_is_used() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _both_built(0, 0, room)
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
		for id: StringName in [KILN, APOTHECARY, DRAUGHTS, BEACON, TREE]:
			shop.show_work(id)
			await _play_still(main)
			var needs: float = shop.works.get_combined_minimum_size().y
			var where: String = "%s, %s" % [room, id]
			assert_lte(needs, shop.works_scroll.size.y, "%s: nothing to scroll" % where)
			gut.p("%s needs %s of %s" % [where, needs, shop.works_scroll.size.y])
			if room == ROOM_LARGE:
				assert_lte(needs, WorksTab.PICTURE_ROOM, "%s: pictures only where they fit" % id)
		main.free()


func test_r5_still_frames_cost_nothing() -> void:
	var main: Main = _both_built(0, 12)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(BEACON)
	await _play_still(main)
	var names: WorkNames = shop.works.names_of(BEACON)
	var sorted: Array[int] = [0]
	names.sort_children.connect(func() -> void: sorted[0] += 1)
	var worded: int = shop.works.worded
	var changes: int = WindowText.changes
	for i: int in 30:
		_frame(main, 0)
	await _frames()
	assert_eq(sorted[0], 0, "nothing laid out")
	assert_eq(shop.works.worded, worded)
	assert_eq(WindowText.changes, changes)
