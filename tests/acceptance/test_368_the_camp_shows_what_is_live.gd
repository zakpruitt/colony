extends CampFixture
## Acceptance tests for specs/368-the-camp-shows-what-is-live/spec.md, one per requirement or
## more. "New" is a new game; "full" a colony with something in every tab.

const ROOMS: Array[Vector2i] = [ROOM_SMALL, ROOM_LARGE]
const UPGRADES: ShopWindow.Page = ShopWindow.Page.UPGRADES
const BUILDINGS: ShopWindow.Page = ShopWindow.Page.COLONY
const HEROES: ShopWindow.Page = ShopWindow.Page.HEROES
const PETS: ShopWindow.Page = ShopWindow.Page.PETS
const WORKS: ShopWindow.Page = ShopWindow.Page.WORKS
const REQUESTS: ShopWindow.Page = ShopWindow.Page.REQUESTS
const FORAGERS: StringName = &"foragers"
const BENCH: Array[StringName] = [&"knight", &"cleric", &"tinker", &"mage"]
const RICH: int = 100_000_000


## Beats every guardian of [param sim], which opens every area and building.
static func _beat_all(sim: Simulation) -> void:
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.guardians_beaten[area] = true


## Something in every tab: heroes at camp, every building open, workshops built, three requests
## and the trader with three offers.
func _fill(main: Main) -> void:
	var sim: Simulation = main.simulation
	_beat_all(sim)
	_bench_classes(sim, BENCH)
	for id: StringName in Content.pet_ids():
		sim.pets.give(id)
	for id: StringName in Content.workshop_ids():
		sim.works.restore_workshop(id, 1, 1, BATCH_LONG, 3)
	open_board(sim)
	_frame(main, 1)
	var offers: Array[StringName] = Content.trade_ids().slice(0, Trader.PLACES)
	sim.trader.restore(true, 100_000, offers, [false, false, false] as Array[bool])


static func _master(sim: Simulation, ids: Array[StringName]) -> void:
	for id: StringName in ids:
		sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)


static func _shelf_ids(shelf: UpgradeDef.Shelf) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: StringName in Content.upgrade_ids():
		if Content.upgrade(id).shelf == shelf:
			found.append(id)
	return found


## [param ids]' rows as they stand on screen: down the left column, then down the right.
func _as_they_stand(shop: ShopWindow, ids: Array[StringName]) -> Array[ShopRow]:
	var found: Array[ShopRow] = []
	for id: StringName in ids:
		found.append(Shelves.row_of(shop, id))
	found.sort_custom(
		func(a: ShopRow, b: ShopRow) -> bool:
			var one: Vector2 = a.global_position
			var other: Vector2 = b.global_position
			return one.x < other.x if one.x != other.x else one.y < other.y
	)
	return found


static func _ids_of(rows: Array[ShopRow]) -> Array[StringName]:
	var found: Array[StringName] = []
	for row: ShopRow in rows:
		found.append(row.id)
	return found


## The strongest alpha of [param picture].
static func _strongest(picture: Texture2D) -> float:
	var image: Image = picture.get_image()
	var most: float = 0.0
	for y: int in image.get_height():
		for x: int in image.get_width():
			most = maxf(most, image.get_pixel(x, y).a)
	return most


## Tab [param page] is drawn faint, or, with [param faint] false, as the others are.
func _tab_reads(shop: ShopWindow, page: ShopWindow.Page, faint: bool, what: String) -> void:
	var tab: UiButton = shop.tab_buttons[page]
	var said: String = "%s: %s" % [what, CampTabs.NAMES[page]]
	var ink: Color = UiColours.colour(UiColours.FAINT)
	if not faint:
		ink = UiColours.colour(UiColours.BONE if tab.lit else UiColours.SOFT)
	assert_eq(tab.text_drawn, ink, "%s: its name" % said)
	var strength: float = UiButton.ICON_OFF.a if faint else 1.0
	assert_almost_eq(_strongest(tab.icon), strength, 0.01, "%s: its picture" % said)
	assert_false(tab.disabled, "%s: it can be clicked" % said)


# --- R1 ------------------------------------------------------------------------


