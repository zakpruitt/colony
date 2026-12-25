extends CampFixture
## Acceptance tests for specs/318-one-row-to-find-your-way/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const DRAUGHTS: StringName = CampStrip.DRAUGHT
const BEACON: StringName = CampStrip.BEACON
const TREE: StringName = &"elder_tree"
## A workshop only this test's content has.
const LOOM: StringName = &"loom"
const RANGER: StringName = &"ranger"
const CLAYPITS: StringName = &"claypits"
const TRIP: StringName = &"short_trip"
const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const PICTURE: Vector2 = Vector2(16, 16)
## The last tick of a wait.
const SOON: int = 1
## How tall the Heroes tab was in each room while a row of tiles stood over the tabs, and the
## scene; and what that row took.
const TAB_WAS: Dictionary[Vector2i, float] = {ROOM_SMALL: 168.0, ROOM_LARGE: 261.0}
const SCENE_TALL: Dictionary[Vector2i, float] = {ROOM_SMALL: 121.0, ROOM_LARGE: 204.0}
const ROW_TOOK: float = 28.0

var _loom_added: bool = false


func after_each() -> void:
	if _loom_added:
		_put_content(Content.Kind.WORKSHOPS, LOOM, null)
		_loom_added = false
	super()


## Both workshops built, every great work seen, a Ranger at Camp and the board open.
func _late_camp(room: Vector2i) -> Main:
	var main: Main = _both_built(0, 0, room)
	_bench_classes(main.simulation, [RANGER] as Array[StringName])
	main.simulation.requests.open_board()
	return main


## The same with the Ranger back, its haul for the round's button to collect.
func _late_camp_with_a_haul(room: Vector2i) -> Main:
	var main: Main = _late_camp(room)
	main.simulation.gathering.restore(10, CLAYPITS, TRIP, 0, 60, true)
	return main


## Plays a frame with a step in it, at which what waits is counted.
func _count_again(main: Main) -> void:
	_frame(main, 1)


func _seen_tiles(strip: CampStrip) -> Array[StringName]:
	var ids: Array[StringName] = []
	for tile: CampTile in strip.tiles:
		if tile.is_visible_in_tree():
			ids.append(tile.id)
	return ids


## [param of], a part of [param holder] in its own pixels, on the screen.
static func _placed(holder: Control, of: Rect2) -> Rect2:
	return Rect2(holder.get_global_rect().position + of.position, of.size)


## Where the ink of [param label]'s words stands.
static func _inked(label: Label) -> Rect2:
	return Rect2(label.position, Vector2(WindowText.ink(label), label.size.y))


func test_r1_tabs_with_pictures() -> void:
	var looks: Dictionary[PackedByteArray, bool] = {}
	for id: StringName in CampIcons.TABS:
		looks[CampIcons.picture(id).get_image().get_data()] = true
	assert_eq(looks.size(), CampTabs.NAMES.size(), "one picture a tab, no two alike")
	for room: Vector2i in ROOMS:
		var main: Main = _late_camp_with_a_haul(room)
		# A building opened too: a tab with nothing in it yet has a dim picture (spec 368).
		main.simulation.expedition.travel.guardians_beaten[&"mossy_hollow"] = true
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.PETS)
		var row: Array[Rect2] = []
		for i: int in shop.tab_buttons.size():
			var tab: UiButton = shop.tab_buttons[i]
			var what: String = "%s, %s" % [room, CampTabs.NAMES[i]]
			assert_eq(tab.text, CampTabs.NAMES[i], what)
			assert_eq(tab.icon, CampIcons.picture(CampIcons.TABS[i]), "%s: its picture" % what)
			assert_eq(tab.icon_rect().size, PICTURE, "%s: whole" % what)
			assert_gte(tab.name_rect().position.x, tab.icon_rect().end.x, "%s: before" % what)
			var whole := Rect2(Vector2.ZERO, tab.size)
			assert_true(whole.encloses(tab.icon_rect()), "%s: inside" % what)
			assert_true(whole.encloses(tab.name_rect()), "%s: no word clipped" % what)
			assert_eq(tab.lit, i == ShopWindow.Page.PETS, "%s: lit when it shows" % what)
			row.append(tab.get_global_rect())
			# A tag at its longest covers no neighbour's picture or words.
			shop.tabs.pin(i, 99, 0.0)
			if i > 0:
				var before: UiBadge = shop.tabs.tags[i - 1]
				var clear: Rect2 = _placed(tab, tab.icon_rect().merge(tab.name_rect()))
				assert_false(before.get_global_rect().intersects(clear), "%s: no tag on it" % what)
		var round_button: UiButton = shop.tabs.round_button.button
		assert_true(round_button.is_visible_in_tree(), "%s: the round's button" % room)
		row.append(round_button.get_global_rect())
		var whole_row: Rect2 = shop.get_global_rect()
		for i: int in row.size():
			assert_true(whole_row.encloses(row[i]), "%s: %d in the window" % [room, i])
			assert_almost_eq(row[i].get_center().y, row[0].get_center().y, 0.6, "one row")
			for j: int in i:
				assert_false(row[i].intersects(row[j]), "%s: %d and %d apart" % [room, i, j])
		main.free()


