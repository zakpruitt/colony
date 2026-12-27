extends CampFixture
## Acceptance tests for specs/284-the-camp-tidied/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"


func test_r1_one_order() -> void:
	var main: Main = _main(ROOM_LARGE)
	await _camp_on(main, ShopWindow.Page.WORKS)
	assert_eq(main.hud.shop.works.chosen(), APOTHECARY, "neither open: the one that opens first")
	main.free()
	main = _main(ROOM_LARGE)
	main.simulation.expedition.travel.open[Content.workshop(APOTHECARY).opened_by] = true
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
	assert_eq(shop.works.chosen(), APOTHECARY, "its area opens first")
	main.free()
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		main = _both_built(0, 12, room)
		_frame(main, 1)  # counted at the next step
		shop = await _camp_on(main, ShopWindow.Page.WORKS)
		var order: Array[StringName] = [KILN, APOTHECARY, DraughtsPanel.ID, BEACON, TREE]
		assert_eq(shop.works.works_offered(), order)
		shop.works.choose(BEACON)
		await _play_still(main)
		assert_true(shop.strip.tile_of(TREE).waits, "%s: the seedling can be paid for" % room)
		main.free()


func test_r2_it_says_where_you_are() -> void:
	var main: Main = _both_built(0, 0)
	var shop: ShopWindow = main.hud.shop
	for page: ShopWindow.Page in ShopWindow.Page.values():
		await _camp_on(main, page)
		for i: int in shop.tab_buttons.size():
			assert_eq(shop.tab_buttons[i].lit, i == page, "%s on %s" % [i, page])
	for id: StringName in [KILN, APOTHECARY, DraughtsPanel.ID, BEACON, TREE]:
		shop.show_work(id)
		await _play_still(main)
		assert_eq(_lit_tiles(shop.strip), [id] as Array[StringName])


func test_r3_one_tile_for_the_great_works_on_the_watch() -> void:
	var main: Main = _both_built(5, 4)
	var works: Works = main.simulation.works
	var shop: ShopWindow = main.hud.shop
	var watch: CampWatch = main.hud.camp_watch
	var tile: CampTile = watch.tile_of(CampReadings.GREAT_WORK)
	watch.refresh()
	assert_eq([tile.title.text, tile.value.text], ["Beacon", "5 / 20"], "neither can be paid for")
	works.restore_material(&"tonic", 12)
	watch.refresh()
	assert_eq([tile.title.text, tile.value.text], ["Tree", "Build"], "the one that can")
	assert_true(tile.waits)
	tile.pressed.emit()
	await _play_still(main)
	assert_eq(shop.works.chosen(), TREE, "and a click opens it")
	var row: CampStrip = shop.strip
	assert_string_contains(_camp_tip(main, row.tile_of(TREE))[1], "The Elder Tree")
	assert_string_contains(_camp_tip(main, row.tile_of(BEACON))[1], "The Beacon")
	main.ui.windows.close_window(ShopWindow.ID)
	await _play_still(main)
	works.restore_material(&"firebrick", 20)
	watch.refresh()
	assert_eq(tile.title.text, "Beacon", "both: the first")
	works.restore_material(&"firebrick", 0)
	works.restore_material(&"tonic", 3)
	works.great.restore(BEACON, 4)
	watch.refresh()
	assert_eq([tile.title.text, tile.value.text], ["Tree", "3 / 12"], "the Beacon is finished")
	works.great.restore(TREE, 4)
	watch.refresh()
	assert_eq(tile.value.text, "Done")
	main.free()
	# The tree is seen first when the apothecary is built first; the main screen says so too.
	main = _main(ROOM_LARGE)
	works = main.simulation.works
	works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	works.restore_material(&"tonic", 12)
	shop = await _camp_on(main, ShopWindow.Page.WORKS)
	assert_true(shop.strip.tile_of(TREE).is_visible_in_tree(), "there without the kiln")
	assert_false(shop.strip.tile_of(BEACON).is_visible_in_tree(), "the Beacon not yet")
	main.ui.windows.close_window(ShopWindow.ID)
	await _play_still(main)
	tile = main.hud.camp_watch.tile_of(CampReadings.GREAT_WORK)
	assert_eq(tile.title.text, "Tree")
	tile.pressed.emit()
	await _play_still(main)
	assert_eq(shop.works.chosen(), TREE, "from the main screen")


func test_r4_the_scene_shows() -> void:
	var main: Main = _both_built(5, 0)
	main.simulation.works.restore_workshop(KILN, 1, 1, 1000, 0)
	var scene: CampScene = await _opened_camp(main)
	assert_true(scene.bars.bars[KILN].is_visible_in_tree(), "its bar")
	assert_true(scene.bars.bars[BEACON].visible, "and the Beacon's")
	for part: Node in scene.bars.get_children():
		assert_false(part is Label, "no words under a bar")
	for part: Node in scene.get_children():
		var label: Label = part as Label
		if label != null:
			assert_true(scene.names.has(label), "only the names: %s" % label.text)


func test_r5_plain_words() -> void:
	keep_classes(SEVEN)
	var main: Main = _both_built(0, 0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.REQUESTS)
	assert_eq(shop.board.notes[0].button.text, "Skip")
	await _camp_on(main, ShopWindow.Page.HEROES)
	var row: RosterRow = shop.heroes.rows[HeroClassDef.Role.SUPPORT]
	assert_eq(row.beside.size(), 0, "no one waits yet")
	assert_true(row.hidden_label.is_visible_in_tree(), "one is still out there")
	main.simulation.party.artifacts.append(&"tinker")
	await _play_still(main)
	assert_eq(row.beside.size(), 1, "one waits")
	assert_false(row.hidden_label.is_visible_in_tree(), "and is out there no longer")
	var everyone: Array[StringName] = []
	for id: StringName in Content.hero_class_ids():
		if not main.simulation.party.heroes.any(func(h: Hero) -> bool: return h.class_id == id):
			everyone.append(id)
	_bench_classes(main.simulation, everyone)
	main.simulation.party.artifacts.assign(everyone)
	await _play_still(main)
	assert_eq(main.simulation.roster.still_hidden(), 0, "setup: all have joined")
	assert_eq(shop.heroes.recruit_cards.size(), 0, "no one waits")
	for each: RosterRow in shop.heroes.rows:
		assert_false(each.hidden_label.is_visible_in_tree(), "%s: none out there" % each.name)


func test_r6_easier_to_read_and_hit() -> void:
	var tag := UiBadge.new()
	autofree(tag)
	tag.advance(UiBadge.PULSE_SECONDS * 0.75)
	var ink: float = tag.text_colour().get_luminance()
	assert_gt(tag.tag_colour().get_luminance() - ink, 0.3, "its number reads in the dim half")
	assert_ne(tag.tag_colour(), UiColours.colour(UiColours.GOLD), "and it still pulses")
	var main: Main = _main(ROOM_LARGE)
	main.simulation.pets.restore(Content.pet_ids(), &"")
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.PETS)
	for row: PetRow in shop.pets.rows:
		var middle: float = row.get_global_rect().get_center().y
		assert_almost_eq(row.button.get_global_rect().get_center().y, middle, 1.0, "%s" % row.name)