## Opens the first thing there is on tab [param page].
static func _open_first(sim: Simulation, page: ShopWindow.Page) -> void:
	match page:
		BUILDINGS:
			sim.expedition.travel.guardians_beaten[&"mossy_hollow"] = true
		WORKS:
			sim.expedition.travel.open[Content.workshop(WorksTab.order()[0]).opened_by] = true
		REQUESTS:
			open_board(sim)


func test_r1_a_tab_with_nothing_in_it_yet_is_faint() -> void:
	var opens: Array[ShopWindow.Page] = [BUILDINGS, WORKS, REQUESTS]
	for page: ShopWindow.Page in opens:
		var main: Main = _main()
		var shop: ShopWindow = await _camp_on(main, UPGRADES)
		for each: ShopWindow.Page in ShopWindow.Page.values():
			_tab_reads(shop, each, opens.has(each), "a new game")
		assert_eq(
			_camp_tip(main, shop.tab_buttons[page])[1], CampTabs.TIPS[page], "today's tooltip"
		)
		_click_on(main, shop.tab_buttons[page])
		mouse_move(Vector2(1, 1))
		await _play_still(main)
		await wait_seconds(UiButton.EASE_SECONDS * 2.0)
		assert_eq(shop.page(), page, "a click still shows it")
		_tab_reads(shop, page, true, "showing, still shut")
		_open_first(main.simulation, page)
		await _play_still(main)
		for each: ShopWindow.Page in ShopWindow.Page.values():
			var shut: bool = opens.has(each) and each != page
			_tab_reads(shop, each, shut, "%s opened" % CampTabs.NAMES[page])
		main.free()


func test_r1_the_trader_opens_requests_too() -> void:
	var main: Main = _main()
	var shop: ShopWindow = await _camp_on(main, UPGRADES)
	_tab_reads(shop, REQUESTS, true, "nobody has come")
	var none: Array[StringName] = [&"", &"", &""]
	main.simulation.trader.restore(false, 9000, none, [false, false, false] as Array[bool])
	await _play_still(main)
	_tab_reads(shop, REQUESTS, false, "the trader is known")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_window_keeps_its_place() -> void:
	var scrolled: int = 0
	# Each room, then the small one with two hero windows open, over which the shelves scroll.
	for i: int in 3:
		var room: Vector2i = ROOMS[i % ROOMS.size()]
		var heroes_open: int = 2 if i == 2 else 0
		var first: Array[Rect2] = []
		for full: bool in [false, true]:
			var main: Main = _main(room)
			_open_hero_windows(main, heroes_open)
			if full:
				_fill(main)
			for page: ShopWindow.Page in ShopWindow.Page.values():
				var shop: ShopWindow = await _camp_on(main, page)
				var what: String = (
					"%s, over %d, %s, %s" % [room, heroes_open, full, CampTabs.NAMES[page]]
				)
				var stands: Array[Rect2] = [
					shop.window().get_global_rect(),
					shop.campsite.get_global_rect(),
					shop.tabs.round_button.get_global_rect(),
					shop.window().close_button.get_global_rect(),
				]
				if first.is_empty():
					first = stands
				assert_eq(stands, first, "%s: all where they were" % what)
				var scroll: ScrollContainer = _scroll_of(shop, page)
				var held := scroll.get_child(0) as Control
				var over: bool = held.size.y > scroll.size.y
				assert_eq(
					scroll.get_v_scroll_bar().visible, over, "%s: a bar only to scroll" % what
				)
				scrolled += 1 if over else 0
				scroll.scroll_vertical = 1000
				assert_eq(scroll.scroll_vertical > 0, over, "%s: it scrolls or not" % what)
			main.free()
	assert_gt(scrolled, 0, "(a tab with a bar was among them)")


static func _scroll_of(shop: ShopWindow, page: ShopWindow.Page) -> ScrollContainer:
	var scrolls: Array[ScrollContainer] = [
		shop.upgrades_scroll,
		shop.colony_scroll,
		shop.heroes_scroll,
		shop.pets_scroll,
		shop.works_scroll,
		shop.requests_scroll,
	]
	return scrolls[page]


# --- R3 ------------------------------------------------------------------------