func test_r2_nothing_between_the_scene_and_the_tabs() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _late_camp_with_a_haul(room)
		for page: ShopWindow.Page in ShopWindow.Page.values():
			var shop: ShopWindow = await _camp_on(main, page)
			var what: String = "%s, %s" % [room, CampTabs.NAMES[page]]
			var scene: Rect2 = shop.campsite.get_global_rect()
			var tabs: Rect2 = shop.tabs.get_global_rect()
			assert_eq(tabs.position.y, scene.end.y + ShopWindow.TABS_GAP, "%s: right under" % what)
			assert_eq(scene.size.y, SCENE_TALL[room], "%s: the scene as it was" % what)
			assert_eq(
				shop.strip.is_visible_in_tree(), page == ShopWindow.Page.WORKS, "%s: tiles" % what
			)
			var round_button: UiButton = shop.tabs.round_button.button
			assert_true(round_button.is_visible_in_tree(), "%s: the button" % what)
			assert_eq(round_button.get_global_rect().end.x, tabs.end.x, "%s: right end" % what)
			assert_eq(
				shop.heroes_scroll.custom_minimum_size.y,
				TAB_WAS[room] + ROW_TOOK,
				"%s: the row's height is the tabs'" % what
			)
		main.free()


func test_r2_the_button_comes_with_what_it_could_collect() -> void:
	for brings: String in ["a hero", "the board"]:
		var main: Main = _main(ROOM_LARGE)
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.UPGRADES)
		var button: UiButton = shop.tabs.round_button.button
		assert_false(button.is_visible_in_tree(), "a new camp has none")
		if brings == "a hero":
			_bench_classes(main.simulation, [RANGER] as Array[StringName])
			main.simulation.expedition.travel.open[CLAYPITS] = true
		else:
			main.simulation.requests.open_board()
		await _play_still(main)
		assert_false(button.is_visible_in_tree(), "%s: nothing to collect yet" % brings)
		if brings == "a hero":
			main.simulation.gathering.restore(10, CLAYPITS, TRIP, 0, 60, true)
		else:
			var id: StringName = Content.request_ids()[0]
			main.simulation.requests.restore(0, id, CLAYPITS, Content.request(id).count, 0)
		await _play_still(main)
		assert_true(button.is_visible_in_tree(), "%s brings it" % brings)
		assert_eq(button.text, CampRound.COLLECT)
		assert_true(button.offers, "gold: something waits")
		assert_string_contains(_camp_tip(main, button)[1], "Collects every hero back")
		if brings == "a hero":
			_click_on(main, button)
			await _play_still(main)
			main.simulation.step()
			await _play_still(main)
			assert_eq(button.text, CampRound.AGAIN)
			assert_string_contains(_camp_tip(main, button)[1], "Sends each hero")
		main.free()


