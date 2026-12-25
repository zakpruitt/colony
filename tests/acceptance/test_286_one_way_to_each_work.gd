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
			if (part as Control).visible and part != shop.strip:
				shown.append(part as Control)
		assert_eq(shown.size(), 1, "%s: its panel and nothing else" % id)
		assert_eq(shown[0].position.y, ShopWindow.STRIP_TALL, "%s: under the row" % id)


func test_r2_every_work_has_a_tile() -> void:
	# Both great works seen, the seedling's price in store.
	var main: Main = _both_built(0, 12)
	main.hud.shop.waits.stale = true  # as an event would have it
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	shop.show_work(BEACON)
	await _play_still(main)
	var heading: Label = shop.works.great_work_panel(BEACON).heading
	_says(heading, "The Beacon", UiColours.BONE, "its own name and no other")
	assert_true(shop.strip.tile_of(TREE).waits, "the tree waits")
	assert_false(shop.strip.tile_of(BEACON).waits, "the Beacon does not")
	var pan: float = shop.campsite.pan
	_click_on(main, shop.strip.tile_of(TREE))
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	await _play_still(main)
	assert_eq(shop.works.chosen(), TREE, "a click shows the other")
	assert_ne(shop.campsite.pan, pan, "and looks along to it")
	assert_eq(_lit_tiles(shop.strip), [TREE] as Array[StringName])
	main.free()
	# A closed workshop has one too.
	main = _main(ROOM_LARGE)
	var open: Dictionary[StringName, bool] = main.simulation.expedition.travel.open
	open[Content.workshop(APOTHECARY).opened_by] = true
	shop = await _camp_on(main, ShopWindow.Page.WORKS)
	_click_on(main, shop.strip.tile_of(KILN))
	await _play_still(main)
	assert_eq(shop.works.chosen(), KILN, "still to be looked at")
	assert_true(shop.strip.tile_of(APOTHECARY).is_visible_in_tree(), "and back")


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
	var sorted: Array[int] = [0]
	shop.strip.sort_children.connect(func() -> void: sorted[0] += 1)
	var worded: int = shop.works.worded
	var changes: int = WindowText.changes
	for i: int in 30:
		_frame(main, 0)
	await _frames()
	assert_eq(sorted[0], 0, "nothing laid out")
	assert_eq(shop.works.worded, worded)
	assert_eq(WindowText.changes, changes)