func test_r3_what_is_mastered_steps_aside() -> void:
	var shelves: Dictionary[ShopWindow.Page, UpgradeDef.Shelf] = {
		UPGRADES: UpgradeDef.Shelf.CAMP, BUILDINGS: UpgradeDef.Shelf.COLONY
	}
	for page: ShopWindow.Page in shelves:
		var ids: Array[StringName] = _shelf_ids(shelves[page])
		var some: Array[StringName] = [ids[1], ids[3]]
		var none: Array[StringName] = []
		for mastered: Array[StringName] in [none, some, ids]:
			var main: Main = _main(ROOM_SMALL)
			_beat_all(main.simulation)
			_bench_classes(main.simulation, BENCH)
			_master(main.simulation, mastered)
			var shop: ShopWindow = await _camp_on(main, page)
			var what: String = "%s, %d mastered" % [CampTabs.NAMES[page], mastered.size()]
			var wanted: Array[StringName] = ids.filter(
				func(id: StringName) -> bool: return not mastered.has(id)
			)
			wanted.append_array(mastered)
			var rows: Array[ShopRow] = _as_they_stand(shop, ids)
			assert_eq(_ids_of(rows), wanted, "%s: for sale, then mastered" % what)
			var seen: Rect2 = _scroll_of(shop, page).get_global_rect()
			for row: ShopRow in rows:
				var said: String = "%s: %s" % [what, row.id]
				if mastered.has(row.id):
					_check_short(row, said)
					continue
				assert_eq(row.size.y, float(ShopRow.HEIGHT), "%s: a whole row" % said)
				assert_true(row.buy_button.is_visible_in_tree(), "%s: its price" % said)
				if mastered.size() == 2:
					assert_true(seen.encloses(row.get_global_rect()), "%s: unscrolled" % said)
			main.free()


## [param row] is short: its name, what it gives and Mastered on one line, none over another, and
## nothing of a row for sale.
func _check_short(row: ShopRow, said: String) -> void:
	assert_lte(row.size.y, ShopRow.HEIGHT / 2.0, "%s: no taller than half a row" % said)
	var line: Array[Label] = [row.name_label, row.gives_label]
	if row.now_label.visible:
		line.append(row.now_label)
	line.append(row.mastered_label)
	var end: float = row.global_position.x
	for label: Label in line:
		assert_true(label.is_visible_in_tree(), "%s: %s shows" % [said, label.name])
		var ink: Rect2 = _ink_rect(label)
		assert_eq(ink.position.y, _ink_rect(line[0]).position.y, "%s: on one line" % said)
		assert_gt(ink.position.x, end, "%s: %s clear of what is before it" % [said, label.name])
		assert_true(row.get_global_rect().encloses(ink), "%s: %s whole" % [said, label.name])
		end = ink.end.x
	var tick: Rect2 = row.mastered_check.get_global_rect()
	assert_gt(tick.position.x, _ink_rect(line[-2]).end.x, "%s: the tick clear too" % said)
	for gone: Control in [row.pips, row.rank_label, row.buy_button, row.arrow_label]:
		assert_false(gone.is_visible_in_tree(), "%s: no %s" % [said, gone.name])


func test_r3_a_row_mastered_as_it_shows_steps_aside() -> void:
	for reopened: bool in [false, true]:
		var main: Main = _main(ROOM_SMALL)
		var sim: Simulation = main.simulation
		_beat_all(sim)
		sim.party.gold = RICH
		for id: StringName in Content.resource_ids():
			sim.party.set_resource(id, RICH)
		var ids: Array[StringName] = _shelf_ids(UpgradeDef.Shelf.COLONY)
		var top: int = Content.upgrade(FORAGERS).max_rank
		sim.upgrades.set_rank(FORAGERS, top - 2)
		var shop: ShopWindow = await _camp_on(main, BUILDINGS)
		var row: ShopRow = Shelves.row_of(shop, FORAGERS)
		assert_ne(ids[-1], FORAGERS, "setup: a row for sale after it")
		assert_eq(_ids_of(_as_they_stand(shop, ids)), ids, "setup: today's order")
		await _numbers_buy(main, ids)
		var stood: Array[Rect2] = _rects_of(shop, ids)
		var spot: Vector2 = row.buy_button.get_global_rect().get_center()
		# Clicked until its top rank, the pointer held on its price.
		for i: int in 2:
			await _click_there(main, spot)
		assert_eq(sim.upgrades.rank(FORAGERS), top, "its last rank bought")
		assert_eq(_rects_of(shop, ids), stood, "no row has moved")
		assert_true(row.mastered_label.is_visible_in_tree(), "it reads Mastered where it is")
		assert_false(row.buy_button.is_visible_in_tree(), "with no price")
		assert_true(row.pips.is_visible_in_tree(), "and is whole")
		var ranks: Array[int] = _ranks(sim, ids)
		for i: int in 2:
			await _click_there(main, spot)
		assert_eq(_ranks(sim, ids), ranks, "more clicks on that spot buy nothing")
		assert_eq(_rects_of(shop, ids), stood, "and still no row has moved")
		await _numbers_buy(main, ids)
		assert_eq(_rects_of(shop, ids), stood, "nor by the keys")
		# The tab shown again: chosen, or the Camp opened on it.
		if reopened:
			main.ui.windows.close_window(ShopWindow.ID)
			await _play_still(main)
			assert_eq(await _opened_on(main), BUILDINGS, "opened on it again")
		else:
			shop.set_page(UPGRADES)
			await _play_still(main)
			shop.set_page(BUILDINGS)
			await _play_still(main)
		assert_eq(_as_they_stand(shop, ids)[-1], row, "it has stepped to the end")
		_check_short(row, "shown again")
		await _numbers_buy(main, ids)
		main.free()