func test_r3_the_works_own_row() -> void:
	for room: Vector2i in ROOMS:
		var main: Main = _main(room)
		var open: Dictionary[StringName, bool] = main.simulation.expedition.travel.open
		open[Content.workshop(APOTHECARY).opened_by] = true
		var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.WORKS)
		assert_eq(_seen_tiles(shop.strip), [KILN, APOTHECARY] as Array[StringName], "%s" % room)
		var kiln: CampTile = shop.strip.tile_of(KILN)
		assert_eq(kiln.value.text, "Closed")
		for part: Label in [kiln.title, kiln.value]:
			assert_eq(_colour(part), UiColours.colour(UiColours.FAINT), "a closed one is faint")
		_click_on(main, kiln)
		await _play_still(main)
		_only_panel(shop, KILN, "%s, early" % room)
		main.free()

		main = _late_camp(room)
		shop = await _camp_on(main, ShopWindow.Page.WORKS)
		var all: Array[StringName] = [KILN, APOTHECARY, DRAUGHTS, BEACON, TREE]
		assert_eq(_seen_tiles(shop.strip), all, "%s: a tile each" % room)
		var looks: Dictionary[Texture2D, bool] = {}
		for id: StringName in [TREE, BEACON, DRAUGHTS, APOTHECARY, KILN]:
			var what: String = "%s, %s" % [room, id]
			var tile: CampTile = shop.strip.tile_of(id)
			assert_eq(tile.picture.texture, CampIcons.picture(id), "%s: its picture" % what)
			assert_eq(tile.picture.size, PICTURE, what)
			looks[tile.picture.texture] = true
			assert_eq(tile.title.text, CampReadings.name_of(id), "%s: its name" % what)
			assert_false(tile.value.text.is_empty(), "%s: its value" % what)
			_click_on(main, tile)
			for i: int in PAN_FRAMES:
				_frame(main, 0)
			await _play_still(main)
			_only_panel(shop, id, what)
			assert_eq(_lit_tiles(shop.strip), [id] as Array[StringName], "%s: lit" % what)
			var stands: StringName = APOTHECARY if id == DRAUGHTS else id
			var at: float = shop.campsite.place_of(stands).x
			assert_between(at, 0.0, shop.campsite.size.x, "%s: in view" % what)
		assert_eq(looks.size(), all.size(), "no two pictures alike")
		main.free()


func test_r3_a_workshop_added_as_data_alone_has_its_tile() -> void:
	var loom: WorkshopDef = Content.workshop(KILN).duplicate() as WorkshopDef
	loom.id = LOOM
	loom.display_name = "Loom"
	_loom_added = true
	_put_content(Content.Kind.WORKSHOPS, LOOM, loom)
	var sim := Simulation.new(7)
	var strip := CampStrip.new()
	add_child_autofree(strip)
	strip.setup(sim, WorksTab.order(), ShopWindow.WIDE)
	strip.refresh(KILN)
	assert_eq(_seen_tiles(strip), [KILN, APOTHECARY, LOOM] as Array[StringName], "after the two")
	var tile: CampTile = strip.tile_of(LOOM)
	assert_eq([tile.title.text, tile.value.text], ["Loom", "Closed"])
	sim.expedition.travel.open[loom.opened_by] = true
	sim.party.gold = loom.level_gold[0]
	strip.refresh(KILN)
	assert_eq([tile.value.text, tile.waits], ["Build", true], "and waits as any does")
	var waits := CampWaits.new()
	waits.setup(sim)
	waits.refresh()
	assert_true(waits.works.has(LOOM), "counted too")


## Work [param id]'s panel is the only one that shows, under the row, and its heading is its own.
func _only_panel(shop: ShopWindow, id: StringName, what: String) -> void:
	assert_eq(shop.works.chosen(), id, "%s: chosen" % what)
	var shown: Array[Control] = []
	for part: Node in shop.works.get_children():
		if part is Control and part != shop.strip and (part as Control).visible:
			shown.append(part as Control)
	assert_eq(shown.size(), 1, "%s: one panel" % what)
	assert_gte(shown[0].get_global_rect().position.y, shop.strip.get_global_rect().end.y, what)
	assert_true(
		shop.works_scroll.get_global_rect().grow(0.5).encloses(shown[0].get_global_rect()),
		"%s: with nothing to scroll" % what
	)
	var names: Array[String] = []
	for other: StringName in Content.workshop_ids():
		if other != id:
			names.append(Content.workshop(other).display_name)
	for other: StringName in Content.great_work_ids():
		if other != id:
			names.append(Content.great_work(other).display_name)
	var heading: Node = shown[0].find_child("Heading", true, false)
	for part: Node in heading.find_children("*", "Control", true, false):
		var says: String = ""
		if part is Label:
			says = (part as Label).text
		elif part is Button:
			says = (part as Button).text
		assert_false(names.has(says), "%s: its heading names %s" % [what, says])


