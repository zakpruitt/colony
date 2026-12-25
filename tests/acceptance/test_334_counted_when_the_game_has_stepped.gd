extends CampFixture
## Acceptance tests for specs/334-counted-when-the-game-has-stepped/spec.md, R1 to R6.

const KILN: StringName = CampWorkshop.KILN
const BANNER: StringName = &"colony_banner"
const KILLS: StringName = &"cull_the_nests"
const HOUR: int = 60 * 60 * Simulation.TICKS_PER_SECOND


## A [Works] that counts the questions asked of a workshop standing idle.
class AskedWorks:
	extends Works

	var asked: int = 0

	func idle(workshop_id: StringName) -> bool:
		asked += 1
		return super(workshop_id)


## An [Upgrades] that counts the prices asked, by upgrade: a row asks its own.
class AskedUpgrades:
	extends Upgrades

	var asked: Dictionary[StringName, int] = {}

	func cost(id: StringName) -> int:
		asked[id] = asked.get(id, 0) + 1
		return super(id)


# --- Helpers -------------------------------------------------------------------


## A main scene with the kiln built and idle, nothing to feed it and no gold, stepped once.
func _idle_kiln() -> Main:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[Content.workshop(KILN).opened_by] = true
	sim.party.gold = 0
	sim.works.restore_workshop(KILN, 1, 0, 0, 0)
	_feed(sim, 0)
	_frame(main, 1)
	return main


## Puts [param count] of each thing the kiln takes in the party's store, telling nobody.
static func _feed(sim: Simulation, count: int) -> void:
	for id: StringName in Content.workshop(KILN).inputs:
		sim.party.set_resource(id, count)


## The number on the bar's Camp button.
static func _on_button(main: Main) -> int:
	return main.ui.windows.window(ShopWindow.ID).badge


static func _sum(shop: ShopWindow) -> int:
	var sum: int = 0
	for page: ShopWindow.Page in ShopWindow.Page.values():
		sum += shop.waiting_on(page)
	return sum


static func _heard_now(sim: Simulation, kind: SimEvent.Kind) -> SimEvent:
	return SimEvent.new(kind, sim.tick, 0, 0, 1)


# --- R1 ------------------------------------------------------------------------


func test_r1_what_waits_is_counted_when_the_simulation_has_stepped() -> void:
	var main: Main = _idle_kiln()
	var sim: Simulation = main.simulation
	var waits: CampWaits = main.hud.shop.waits
	assert_gt(waits.counted, 0, "counted as it is built")
	var spy := AskedWorks.new(sim.party, sim.expedition)
	spy.restore_workshop(KILN, 1, 0, 0, 0)
	sim.works = spy
	var counted: int = waits.counted
	var told: Array[SimEvent.Kind] = [
		SimEvent.Kind.BATCH_FIRED, SimEvent.Kind.WORKSHOP_BUILT, SimEvent.Kind.REQUEST_DONE
	]
	for i: int in 60:
		if i == 30:
			for kind: SimEvent.Kind in told:
				main.world.listeners.tell(_heard_now(sim, kind))
		main.hud.shop.advance(STEP)  # alone: the watch under the goals asks the works too
	assert_eq(waits.counted, counted, "no step: nothing counted, whatever was told")
	assert_eq(spy.asked, 0, "and the works asked nothing")
	# Steps count once a frame, with no event or many, and the three counts are taken together.
	_feed(sim, 1000)
	sim.requests.restore(0, KILLS, &"mossy_hollow", Content.request(KILLS).count, 0)
	var hero: int = _bench_classes(sim, [&"ranger"] as Array[StringName])[0]
	sim.gathering.restore(hero, &"claypits", &"short_trip", 0, 60, true)
	_frame(main, 0)
	assert_eq([waits.heroes, waits.works.size(), waits.requests], [0, 0, 0], "no step yet")
	_frame(main, 1)
	assert_eq(waits.counted, counted + 1, "a step: counted once")
	assert_gt(spy.asked, 0, "the works asked")
	assert_eq([waits.heroes, waits.works.size(), waits.requests], [1, 1, 1], "all three")
	for kind: SimEvent.Kind in told:
		sim._events.append(_heard_now(sim, kind))
	_frame(main, 1)
	assert_eq(waits.counted, counted + 2, "a step of many events: once")
	_frame(main, 3)
	assert_eq(waits.counted, counted + 3, "three steps in a frame: once")


