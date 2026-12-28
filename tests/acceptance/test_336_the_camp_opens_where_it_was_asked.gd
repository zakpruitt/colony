extends CampFixture
## Acceptance tests for specs/336-the-camp-opens-where-it-was-asked/spec.md: R1 and R2 (R3 and R4
## are read from the code, R5 is the older specs' tests), with nine places at camp (spec 416) too.

const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const TREE: StringName = &"elder_tree"
const GATHERING: StringName = CampReadings.GATHERING
const BOARD: StringName = CampReadings.BOARD
const DRAUGHTS: StringName = DraughtsPanel.ID
## Where what is asked for stands in the camp; who is back stands anywhere.
const STANDS: Dictionary[StringName, StringName] = {
	KILN: KILN, BEACON: BEACON, TREE: TREE, DRAUGHTS: &"apothecary", BOARD: CampBoard.SPOT
}
## Seconds asleep, enough for a report.
const ASLEEP: int = 600


## The report after time away on screen, a row for each of [param stages]' next stages, its rows
## asking the Camp as [Main] has them ask.
func _report_asking(main: Main, stages: Array[StringName] = []) -> AwayWindow:
	var report := AwayReport.new()
	for id: StringName in stages:
		report.stages_payable[id] = 0
	var window: AwayWindow = main.ui.show_away(report, main.simulation.party, main.looks)
	window.asked.connect(main.hud.camp_watch.picked.emit)
	await _frames()
	return window


## The Camp is open on [param page], and on work [param work] when that is the Works tab, looked
## along to what was asked for.
func _opened_at(main: Main, page: ShopWindow.Page, work: StringName, what: String) -> void:
	var shop: ShopWindow = main.hud.shop
	assert_true(shop.is_open(), "%s: the Camp opens" % what)
	assert_eq(shop.page(), page, "%s: its tab" % what)
	if page == ShopWindow.Page.WORKS:
		assert_eq(shop.works.chosen(), work, "%s: its panel" % what)
	if STANDS.has(work):
		_eased(main)
		var middle: float = shop.campsite.size.x / 2.0
		var from_middle: float = absf(shop.campsite.place_of(STANDS[work]).x - middle)
		var well_in: float = CampPan.WELL_IN * CampScene.SCALE
		assert_lte(from_middle, middle - well_in, "%s: seen in the camp" % what)


func test_r1_the_watch_and_the_report_open_the_camp_at_the_thing() -> void:
	var main: Main = _both_built(20, 12)
	open_board(main.simulation)
	_frame(main, 1)
	var opens: Dictionary[StringName, ShopWindow.Page] = {
		KILN: ShopWindow.Page.WORKS,
		TREE: ShopWindow.Page.WORKS,
		DRAUGHTS: ShopWindow.Page.WORKS,
		BOARD: ShopWindow.Page.REQUESTS,
		GATHERING: ShopWindow.Page.HEROES,
	}
	for id: StringName in opens:
		for from: String in ["watch", "report"]:
			main.ui.windows.close_window(ShopWindow.ID)
			main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
			if from == "watch":
				main.hud.camp_watch.picked.emit(id)
			else:
				var window: AwayWindow = await _report_asking(main)
				window.asked.emit(id)
				window.close()
			await _play_still(main)
			_opened_at(main, opens[id], id, "%s from the %s" % [id, from])
		main.hud.shop.set_page(ShopWindow.Page.UPGRADES)
		main.hud.shop.show_thing(id)
		_opened_at(main, opens[id], id, "%s asked of the window" % id)
	assert_false(main.hud.shop.strip.has_signal(&"picked"), "the row relays nothing")


## Whoever is back may stand far from the fire: the trips' tile looks along to the first of them,
## and with nobody back to the fire.
func test_r1_the_trips_tile_looks_along_to_who_is_back() -> void:
	var main: Main = _both_built(0, 0)
	var sim: Simulation = main.simulation
	var scene: CampScene = main.hud.shop.campsite
	var benched: Array[StringName] = RosterFixture._others().slice(0, 7)
	var ids: Array[int] = _bench_classes(sim, benched)
	give_trip(sim, benched[0], 500)
	for seat: int in [5, 6]:
		give_trip(sim, benched[seat])
		assert_gt(CampSpots.at(CampScene.SEAT_SPOTS[seat]), 198, "setup: out of the opening view")
	for back: int in [5, 6, -1]:
		main.ui.windows.close_window(ShopWindow.ID)
		_frame(main, 1)
		main.hud.camp_watch.picked.emit(GATHERING)
		_eased(main)
		_opened_at(main, ShopWindow.Page.HEROES, &"", "seat %d" % back)
		var at: int = CampSpots.at(CampScene.SEAT_SPOTS[back]) if back >= 0 else 0
		assert_eq(scene.pan, float(at), "looked along to seat %d" % back)
		if back >= 0:
			sim.gathering.collect(ids[back])


## The report [Main] itself shows after a sleep, asking as [Main] connects it.
func test_r1_a_row_of_the_games_own_report_opens_the_camp_there() -> void:
	var main: Main = _both_built(20, 12)
	main.driver.advance(ASLEEP * 1_000_000)
	await wait_until(func() -> bool: return main.away_window != null, 60.0, "the report comes")
	main.driver.set_process(false)
	main.hud_layer.layer = 129
	main.ui.layer = 130
	await _play_still(main)
	assert_not_null(main.away_window, "setup: a report")
	if main.away_window == null:
		return
	assert_false(main.hud.shop.is_open(), "setup: the Camp is closed")
	var button: Control = main.away_window.find_child("Show_%s" % TREE, true, false)
	assert_not_null(button, "the tree has its row")
	if button == null:
		return
	_click_on(main, button)
	await _play_still(main)
	_opened_at(main, ShopWindow.Page.WORKS, TREE, "the game's report")


func test_r2_a_great_works_row_opens_that_great_work() -> void:
	var both: Array[StringName] = [BEACON, TREE]
	# Firebrick and tonics in store: both next stages can be paid for, then each alone.
	for store: Vector2i in [Vector2i(20, 12), Vector2i(20, 0), Vector2i(0, 12)]:
		var main: Main = _both_built(store.x, store.y)
		for id: StringName in both:
			main.ui.windows.close_window(ShopWindow.ID)
			var window: AwayWindow = await _report_asking(main, both)
			var button: Control = window.find_child("Show_%s" % id, true, false)
			assert_not_null(button, "%s has its row" % id)
			if button == null:
				continue
			_click_on(main, button)
			await _play_still(main)
			_opened_at(main, ShopWindow.Page.WORKS, id, "%s with %s in store" % [id, store])
		main.free()