func test_r4_gathering_and_the_board_are_told_by_their_tabs() -> void:
	var main: Main = _late_camp(ROOM_LARGE)
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	assert_null(shop.strip.tile_of(CampReadings.GATHERING))
	assert_null(shop.strip.tile_of(CampReadings.BOARD))
	var opens: Dictionary[StringName, ShopWindow.Page] = {
		KILN: ShopWindow.Page.WORKS,
		APOTHECARY: ShopWindow.Page.WORKS,
		CampReadings.GREAT_WORK: ShopWindow.Page.WORKS,
		CampReadings.GATHERING: ShopWindow.Page.HEROES,
		CampReadings.BOARD: ShopWindow.Page.REQUESTS,
		CampReadings.TRADER: ShopWindow.Page.REQUESTS,
	}
	# Only the seedling can be paid for: the watch's one tile for the great works speaks of it.
	sim.works.restore_material(&"tonic", 12)
	for id: StringName in CampWatch.SHOWN:
		assert_not_null(main.hud.camp_watch.tile_of(id), "the watch keeps %s" % id)
		main.hud.camp_watch.tile_of(id).pressed.emit()
		await _play_still(main)
		assert_true(shop.is_open(), "%s opens the Camp" % id)
		assert_eq(shop.page(), opens[id], "%s: its tab" % id)
		if opens[id] == ShopWindow.Page.WORKS:
			assert_eq(
				shop.works.chosen(),
				TREE if id == CampReadings.GREAT_WORK else id,
				"%s: its work" % id
			)
		main.ui.windows.close_window(ShopWindow.ID)
		await _play_still(main)
	# In the row, the Beacon's tile is the Beacon's whatever can be paid for.
	shop = await _camp_on(main, ShopWindow.Page.WORKS)
	_click_on(main, shop.strip.tile_of(BEACON))
	await _play_still(main)
	assert_eq(shop.works.chosen(), BEACON)


func test_r5_one_count_of_what_waits() -> void:
	var main: Main = _main(ROOM_LARGE)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	sim.party.gold = 0
	var none: Array[StringName] = []
	await _waiting_are(main, none, "nothing built, no gold")
	# No event tells of gold: it is seen all the same, as it comes and as it goes.
	sim.party.gold = Content.workshop(APOTHECARY).level_gold[0]
	_frame(main, 1)
	await _waiting_are(main, [APOTHECARY], "it can be built", false)
	sim.party.gold = Content.workshop(KILN).level_gold[0]
	_frame(main, 1)
	await _waiting_are(main, [KILN, APOTHECARY], "both can", false)
	sim.party.gold = 0
	_frame(main, 1)
	await _waiting_are(main, none, "the gold is spent", false)
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works.restore_workshop(APOTHECARY, 1, 0, 0, 0)
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 0)
	await _waiting_are(main, none, "both idle, nothing to feed them")
	for id: StringName in Content.workshop(KILN).inputs:
		sim.party.set_resource(id, 1000)
	await _waiting_are(main, [KILN], "the kiln can be fed")
	sim.works.restore_workshop(KILN, 2, 1, BATCH_LONG, 0)
	await _waiting_are(main, none, "it fires, with room for another")
	sim.works.restore_material(&"tonic", 12)
	await _waiting_are(main, [DRAUGHTS, TREE], "a draught, a seedling")
	sim.draughts.restore(&"keen_draught", BATCH_LONG)
	await _waiting_are(main, [TREE], "one runs")
	sim.works.restore_material(&"firebrick", 20)
	await _waiting_are(main, [BEACON, TREE], "each great work for itself")
	sim.works.great.restore(BEACON, 4)
	sim.works.great.restore(TREE, 4)
	await _waiting_are(main, none, "both finished")
	# The button is the sum of the tabs, the build among them.
	main.free()
	main = _main(ROOM_LARGE)
	sim = main.simulation
	sim.expedition.travel.open[Content.workshop(KILN).opened_by] = true
	sim.party.gold = Content.workshop(KILN).level_gold[0]
	_bench_classes(sim, [RANGER] as Array[StringName])
	sim.gathering.restore(10, CLAYPITS, TRIP, 0, 60, true)
	_count_again(main)
	var sum: int = 0
	for page: ShopWindow.Page in ShopWindow.Page.values():
		sum += main.hud.shop.waiting_on(page)
	assert_eq(main.hud.shop.waiting_on(ShopWindow.Page.WORKS), 1, "setup: the kiln to build")
	assert_eq(main.hud.shop.badge(), sum, "the button's number")
	# Where a tag shows, as the wiki tells it.
	var page_text: String = FileAccess.get_file_as_string("res://docs/wiki/camp.html")
	assert_true(page_text.contains("on every tab but the one showing"), "the wiki")
	assert_false(page_text.contains("the tab shown as well"), "nowhere told otherwise")


