extends CampFixture
## Acceptance tests for specs/276-the-camp-at-a-glance/spec.md, one per requirement.

const KILN: StringName = &"kiln"
const APOTHECARY: StringName = &"apothecary"
const BEACON: StringName = &"beacon"
const RANGER: StringName = &"ranger"
const BARD: StringName = &"bard"
const CLAYPITS: StringName = &"claypits"
const TRIP: StringName = &"short_trip"
const HAUL: int = 60


## A game with every area open, the kiln and apothecary at level 2, no resources, two on the
## bench and the board open with its first request [param progress] along.
func _stocked_works(room: Vector2i = ROOM_SMALL) -> Main:
	var main: Main = _main(room)
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 0)
	sim.party.gold = 0
	_bench_classes(sim, [RANGER, BARD])
	sim.works.restore_workshop(KILN, 2, 0, 0, 0)
	sim.works.restore_workshop(APOTHECARY, 2, 0, 0, 0)
	return main


func _half(ticks: int) -> int:
	return floori(ticks / 2.0)


func test_r1_the_strip_says_how_far_each_thing_is() -> void:
	var main: Main = _stocked_works()
	var sim: Simulation = main.simulation
	var fire: int = Content.workshop(KILN).batch_ticks(2)
	sim.works.restore_workshop(KILN, 2, 1, _half(fire), 0)
	sim.gathering.restore(10, CLAYPITS, TRIP, _half(Content.trip(TRIP).ticks()), HAUL, false)
	sim.draughts.restore(&"keen_draught", _half(Content.draught(&"keen_draught").ticks()))
	var price: int = Content.great_work(BEACON).stage_prices[0]
	sim.works.restore_material(Content.great_work(BEACON).material, _half(price))
	var scene: CampScene = await _opened_camp(main)
	var strip: CampStrip = main.hud.shop.strip
	for id: StringName in [KILN, CampStrip.GATHERING, CampStrip.DRAUGHT, BEACON]:
		var tile: CampTile = strip.tile_of(id)
		assert_true(tile.is_visible_in_tree(), "%s stands" % id)
		assert_true(tile.bar.visible, "%s has a bar" % id)
		assert_almost_eq(tile.bar.fraction, 0.5, 0.02, "%s is half along" % id)
	var left: float = GamePace.real_of_ticks(sim.works.ticks_left(KILN))
	assert_eq(strip.tile_of(KILN).value.text, UiFormat.hours_minutes(left))
	assert_eq(strip.tile_of(BEACON).value.text, "%d / %d" % [_half(price), price])
	assert_eq(strip.tile_of(CampStrip.BOARD).value.text, CampStrip.LOCKED, "no board yet")
	assert_false(strip.tile_of(CampStrip.BOARD).bar.visible, "what is locked has no bar")
	assert_true(strip.global_position.y >= scene.global_position.y + scene.size.y, "under it")
	for page: int in ShopWindow.TAB_NAMES.size():
		main.hud.shop.set_page(page as ShopWindow.Page)
		assert_true(strip.is_visible_in_tree(), "on every tab")


func test_r2_a_tile_that_waits_is_gold_and_goes_there() -> void:
	var main: Main = _stocked_works()
	var sim: Simulation = main.simulation
	sim.requests.open_board()
	await _opened_camp(main)
	var shop: ShopWindow = main.hud.shop
	var kiln: CampTile = shop.strip.tile_of(KILN)
	assert_eq(kiln.value.text, "Idle")
	assert_false(kiln.waits, "idle, but nothing to fire")
	for id: StringName in Content.workshop(KILN).inputs:
		sim.party.set_resource(id, 1000)
	sim.gathering.restore(10, CLAYPITS, TRIP, 0, HAUL, true)
	_frame(main, 0)
	assert_true(kiln.waits, "idle and could be fed")
	assert_eq(kiln.value.get_theme_color(&"font_color"), UiColours.colour(UiColours.GOLD))
	assert_true(shop.strip.tile_of(CampStrip.GATHERING).waits, "a hero is back")
	assert_false(shop.strip.tile_of(BEACON).waits)
	_click_on(main, kiln)
	await _frames()
	assert_eq(shop.page(), ShopWindow.Page.WORKS)
	assert_eq(shop.works.chosen(), KILN)
	_click_on(main, shop.strip.tile_of(CampStrip.GATHERING))
	await _frames()
	assert_eq(shop.page(), ShopWindow.Page.HEROES)
	_click_on(main, shop.strip.tile_of(BEACON))
	await _frames()
	assert_eq(shop.works.chosen(), BEACON)
	_click_on(main, shop.strip.tile_of(CampStrip.BOARD))
	await _frames()
	assert_eq(shop.page(), ShopWindow.Page.BOARD)