## A click at [param spot], the pointer left there, played and laid out.
func _click_there(main: Main, spot: Vector2) -> void:
	_click_ui(main.ui, spot)
	_frame(main)
	await _play_still(main)


static func _rects_of(shop: ShopWindow, ids: Array[StringName]) -> Array[Rect2]:
	var found: Array[Rect2] = []
	for id: StringName in ids:
		found.append(Shelves.row_of(shop, id).get_global_rect())
	return found


static func _ranks(sim: Simulation, ids: Array[StringName]) -> Array[int]:
	var found: Array[int] = []
	for id: StringName in ids:
		found.append(sim.upgrades.rank(id))
	return found


## Every row of [param ids] still for sale but [constant FORAGERS] keeps the number of its place in
## shop order, and that key buys it. The list, which a key scrolls to its row, is left at its top.
func _numbers_buy(main: Main, ids: Array[StringName]) -> void:
	var sim: Simulation = main.simulation
	for i: int in ids.size():
		var top: int = Content.upgrade(ids[i]).max_rank
		var before: int = sim.upgrades.rank(ids[i])
		if ids[i] == FORAGERS or before >= top - 1:
			continue
		var sold: ShopRow = Shelves.row_of(main.hud.shop, ids[i])
		assert_true(sold.key_label.is_visible_in_tree(), "%s: its key" % ids[i])
		assert_eq(sold.key_label.text, str(i + 1), "%s: the number it had" % ids[i])
		press((KEY_0 + sold.key_label.text.to_int()) as Key)
		_frame(main)
		assert_eq(sim.upgrades.rank(ids[i]), before + 1, "%s: its number buys it" % ids[i])
	await _play_still(main)
	main.hud.shop.colony_scroll.scroll_vertical = 0
	await _play_still(main)


# --- R4 ------------------------------------------------------------------------


## The tab [param main]'s Camp shows, opened by its key.
func _opened_on(main: Main) -> ShopWindow.Page:
	_press(main, KEY_U)
	await _play_still(main)
	assert_true(main.hud.shop.is_open(), "(it opened)")
	return main.hud.shop.page()


func test_r4_the_camp_does_not_open_on_a_finished_tab() -> void:
	var camp: Array[StringName] = _shelf_ids(UpgradeDef.Shelf.CAMP)
	var colony: Array[StringName] = _shelf_ids(UpgradeDef.Shelf.COLONY)
	var main: Main = _main()
	_beat_all(main.simulation)
	_master(main.simulation, camp.slice(1))
	assert_eq(await _opened_on(main), UPGRADES, "one upgrade left: as today")
	main.free()
	main = _main()
	_beat_all(main.simulation)
	_master(main.simulation, camp)
	assert_eq(await _opened_on(main), BUILDINGS, "upgrades mastered: the next with one to buy")
	assert_true(main.hud.shop.tab_buttons[BUILDINGS].lit, "its button lit")
	assert_true(main.hud.shop.colony_scroll.is_visible_in_tree(), "and its rows seen")
	main.free()
	main = _main()
	_beat_all(main.simulation)
	_master(main.simulation, camp + colony)
	assert_eq(await _opened_on(main), HEROES, "both mastered: a hero still to recruit")
	main.free()
	main = _main()
	_beat_all(main.simulation)
	_master(main.simulation, camp + colony)
	for class_id: StringName in Content.hero_class_ids():
		if not main.simulation.party.has_class(class_id):
			main.simulation.party.artifacts.append(class_id)
			_bench_classes(main.simulation, [class_id] as Array[StringName])
	assert_eq(await _opened_on(main), WORKS, "everyone recruited, and a pet is never bought")
	main.free()


