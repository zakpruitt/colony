extends CampFixture
## Acceptance tests for specs/290-bugs-found/spec.md, one per requirement.

const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const HOUR: int = 60 * 60 * Simulation.TICKS_PER_SECOND


## A main scene whose party fights in Mossy Hollow, kept at full health, with the Claypits open and
## a journey there asked for from the map: it waits for the fight's end.
func _journey_waiting() -> Main:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	sim.expedition.travel.open[CLAYPITS] = true
	raise_party(sim, 60)
	assert_true(
		step_until(
			sim,
			func() -> bool: return sim.expedition.state == Expedition.State.FIGHTING,
			LIMIT_TICKS
		),
		"setup: a fight"
	)
	_go(main, CLAYPITS)
	assert_eq(sim.expedition.travel.pending_area, CLAYPITS, "setup: the journey waits")
	return main


func _go(main: Main, area: StringName) -> void:
	main.hud.area_map.open()
	main.hud.area_map.choose(area)
	main.hud.area_map.go()


# --- R1 ------------------------------------------------------------------------


func test_r1_choosing_the_area_the_party_is_in_calls_the_journey_off() -> void:
	var main: Main = _journey_waiting()
	var sim: Simulation = main.simulation
	# The stage the map starts at: closed by Go, it forgets what was chosen (spec 359).
	var asked: int = sim.expedition.last_stable_depth
	_go(main, MOSSY)
	sim.step()
	assert_eq(sim.expedition.target_depth, asked, "the target it set")
	end_fight(sim)
	for i: int in 50:
		sim.step()
		assert_ne(sim.expedition.state, Expedition.State.JOURNEYING, "it stays")
	assert_eq(sim.expedition.area, MOSSY, "in the area chosen last")
	main.free()
	# With no change of mind the journey is still made.
	main = _journey_waiting()
	sim = main.simulation
	end_fight(sim)
	var left: Callable = func() -> bool: return sim.expedition.state == Expedition.State.JOURNEYING
	assert_true(step_until(sim, left, 50), "and it leaves when it was not called off")


# --- R2 ------------------------------------------------------------------------


## A main scene with the Beacon's next stage one trade or request short of its price, the Camp
## closed and what waits counted.
func _short_of_a_stage(short: int) -> Main:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.guardians_beaten[area] = true
	sim.works.restore_workshop(CampWorkshop.KILN, 1, 0, 0, 0)
	sim.works.great.restore(CampBeacon.BEACON, 1)
	var work: GreatWorkDef = Content.great_work(CampBeacon.BEACON)
	sim.works.restore_material(work.material, work.stage_prices[1] - short)
	_frame(main, 1)
	assert_false(sim.works.can_raise(CampBeacon.BEACON), "setup: not enough yet")
	assert_eq(main.hud.shop.works_waiting(), 0, "setup: nothing waits")
	return main


func test_r2_a_trade_or_a_reward_that_pays_for_a_stage_marks_it_at_once() -> void:
	var trade: TradeDef = Content.trade(&"bones_for_firebrick")
	var main: Main = _short_of_a_stage(trade.gives_count)
	var sim: Simulation = main.simulation
	sim.party.set_resource(trade.wants, trade.wants_count)
	var offers: Array[StringName] = [trade.id, &"", &""]
	sim.trader.restore(true, HOUR, offers, [false, false, false] as Array[bool])
	sim.trader.trade(0)
	_frame(main, 1)
	assert_true(sim.works.can_raise(CampBeacon.BEACON), "the trade pays for it")
	assert_eq(main.hud.shop.works_waiting(), 1, "a trade: the stage counted")
	main.free()

	var request: RequestDef = _paying_in(Content.great_work(CampBeacon.BEACON).material)
	main = _short_of_a_stage(request.material_count)
	sim = main.simulation
	sim.requests.restore(0, request.id, MOSSY, request.count, 0)
	sim.requests.hand_in(0)
	_frame(main, 1)
	assert_true(sim.works.can_raise(CampBeacon.BEACON), "the reward pays for it")
	# Its gold pays for the apothecary too, which is counted beside it.
	var waiting: Array[StringName] = main.hud.shop.waits.works
	assert_eq(main.hud.shop.works_waiting(), 2, "the two that wait")
	assert_true(waiting.has(CampBeacon.BEACON), "a request handed in: the stage counted")
	assert_true(waiting.has(&"apothecary"), "and the workshop its gold can build")


static func _paying_in(material_id: StringName) -> RequestDef:
	for id: StringName in Content.request_ids():
		if Content.request(id).material == material_id:
			return Content.request(id)
	return null


# --- R3 ------------------------------------------------------------------------


func test_r3_a_note_says_what_handing_it_in_pays_now() -> void:
	var main: Main = _main()
	var sim: Simulation = main.simulation
	sim.expedition.travel.guardians_beaten[MOSSY] = true
	var request: RequestDef = Content.request(&"cull_the_nests")
	for place: int in Requests.PLACES:
		sim.requests.restore(place, request.id, MOSSY, request.count, 0)
	var board: BoardTab = (await _camp_on(main, ShopWindow.Page.REQUESTS)).board
	var before: int = sim.requests.gold_at(0)
	assert_eq(board.notes[0].pay_gold.text, UiFormat.group_thousands(before), "setup: as posted")
	# The party holds a deeper stage with the tab open, standing where it was: it pays more now.
	sim.expedition.last_stable_depth = 6
	assert_gt(sim.requests.gold_at(0), before, "setup: it pays more now")
	_frame(main, 0, BoardTab.READ_EVERY)
	assert_eq(
		board.notes[0].pay_gold.text,
		UiFormat.group_thousands(sim.requests.gold_at(0)),
		"the note says so"
	)
	var worded: int = board.worded
	for i: int in 30:
		_frame(main, 0, BoardTab.READ_EVERY)
	assert_eq(board.worded, worded, "and is worded no more while nothing moves")