func test_r3_one_button_collects_and_sends_again() -> void:
	var main: Main = _stocked_works()
	var sim: Simulation = main.simulation
	await _opened_camp(main)
	var button: UiButton = main.hud.shop.strip.button
	assert_true(button.disabled, "nothing to collect, no one to send again")
	sim.gathering.restore(10, CLAYPITS, TRIP, 0, HAUL, true)
	sim.gathering.restore(11, CLAYPITS, TRIP, 0, HAUL, true)
	var id: StringName = Content.request_ids()[0]
	sim.requests.restore(0, id, CLAYPITS, Content.request(id).count, 0)
	_frame(main, 0)
	assert_eq(button.text, CampRound.COLLECT)
	assert_true(button.offers)
	var gold: int = sim.party.gold
	_click_on(main, button)
	await _frames()
	_click_on(main, button)
	await _frames()
	sim.step()
	assert_eq(sim.party.resource(&"clay"), 2 * HAUL, "both hauls, once each")
	assert_gt(sim.party.gold, gold, "the request is paid")
	_frame(main, 0)
	assert_eq(button.text, CampRound.AGAIN)
	assert_false(button.disabled)
	_click_on(main, button)
	await _frames()
	sim.step()
	for hero_id: int in [10, 11]:
		assert_eq(sim.gathering.state_of(hero_id), Gathering.State.OUT)
		assert_eq(sim.gathering.area_of(hero_id), CLAYPITS)
		assert_eq(sim.gathering.trip_of(hero_id), TRIP)
	_frame(main, 0)
	assert_true(button.disabled, "all sent: nothing left to do")


func test_r4_bars_stand_in_the_camp() -> void:
	var main: Main = _stocked_works()
	var sim: Simulation = main.simulation
	var fire: int = Content.workshop(KILN).batch_ticks(2)
	sim.works.restore_workshop(KILN, 2, 1, _half(fire), 0)
	sim.gathering.restore(10, CLAYPITS, TRIP, _half(Content.trip(TRIP).ticks()), HAUL, false)
	var scene: CampScene = await _opened_camp(main)
	var bars: CampBars = scene.bars
	assert_true(bars.bars[KILN].is_visible_in_tree())
	assert_almost_eq(bars.bars[KILN].fraction, 0.5, 0.03)
	assert_almost_eq(
		bars.bars[KILN].position.x + CampBars.WIDE / 2.0, scene.place_of(KILN).x, 1.0, "at its foot"
	)
	assert_false(bars.bars[APOTHECARY].visible, "idle: no bar")
	assert_true(bars.bars[BEACON].visible, "a stage is still to raise")
	assert_true(bars.seats[0].visible, "out")
	assert_almost_eq(bars.seats[0].fraction, 0.5, 0.04)
	assert_false(bars.seats[1].visible, "at the fire")
	sim.works.great.restore(BEACON, Content.great_work(BEACON).stages())
	var was: float = bars.bars[KILN].position.x
	scene.pan_to(40.0)
	for i: int in PAN_FRAMES:
		_frame(main, 0)
	assert_false(bars.bars[BEACON].visible, "finished: no bar")
	assert_almost_eq(bars.bars[KILN].position.x, was - 40.0 * CampScene.SCALE, 1.0, "it pans")


func test_r5_the_workshop_shows_its_queue() -> void:
	var main: Main = _stocked_works()
	var sim: Simulation = main.simulation
	var def: WorkshopDef = Content.workshop(KILN)
	sim.works.restore_workshop(KILN, 4, 1, _half(def.batch_ticks(4)), 20)
	for id: StringName in def.inputs:
		sim.party.set_resource(id, def.inputs[id] * 2)
	await _opened_camp(main)
	main.hud.shop.show_work(KILN)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	var panel: WorkshopPanel = main.hud.shop.works.workshop_panel(KILN)
	assert_almost_eq(panel.bar.fraction, 0.5, 0.01)
	assert_almost_eq(panel.mark_bar.fraction, 20.0 / def.finish_at[0], 0.001)
	assert_eq(panel.slots.look_of(0), QueueSlots.Look.IN_HAND)
	assert_eq(panel.slots.look_of(1), QueueSlots.Look.EMPTY)
	assert_eq(panel.fill_button.text, "Queue 2", "room for three, resources for two")
	assert_true(panel.fill_button.visible)
	var first: Rect2 = panel.queue_button.get_global_rect()
	assert_false(first.intersects(panel.fill_button.get_global_rect()), "beside the first")
	_click_on(main, panel.fill_button)
	await _frames()
	sim.step()
	_frame(main, 0)
	assert_eq(sim.works.held(KILN), 3)
	assert_eq(sim.party.resource(&"clay"), 0, "paid for")
	assert_eq(panel.slots.look_of(2), QueueSlots.Look.WAITING)
	assert_false(panel.fill_button.visible, "nothing to pay with")
	sim.works.restore_workshop(KILN, 2, 1, 10, 20)
	_frame(main, 0)
	assert_eq(panel.slots.look_of(2), QueueSlots.Look.LATER, "a later level's")