func test_r4_the_tab_last_shown_is_kept() -> void:
	# A tab that was never a shelf is not finished by having nothing to sell.
	var main: Main = _main()
	_master(main.simulation, _shelf_ids(UpgradeDef.Shelf.CAMP))
	var shop: ShopWindow = main.hud.shop
	for page: ShopWindow.Page in [PETS, HEROES, WORKS]:
		await _camp_on(main, page)
		main.ui.windows.close_window(ShopWindow.ID)
		await _play_still(main)
		assert_eq(await _opened_on(main), page, "%s: as it was left" % CampTabs.NAMES[page])
		main.ui.windows.close_window(ShopWindow.ID)
	# From a finished tab that is not the first, it looks round past the last to the first.
	_beat_all(main.simulation)
	_master(main.simulation, _shelf_ids(UpgradeDef.Shelf.COLONY))
	await _camp_on(main, BUILDINGS)
	assert_eq(shop.page(), BUILDINGS, "chosen while open: it stays")
	main.ui.windows.close_window(ShopWindow.ID)
	assert_eq(await _opened_on(main), HEROES, "reopened: the next along")


func test_r4_a_tab_asked_for_is_shown() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	_beat_all(sim)
	_master(sim, Content.upgrade_ids())
	var shop: ShopWindow = main.hud.shop
	shop.set_page(UPGRADES)
	assert_eq(await _opened_on(main), UPGRADES, "asked for, then opened")
	main.ui.windows.close_window(ShopWindow.ID)
	assert_ne(await _opened_on(main), UPGRADES, "the ask is spent once it has been shown")
	_click_on(main, shop.tab_buttons[UPGRADES])
	await _play_still(main)
	assert_eq(shop.page(), UPGRADES, "its button clicked")
	shop.campsite.things.thing_picked.emit(FORAGERS)
	await _play_still(main)
	assert_eq(shop.page(), BUILDINGS, "a finished building clicked in the camp")
	main.ui.windows.close_window(ShopWindow.ID)
	main.hud.camp_watch.picked.emit(CampWorkshop.KILN)
	await _play_still(main)
	assert_eq(shop.page(), WORKS, "a work clicked on the main screen")
	assert_eq(shop.works.chosen(), CampWorkshop.KILN, "that work")


# --- R5 ------------------------------------------------------------------------


func test_r5_a_line_goes_with_what_it_divides() -> void:
	var main: Main = _main()
	var shop: ShopWindow = await _camp_on(main, REQUESTS)
	var asked: Node = shop.trader.get_parent()
	var line := asked.get_child(shop.trader.get_index() - 1) as ColorRect
	assert_not_null(line, "a hairline over the trader's part")
	assert_eq(shop.board.get_index(), line.get_index() - 1, "and under the board")
	assert_false(shop.trader.visible, "setup: the trader cannot come yet")
	assert_false(line.visible, "no line with nothing under it")
	assert_true(shop.board.is_visible_in_tree(), "the board stands alone")
	# A workshop that makes for a great work: raising one is what brings him.
	main.simulation.works.restore_workshop(&"apothecary", 1, 0, 0, 0)
	_frame(main, 0, TraderTab.READ_EVERY)
	await _play_still(main)
	assert_true(shop.trader.is_visible_in_tree(), "setup: now he can")
	assert_true(line.is_visible_in_tree(), "the line comes with his part")
	shop.trader.visible = false
	assert_false(line.visible, "and is hidden with it")
	shop.trader.visible = true
	assert_true(line.is_visible_in_tree(), "and back with it")
	# Another tab hides the whole page: the line is as it was when the tab shows again.
	shop.set_page(UPGRADES)
	shop.set_page(REQUESTS)
	assert_true(line.is_visible_in_tree(), "still there after another tab")
