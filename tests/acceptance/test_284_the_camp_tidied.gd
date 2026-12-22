extends CampFixture
## Acceptance tests for specs/284-the-camp-tidied/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"


## A camp with both workshops built, [param firebrick] and [param tonics] in store.
func _built(firebrick: int, tonics: int, room: Vector2i = ROOM_LARGE) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	for id: StringName in [KILN, APOTHECARY]:
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	sim.works.restore_material(&"firebrick", firebrick)
	sim.works.restore_material(&"tonic", tonics)
	return main


func _play_still(main: Main) -> void:
	for i: int in 2:
		_frame(main, 0)
		await _frames()


## The tiles of [param strip] that are lit.
static func _lit_tiles(strip: CampStrip) -> Array[StringName]:
	var ids: Array[StringName] = []
	for tile: CampTile in strip.tiles:
		if tile.lit:
			ids.append(tile.id)
	return ids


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
		main = _built(0, 12, room)
		main.hud.shop._waits_stale = true  # as an event would have it
		shop = await _camp_on(main, ShopWindow.Page.WORKS)
		var order: Array[StringName] = [KILN, APOTHECARY, DraughtsPanel.ID, BEACON, TREE]
		assert_eq(shop.works.works_offered(), order)
		var was: float = -1.0
		for i: int in order.size():
			var at: float = shop.works.work_buttons[i].get_global_rect().position.x
			assert_gt(at, was, "%s: %s in its place" % [room, order[i]])
			was = at
		var tag: UiBadge = shop.works.tag_of(TREE)
		assert_true(tag.is_visible_in_tree(), "the seedling can be paid for")
		assert_true(
			shop.works_scroll.get_global_rect().encloses(tag.get_global_rect()),
			"%s: the tag whole" % room
		)
		main.free()


func test_r2_the_strip_says_where_you_are() -> void:
	var main: Main = _built(0, 0)
	_bench_classes(main.simulation, [&"ranger"] as Array[StringName])
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.UPGRADES)
	assert_eq(_lit_tiles(shop.strip), [] as Array[StringName], "no tile stands for the upgrades")
	await _camp_on(main, ShopWindow.Page.HEROES)
	assert_eq(_lit_tiles(shop.strip), [CampStrip.GATHERING] as Array[StringName])
	await _camp_on(main, ShopWindow.Page.BOARD)
	assert_eq(_lit_tiles(shop.strip), [CampStrip.BOARD] as Array[StringName])
	for id: StringName in [KILN, APOTHECARY, DraughtsPanel.ID, BEACON]:
		shop.show_work(id)
		await _play_still(main)
		assert_eq(_lit_tiles(shop.strip), [id] as Array[StringName])
	shop.show_work(TREE)
	await _play_still(main)
	assert_eq(_lit_tiles(shop.strip), [] as Array[StringName], "its tile speaks of the Beacon now")
	main.simulation.works.restore_material(&"tonic", 12)
	await _play_still(main)
	assert_eq(_lit_tiles(shop.strip), [BEACON] as Array[StringName], "and now of the tree")
	shop.show_work(BEACON)
	await _play_still(main)
	assert_eq(_lit_tiles(shop.strip), [] as Array[StringName])


func test_r3_one_tile_for_the_great_works() -> void:
	var main: Main = _built(5, 4)
	var works: Works = main.simulation.works
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.UPGRADES)
	var tile: CampTile = shop.strip.tile_of(BEACON)
	assert_eq([tile.title.text, tile.value.text], ["Beacon", "5 / 20"], "neither can be paid for")
	works.restore_material(&"tonic", 12)
	await _play_still(main)
	assert_eq([tile.title.text, tile.value.text], ["Tree", "Build"], "the one that can")
	assert_true(tile.waits)
	assert_string_contains(_camp_tip(main, tile)[1], "The Elder Tree")
	_click_on(main, tile)
	assert_eq(shop.works.chosen(), TREE, "and a click opens it")
	works.restore_material(&"firebrick", 20)
	await _play_still(main)
	assert_eq(tile.title.text, "Beacon", "both: the first")
	works.restore_material(&"firebrick", 0)
	works.restore_material(&"tonic", 3)
	works.great.restore(BEACON, 4)
	await _play_still(main)
	assert_eq([tile.title.text, tile.value.text], ["Tree", "3 / 12"], "the Beacon is finished")
	works.great.restore(TREE, 4)
	await _play_still(main)
	assert_eq(tile.value.text, "Done")
	main.free()
	# The tree is seen first when the apothecary is built first; the main screen says so too.
	main = _main(ROOM_LARGE)
	works = main.simulation.works
	works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	works.restore_material(&"tonic", 12)
	shop = await _camp_on(main, ShopWindow.Page.UPGRADES)
	tile = shop.strip.tile_of(BEACON)
	assert_true(tile.is_visible_in_tree(), "there without the kiln")
	assert_eq(tile.title.text, "Tree")
	main.ui.windows.close_window(ShopWindow.ID)
	await _play_still(main)
	main.hud.camp_watch.picked.emit(BEACON)
	await _play_still(main)
	assert_eq(shop.works.chosen(), TREE, "from the main screen")


func test_r4_the_scene_shows() -> void:
	var main: Main = _built(5, 0)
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
	var main: Main = _built(0, 0)
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.BOARD)
	assert_eq(shop.board.notes[0].button.text, "Skip")
	await _camp_on(main, ShopWindow.Page.HEROES)
	var heading: Label = shop.heroes.waiting_heading
	assert_eq(heading.text, "Ready to join")
	assert_true(heading.is_visible_in_tree(), "heroes are still out there")
	var everyone: Array[StringName] = []
	for id: StringName in Content.hero_class_ids():
		if not main.simulation.party.heroes.any(func(h: Hero) -> bool: return h.class_id == id):
			everyone.append(id)
	_bench_classes(main.simulation, everyone)
	for id: StringName in everyone:
		main.simulation.party.artifacts.append(id)
	await _play_still(main)
	assert_eq(main.simulation.roster.still_hidden(), 0, "setup: all have joined")
	assert_false(heading.is_visible_in_tree(), "the section is gone")
	assert_false(shop.heroes.hidden_line.is_visible_in_tree())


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