## Of the works, exactly [param waiting] have a gold tile and are counted on the Works tab's tag,
## what waits counted afresh unless [param heard] is false.
func _waiting_are(main: Main, waiting: Array[StringName], what: String, heard: bool = true) -> void:
	var shop: ShopWindow = main.hud.shop
	if heard:
		_count_again(main)
	assert_eq(shop.waits.works, waiting, "%s: counted" % what)
	await _camp_on(main, ShopWindow.Page.UPGRADES)
	var tag: UiBadge = shop.tabs.tags[ShopWindow.Page.WORKS]
	assert_eq(tag.is_visible_in_tree(), not waiting.is_empty(), "%s: the tag" % what)
	assert_eq(tag.count, waiting.size(), "%s: its number" % what)
	await _camp_on(main, ShopWindow.Page.WORKS)
	var gold: Array[StringName] = []
	for tile: CampTile in shop.strip.tiles:
		if tile.waits and tile.is_visible_in_tree():
			gold.append(tile.id)
	assert_eq(gold, waiting, "%s: the gold tiles" % what)


func test_r6_a_tiles_words_never_meet() -> void:
	assert_eq(UiFormat.duration(2881.0, true), "49 min", "up to the minute")
	assert_eq(UiFormat.duration(2940.0, true), "49 min")
	assert_eq(UiFormat.duration(60.0, true), "1 min")
	assert_eq(UiFormat.duration(0.5, true), "1 min")
	assert_eq(UiFormat.duration(0.0, true), "1 min")
	assert_eq(UiFormat.duration(3601.0, true), "1 h 1 min")
	for room: Vector2i in ROOMS:
		var main: Main = _late_camp(room)
		await _camp_on(main, ShopWindow.Page.WORKS)
		main.ui.windows.close_window(ShopWindow.ID)
		await _play_still(main)
		for state: Callable in _states(main.simulation):
			state.call()
			_words_apart(main, "%s" % room)
		main.free()