func test_r6_every_other_wait_has_a_bar() -> void:
	var main: Main = _stocked_works()
	var sim: Simulation = main.simulation
	sim.draughts.restore(&"keen_draught", _half(Content.draught(&"keen_draught").ticks()))
	sim.gathering.restore(10, CLAYPITS, TRIP, _half(Content.trip(TRIP).ticks()), HAUL, false)
	var great: GreatWorkDef = Content.great_work(BEACON)
	sim.works.restore_material(great.material, _half(great.stage_prices[0]))
	await _opened_camp(main)
	var shop: ShopWindow = main.hud.shop
	shop.show_work(CampStrip.DRAUGHT)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	assert_almost_eq(shop.works.draughts_panel().bar.fraction, 0.5, 0.01)
	shop.show_work(BEACON)
	_frame(main, 0)
	assert_almost_eq(shop.works.great_work_panel(BEACON).bar.fraction, 0.5, 0.01)
	shop.set_page(ShopWindow.Page.HEROES)
	_frame(main, 0)
	await _frames()
	_frame(main, 0)
	assert_almost_eq(shop.heroes.bench_cards[0].progress, 0.5, 0.01, "out: half way")
	assert_eq(shop.heroes.bench_cards[1].progress, CampProgress.NONE, "at camp: no bar")
	for note: BoardNote in shop.board.notes:
		assert_ne(note.bar.track, UiColours.MID, "the note's plate is mid: its track is not")


func test_r7_the_camp_has_a_rank() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	var whole: int = CampRank.most()
	assert_eq(CampRank.NAMES.size(), CampRank.AT.size())
	assert_eq(CampRank.points(sim), 0, "a new camp has nothing standing in it")
	assert_eq(CampRank.rank_of(0, whole), 0)
	assert_eq(CampRank.rank_of(whole - 1, whole), CampRank.NAMES.size() - 2)
	assert_eq(CampRank.rank_of(whole, whole), CampRank.NAMES.size() - 1)
	var scene: CampScene = await _opened_camp(main)
	assert_eq(scene.rank_plate.title.text, "Campfire")
	for id: StringName in Content.upgrade_ids():
		sim.upgrades.set_rank(id, Content.upgrade(id).max_rank)
	for i: int in 20:
		_frame(main, 0)
	assert_eq(CampRank.points(sim), 3 * Content.upgrade_ids().size())
	var rank: int = CampRank.rank_of(CampRank.points(sim), whole)
	assert_gt(rank, 0)
	assert_eq(scene.rank_plate.title.text, CampRank.NAMES[rank], "it grows while looked at")
	_bench_classes(sim, [RANGER, BARD, &"tinker", &"witch_doctor"])
	for id: StringName in Content.workshop_ids():
		var def: WorkshopDef = Content.workshop(id)
		sim.works.restore_workshop(id, def.levels(), 0, 0, def.finish_at[-1])
	for id: StringName in Content.great_work_ids():
		sim.works.great.restore(id, Content.great_work(id).stages())
	sim.pets.restore(Content.pet_ids(), &"")
	for area: StringName in Content.area_ids():
		sim.expedition.travel.guardians_beaten[area] = true
	assert_eq(CampRank.points(sim), whole, "a camp with everything reaches the last rank")


func test_r7_the_rank_covers_nothing_built() -> void:
	for room: Vector2i in [ROOM_SMALL, ROOM_LARGE]:
		var main: Main = _stocked_works(room)
		main.simulation.works.great.restore(CampBeacon.BEACON, 4)
		var scene: CampScene = await _opened_camp(main)
		var plate: Rect2 = scene.rank_plate.get_rect()
		assert_true(Rect2(Vector2.ZERO, scene.size).encloses(plate), "%s: in the scene" % room)
		assert_false(plate.intersects(scene.beacon.box.get_rect()), "%s: the Beacon" % room)
		assert_false(plate.intersects(scene.party_line.get_rect()), "%s: the line" % room)
		main.free()


func test_r8_a_still_frame_costs_nothing() -> void:
	var main: Main = _stocked_works()
	var sim: Simulation = main.simulation
	sim.works.restore_workshop(KILN, 2, 1, _half(Content.workshop(KILN).batch_ticks(2)), 0)
	var scene: CampScene = await _opened_camp(main)
	var strip: CampStrip = main.hud.shop.strip
	var kiln: UiBar = strip.tile_of(KILN).bar
	await _frames()
	var worded: int = strip.worded
	var changes: int = WindowText.changes
	var draws: int = kiln.draws + scene.bars.bars[KILN].draws
	assert_gt(draws, 0, "setup: drawn once")
	for i: int in 30:
		_frame(main, 0)
	await _frames()
	assert_eq(strip.worded, worded)
	assert_eq(WindowText.changes, changes)
	assert_eq(kiln.draws + scene.bars.bars[KILN].draws, draws, "no bar moved, none drawn")
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	sim.gathering.restore(10, CLAYPITS, TRIP, 0, HAUL, true)
	_frame(main, 0)
	assert_eq(strip.worded, worded, "closed: nothing is looked at")