# --- R2 ------------------------------------------------------------------------


func test_r2_the_tag_follows_a_step_and_the_closing() -> void:
	var main: Main = _idle_kiln()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	assert_eq(shop.badge(), 0, "setup: nothing waits")
	var counted: int = shop.counted
	sim.party.gold = 1_000_000
	for i: int in 10:
		_frame(main, 0)
	assert_eq(shop.counted, counted, "no step: not summed")
	assert_eq(_on_button(main), 0, "nor told")
	_frame(main, 1)
	assert_eq(shop.counted, counted + 1, "a step: summed once")
	assert_gt(shop.badge(), 0, "the upgrades that can be bought")
	assert_eq(_on_button(main), _sum(shop), "on the button in that frame")
	# A pet found and the trader come, both seen while the window is open: gone as it closes.
	shop.pets._unseen[Content.pet_ids()[0]] = true  # as one found is
	var offers: Array[StringName] = [&"bones_for_firebrick", &"", &""]
	sim.trader.restore(true, HOUR, offers, [false, false, false] as Array[bool])
	shop.trader.hear(_heard_now(sim, SimEvent.Kind.TRADER_CAME))
	_frame(main, 1)
	var unseen: int = shop.badge()
	assert_eq(unseen, _sum(shop), "counted")
	await _camp_on(main, ShopWindow.Page.PETS)
	await _camp_on(main, ShopWindow.Page.REQUESTS)
	assert_eq(_on_button(main), 0, "open: no tag")
	counted = shop.counted
	main.ui.windows.close_window(ShopWindow.ID)
	_frame(main, 0)
	assert_eq(shop.counted, counted + 1, "summed on the frame it closes, with no step")
	assert_eq(_on_button(main), unseen - 2, "the pet and the trader seen")
	_frame(main, 0)
	assert_eq(shop.counted, counted + 1, "and then rests")


# --- R3 ------------------------------------------------------------------------


func test_r3_a_store_filled_with_no_event_is_counted() -> void:
	var main: Main = _idle_kiln()
	var sim: Simulation = main.simulation
	var shop: ShopWindow = main.hud.shop
	assert_eq(_on_button(main), 0, "setup: nothing to fire")
	_feed(sim, 1000)
	_frame(main, 1)
	assert_eq(_on_button(main), 1, "closed: on the Camp button")
	_feed(sim, 0)
	_frame(main, 1)
	assert_eq(_on_button(main), 0, "and gone with what it takes")
	await _camp_on(main, ShopWindow.Page.UPGRADES)
	var tag: UiBadge = shop.tabs.tags[ShopWindow.Page.WORKS]
	assert_false(tag.is_visible_in_tree(), "open: no tag yet")
	_feed(sim, 1000)
	_frame(main, 1)
	assert_true(tag.is_visible_in_tree(), "the Works tab's tag")
	assert_eq(tag.count, 1, "the kiln")
	_feed(sim, 0)
	await _camp_on(main, ShopWindow.Page.WORKS)
	assert_false(shop.strip.tile_of(KILN).waits, "its tile at rest")
	_feed(sim, 1000)
	_frame(main, 1)
	assert_true(shop.strip.tile_of(KILN).waits, "and lit")


# --- R4 ------------------------------------------------------------------------


func test_r4_the_window_hears_only_what_it_uses() -> void:
	var main: Main = _main()
	var heard: Array[SimEvent.Kind] = main.world.listeners.kinds_of(main.hud.shop._on_sim_event)
	var used: Array[SimEvent.Kind] = [
		SimEvent.Kind.UPGRADE_BOUGHT,
		SimEvent.Kind.BATCH_FIRED,
		SimEvent.Kind.WORKSHOP_BUILT,
		SimEvent.Kind.GREAT_WORK_RAISED,
		SimEvent.Kind.PARTY_WIPED,
		SimEvent.Kind.DRAUGHT_POURED,
		SimEvent.Kind.DRAUGHT_SPENT,
		SimEvent.Kind.REQUEST_POSTED,
		SimEvent.Kind.REQUEST_DONE,
		SimEvent.Kind.REQUEST_PAID,
		SimEvent.Kind.REQUEST_DISMISSED,
		SimEvent.Kind.TRADER_CAME,
		SimEvent.Kind.TRADER_LEFT,
		SimEvent.Kind.TRADE_DONE,
	]
	heard.sort()
	used.sort()
	assert_eq(heard, used)