## Each state a tile's reading can be in, longest words and last minutes among them, as what
## brings it about in [param sim].
func _states(sim: Simulation) -> Array[Callable]:
	var states: Array[Callable] = []
	var no_offers: Array[StringName] = [&"", &"", &""]
	var none_done: Array[bool] = [false, false, false]
	for id: StringName in Content.workshop_ids():
		for level: int in [0, 1]:
			for gold: int in [0, 100_000_000]:
				states.append(
					func() -> void:
						sim.works.restore_workshop(id, level, 0, 0, 0)
						sim.party.gold = gold
				)
		for left: int in [SOON, Content.workshop(id).batch_ticks(1)]:
			states.append(sim.works.restore_workshop.bind(id, 1, 1, left, 0))
	for id: StringName in Content.draught_ids():
		for left: int in [SOON, Content.draught(id).ticks()]:
			states.append(sim.draughts.restore.bind(id, left))
	states.append(sim.draughts.restore.bind(&"", 0))
	for id: StringName in Content.great_work_ids():
		var def: GreatWorkDef = Content.great_work(id)
		for stage: int in def.stages() + 1:
			var price: int = def.stage_prices[mini(stage, def.stages() - 1)]
			for held: int in [0, price - 1, price]:
				states.append(
					func() -> void:
						sim.works.great.restore(id, stage)
						sim.works.restore_material(def.material, held)
				)
	for id: StringName in Content.trip_ids():
		for left: int in [SOON, Content.trip(id).ticks()]:
			states.append(sim.gathering.restore.bind(10, CLAYPITS, id, left, 60, false))
	states.append(sim.gathering.restore.bind(10, CLAYPITS, TRIP, 0, 60, true))
	states.append(sim.party.bench.clear)
	for id: StringName in Content.request_ids():
		var count: int = Content.request(id).count
		for done: int in [0, count - 1, count]:
			states.append(sim.requests.restore.bind(0, id, CLAYPITS, done, 0))
	for left: int in [SOON, GamePace.ticks_in(Trader.STAY_MINUTES * 60.0)]:
		states.append(sim.trader.restore.bind(true, left, no_offers, none_done))
	states.append(sim.trader.restore.bind(false, SOON, no_offers, none_done))
	return states


## Every tile of the Works row and of the frame's watch keeps its name clear of its value.
func _words_apart(main: Main, where: String) -> void:
	main.hud.camp_watch.refresh()
	main.hud.shop.strip.refresh(KILN)
	var tiles: Array[CampTile] = main.hud.camp_watch.tiles.duplicate()
	tiles.append_array(main.hud.shop.strip.tiles)
	for tile: CampTile in tiles:
		var said: String = "%s: %s '%s'" % [where, tile.title.text, tile.value.text]
		assert_gt(tile.size.x, 0.0, said)
		assert_false(tile.value.text.contains("minute"), "%s in figures" % said)
		assert_gt(_inked(tile.value).position.x, _inked(tile.title).end.x, "%s apart" % said)
		assert_lte(_inked(tile.value).end.x, tile.size.x, "%s inside" % said)
		if tile.picture != null:
			assert_lte(tile.picture.position.x + PICTURE.x, tile.title.position.x, said)


func test_r7_still_frames_cost_nothing() -> void:
	var main: Main = _late_camp(ROOM_LARGE)
	main.simulation.works.restore_workshop(KILN, 1, 1, BATCH_LONG, 0)
	for page: ShopWindow.Page in [ShopWindow.Page.WORKS, ShopWindow.Page.PETS]:
		var shop: ShopWindow = await _camp_on(main, page)
		await _play_still(main)
		var what: String = CampTabs.NAMES[page]
		var done: Array[int] = [0]
		var count: Callable = func() -> void: done[0] += 1
		var watched: Array[Signal] = [shop.strip.sort_children, shop.tabs.sort_children]
		watched.append(shop.works.sort_children)
		for tile: CampTile in shop.strip.tiles:
			watched.append(tile.draw)
			watched.append(tile.bar.draw)
		for tab: UiButton in shop.tab_buttons:
			watched.append(tab.draw)
		watched.append(shop.tabs.round_button.button.draw)
		for told: Signal in watched:
			told.connect(count)
		var changes: int = WindowText.changes
		var worded: int = shop.strip.worded
		assert_gt(worded, 0, "%s: setup, the tiles are worded" % what)
		for i: int in 10:
			_frame(main, 0)
			await _frames()
		assert_eq(done[0], 0, "%s: nothing laid out or drawn" % what)
		assert_eq(shop.strip.worded, worded, "%s: no tile worded" % what)
		assert_eq(WindowText.changes, changes, "%s: nothing worded" % what)
		if page == ShopWindow.Page.PETS:
			main.simulation.works.restore_workshop(APOTHECARY, 1, 1, BATCH_LONG, 0)
			_frame(main, 0)
			assert_eq(shop.strip.worded, worded, "off the Works tab no tile is looked at")
		for told: Signal in watched:
			told.disconnect(count)
