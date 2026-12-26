extends CampFixture
## Acceptance tests for specs/278-the-camp-watch/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const RANGER: StringName = &"ranger"
const CLAYPITS: StringName = &"claypits"
const TRIP: StringName = &"short_trip"
const HAUL: int = 60


## A game with every area open, nothing in the purse, both workshops built and idle and a Ranger
## at Camp.
func _idle_camp(room: Vector2i = ROOM_SMALL) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 0)
	sim.party.gold = 0
	_bench_classes(sim, [RANGER])
	sim.works.restore_workshop(KILN, 2, 0, 0, 0)
	sim.works.restore_workshop(APOTHECARY, 2, 0, 0, 0)
	return main


func _fire_half(sim: Simulation) -> void:
	var fire: int = Content.workshop(KILN).batch_ticks(2)
	sim.works.restore_workshop(KILN, 2, 1, floori(fire / 2.0), 0)


func _watched(main: Main) -> void:
	main.hud.camp_watch.refresh()
	_frame(main, 0)
	await _frames()


func test_r1_what_runs_is_on_the_main_screen() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _idle_camp(room)
		var sim: Simulation = main.simulation
		var watch: CampWatch = main.hud.camp_watch
		await _watched(main)
		assert_false(watch.visible, "%s: nothing runs, nothing shows" % room)
		_fire_half(sim)
		var trip: int = Content.trip(TRIP).ticks()
		sim.gathering.restore(
			hero_of(sim.party, RANGER).id, CLAYPITS, TRIP, floori(trip / 2.0), HAUL, false
		)
		await _watched(main)
		assert_true(watch.is_visible_in_tree(), "%s: it shows" % room)
		for id: StringName in [KILN, CampReadings.GATHERING]:
			var tile: CampTile = watch.tile_of(id)
			assert_true(tile.is_visible_in_tree(), "%s: %s shows" % [room, id])
			assert_almost_eq(tile.bar.fraction, 0.5, 0.02, "%s: %s half along" % [room, id])
			var words: float = tile.title.position.x + WindowText.ink(tile.title)
			assert_lt(words, tile.value.position.x, "%s: %s's words clear" % [room, id])
		assert_false(watch.tile_of(APOTHECARY).visible, "%s: an idle one does not" % room)
		var goals: Rect2 = main.hud.goals_view.get_global_rect()
		assert_gte(watch.get_global_rect().position.y, goals.end.y, "%s: under the goals" % room)
		main.free()


func test_r2_what_waits_is_gold() -> void:
	var main: Main = _idle_camp()
	var sim: Simulation = main.simulation
	sim.gathering.restore(hero_of(sim.party, RANGER).id, CLAYPITS, TRIP, 0, HAUL, true)
	for id: StringName in Content.workshop(KILN).inputs:
		sim.party.set_resource(id, 1000)
	await _watched(main)
	var watch: CampWatch = main.hud.camp_watch
	for id: StringName in [KILN, CampReadings.GATHERING]:
		var tile: CampTile = watch.tile_of(id)
		assert_true(tile.visible, "%s shows" % id)
		assert_eq(tile.value.get_theme_color(&"font_color"), UiColours.colour(UiColours.GOLD))


func test_r3_a_click_opens_the_camp_there() -> void:
	var main: Main = _idle_camp()
	_fire_half(main.simulation)
	main.simulation.gathering.restore(
		hero_of(main.simulation.party, RANGER).id, CLAYPITS, TRIP, 0, HAUL, true
	)
	await _watched(main)
	var shop: ShopWindow = main.hud.shop
	_click_on(main, main.hud.camp_watch.tile_of(CampReadings.GATHERING))
	await _frames()
	assert_true(shop.is_open(), "the Camp opens")
	assert_eq(shop.page(), ShopWindow.Page.HEROES, "at the heroes")
	main.ui.windows.close_window(ShopWindow.ID)
	await _watched(main)
	_click_on(main, main.hud.camp_watch.tile_of(KILN))
	await _frames()
	assert_eq(shop.page(), ShopWindow.Page.WORKS, "at the works")


func test_r4_it_makes_way() -> void:
	var main: Main = _idle_camp()
	_fire_half(main.simulation)
	await _watched(main)
	var watch: CampWatch = main.hud.camp_watch
	assert_true(watch.visible, "setup: it shows")
	main.ui.windows.open_window(ShopWindow.ID)
	_frame(main, 0)
	assert_false(watch.visible, "not beside the open Camp")
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	assert_true(watch.visible, "back once it closes")
	_press(main, KEY_G)
	_frame(main, 0)
	assert_false(watch.visible, "G hides it with the goals")


func test_r5_a_still_frame_costs_nothing() -> void:
	var main: Main = _idle_camp()
	_fire_half(main.simulation)
	await _watched(main)
	var watch: CampWatch = main.hud.camp_watch
	var worded: int = watch.worded
	var drawn: Array[int] = [0]
	for tile: CampTile in watch.tiles:
		tile.draw.connect(func() -> void: drawn[0] += 1)
		tile.bar.draw.connect(func() -> void: drawn[0] += 1)
	for i: int in 5:
		watch.refresh()
		await _frames()
	assert_eq(watch.worded, worded, "nothing worded")
	assert_eq(drawn[0], 0, "nothing drawn")