# --- R5 ------------------------------------------------------------------------


func test_r5_rows_out_of_sight_are_left_alone() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	sim.expedition.travel.guardians_beaten[&"mossy_hollow"] = true
	var spy := AskedUpgrades.new()
	spy.see_beaten(sim.expedition.travel.guardians_beaten)
	sim.upgrades = spy
	var shop: ShopWindow = await _camp_on(main, ShopWindow.Page.HEROES)
	var row: ShopRow = shop.rows[Content.upgrade_ids().find(BANNER)]
	sim.party.gold = 1_000_000
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, 100_000)
	row.start_flash(1)
	var glint: float = row.flash()
	_frame(main, 1)
	spy.asked.clear()
	for i: int in 5:
		shop.advance(STEP)  # alone: the goals ask prices too
	assert_false(spy.asked.has(BANNER), "Heroes shows: a building is not asked its price")
	assert_false(row.affordable(), "its row as it was")
	assert_lt(row.flash(), glint, "but its glint runs on")
	assert_true(shop.tabs.tags[ShopWindow.Page.COLONY].is_visible_in_tree(), "the tag knows")
	assert_gt(shop.tabs.tags[ShopWindow.Page.COLONY].count, 0, "how many can be bought")
	shop.set_page(ShopWindow.Page.UPGRADES)
	shop.advance(STEP)
	assert_true(spy.asked.has(shop.rows[0].id), "the shelf that shows is asked")
	assert_false(spy.asked.has(BANNER), "nor while the other shelf shows")
	assert_true(shop.rows[0].affordable(), "whose rows are right")
	shop.set_page(ShopWindow.Page.COLONY)
	assert_true(spy.asked.has(BANNER), "in view: asked")
	assert_true(row.affordable(), "and right at once")
	assert_false(row.buy_button.disabled, "its button too")
	assert_eq(row.buy_button.text, UiFormat.group_thousands(spy.cost(BANNER)), "and its price")


# --- R6 ------------------------------------------------------------------------


func test_r6_clicked_or_opened_on_a_tab_comes_into_view_the_same() -> void:
	for clicked: bool in [true, false]:
		var how: String = "clicked" if clicked else "opened"
		var main: Main = _idle_kiln()
		var sim: Simulation = main.simulation
		var shop: ShopWindow = main.hud.shop
		var offers: Array[StringName] = [&"bones_for_firebrick", &"", &""]
		sim.trader.restore(true, HOUR, offers, [false, false, false] as Array[bool])
		shop.trader.hear(_heard_now(sim, SimEvent.Kind.TRADER_CAME))
		if clicked:
			main.ui.windows.open_window(ShopWindow.ID)
			await _frames()
			_click_on(main, shop.tab_buttons[ShopWindow.Page.REQUESTS])
		else:
			shop.set_page(ShopWindow.Page.REQUESTS)
			assert_eq(shop.trader.waiting(), 1, "a tab of a closed window is not in view")
			main.ui.windows.open_window(ShopWindow.ID)
		assert_eq(shop.trader.waiting(), 0, "%s: the trader is seen" % how)
		# The Works tab comes into view on the work that waits.
		shop.set_page(ShopWindow.Page.UPGRADES)
		if not clicked:
			main.ui.windows.close_window(ShopWindow.ID)
			shop.set_page(ShopWindow.Page.WORKS)
		shop.works.choose(CampWorkshop.APOTHECARY)
		_feed(sim, 1000)
		sim.step()
		if clicked:
			await _frames()
			_click_on(main, shop.tab_buttons[ShopWindow.Page.WORKS])
		else:
			main.ui.windows.open_window(ShopWindow.ID)
		assert_eq(shop.works.chosen(), KILN, "%s: on the work that waits" % how)
		main.free()
