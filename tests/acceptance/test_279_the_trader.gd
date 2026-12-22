extends SidePathFixture
## Acceptance tests for specs/279-the-trader/spec.md, one per requirement.

const SEED: int = 7
const BEACON: StringName = &"beacon"
const MINUTE: int = 60 * Simulation.TICKS_PER_SECOND


## A game of [param seed_value] with every area open, both workshops built and the Beacon's
## footing raised, its trader not yet known.
static func _beacon_begun(seed_value: int = SEED) -> Simulation:
	var sim := Simulation.new(seed_value)
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
	for id: StringName in Content.workshop_ids():
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	sim.works.great.restore(BEACON, 1)
	return sim


## Applies [param sim]'s trader alone for [param ticks] from tick [param from].
static func _apply_trader(sim: Simulation, from: int, ticks: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = []
	for tick: int in range(from, from + ticks):
		events.append_array(sim.trader.apply(tick))
	return events


## A game of [method _beacon_begun] with the trader just come.
static func _visited(seed_value: int = SEED) -> Simulation:
	var sim: Simulation = _beacon_begun(seed_value)
	_apply_trader(sim, 1, 1 + Trader.FIRST_MINUTES * MINUTE)
	return sim


static func _give_all(sim: Simulation, count: int) -> void:
	sim.party.gold = count * 1000
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, count)
	for id: StringName in Content.material_ids():
		sim.works.restore_material(id, count)


func test_r1_he_comes_stays_and_goes() -> void:
	var none := Simulation.new(SEED)
	assert_eq(_apply_trader(none, 1, 100).size(), 0, "no great work, no trader")
	assert_false(none.trader.is_known())
	var sim: Simulation = _beacon_begun()
	assert_eq(_apply_trader(sim, 1, Trader.FIRST_MINUTES * MINUTE).size(), 0, "not yet")
	assert_true(sim.trader.is_known(), "on his way")
	var tick: int = 1 + Trader.FIRST_MINUTES * MINUTE
	var came: Array[SimEvent] = _apply_trader(sim, tick, 1)
	assert_eq(came.size(), 1)
	assert_eq(came[0].kind, SimEvent.Kind.TRADER_CAME)
	assert_eq(came[0].amount, 360 * MINUTE, "for 360 game minutes")
	assert_true(sim.trader.is_here())
	assert_eq(_apply_trader(sim, tick + 1, 360 * MINUTE - 1).size(), 0, "he stays")
	var left: Array[SimEvent] = _apply_trader(sim, tick + 360 * MINUTE, 1)
	assert_eq(left[0].kind, SimEvent.Kind.TRADER_LEFT)
	assert_false(sim.trader.is_here())
	assert_eq(sim.trader.offer_at(0), &"", "his offers go with him")
	assert_eq(sim.trader.ticks_left(), 540 * MINUTE, "for 540 game minutes")
	assert_eq(_apply_trader(sim, tick + 1 + 360 * MINUTE, 540 * MINUTE - 1).size(), 0)
	assert_eq(
		_apply_trader(sim, tick + 900 * MINUTE, 1)[0].kind, SimEvent.Kind.TRADER_CAME, "again"
	)
	# Through the whole simulation too.
	var whole: Simulation = _beacon_begun()
	whole.step()
	assert_true(whole.trader.is_known(), "a step of the game steps him")


func test_r2_three_offers_that_make_sense() -> void:
	var seen: Dictionary[StringName, bool] = {}
	for seed_value: int in range(1, 60):
		var sim: Simulation = _visited(seed_value)
		var wants: Array[StringName] = []
		for place: int in Trader.PLACES:
			var id: StringName = sim.trader.offer_at(place)
			assert_ne(id, &"", "three offers")
			seen[id] = true
			assert_false(wants.has(Content.trade(id).wants), "none wants what another does")
			wants.append(Content.trade(id).wants)
	assert_eq(seen.size(), Content.trade_ids().size(), "every trade is drawn by someone")
	assert_eq(_visited().trader.hash_parts(), _visited().trader.hash_parts(), "by the seed")
	# Only the first area open, no workshop, the Beacon lit: what could be offered is gold and its
	# resource alone, one trade.
	var bare := Simulation.new(SEED)
	bare.works.great.restore(BEACON, Content.great_work(BEACON).stages())
	_apply_trader(bare, 1, 1 + Trader.FIRST_MINUTES * MINUTE)
	assert_eq(bare.trader.offer_at(0), &"caps_for_gold")
	assert_eq(bare.trader.offer_at(1), &"", "the rest of the places are empty")
	for seed_value: int in range(1, 40):
		var lit: Simulation = _beacon_begun(seed_value)
		lit.works.great.restore(BEACON, Content.great_work(BEACON).stages())
		_apply_trader(lit, 1, 1 + Trader.FIRST_MINUTES * MINUTE)
		for place: int in Trader.PLACES:
			var given: StringName = Content.trade(lit.trader.offer_at(place)).gives
			assert_ne(given, &"firebrick", "no firebrick once the Beacon is lit")
	# Gold is worth its kills here, upgrades in.
	var here: Simulation = _visited()
	var run: Expedition = here.expedition
	here.upgrades.set_rank(&"fat_purse", 4)
	var each: float = QuestDef.kill_value(run.level_at(run.depth)).x
	var grown: float = here.upgrades.multiplier(UpgradeDef.Stat.GOLD)
	assert_gt(grown, 1.0, "setup: an upgrade that grows gold")
	assert_eq(here.trader.gives_of(&"caps_for_gold"), roundi(60 * each * grown))
	assert_eq(here.trader.wants_of(&"caps_for_gold"), 100)


func test_r3_a_trade() -> void:
	for place: int in Trader.PLACES:
		var sim: Simulation = _visited()
		var trader: Trader = sim.trader
		var id: StringName = trader.offer_at(place)
		var def: TradeDef = Content.trade(id)
		_give_all(sim, 0)
		assert_false(trader.can_trade(place), "nothing to pay with")
		trader.trade(place)
		assert_eq(_apply_trader(sim, 5, 1).size(), 0, "nothing happens")
		_give_all(sim, 500)
		var wants: int = trader.wants_of(id)
		var gives: int = trader.gives_of(id)
		var had: int = trader.held(def.wants)
		var got: int = trader.held(def.gives)
		assert_true(trader.can_trade(place))
		assert_true(trader.any_to_trade())
		trader.trade(place)
		trader.trade(place)
		assert_eq(trader.held(def.wants), had, "nothing before the next step")
		var events: Array[SimEvent] = _apply_trader(sim, 6, 1)
		assert_eq(events.size(), 1, "once, however often it is asked")
		assert_eq(events[0].kind, SimEvent.Kind.TRADE_DONE)
		assert_eq(events[0].source_id, place)
		assert_eq(events[0].target_id, Content.trade_ids().find(id))
		assert_eq(events[0].amount, gives)
		assert_eq(trader.held(def.wants), had - wants, "paid")
		assert_eq(trader.held(def.gives), got + gives, "given")
		assert_true(trader.is_taken(place))
		assert_false(trader.can_trade(place), "once a visit")


func test_r4_saved() -> void:
	var fresh: Dictionary = Simulation.new(SEED).to_save()
	assert_false(fresh.has("trader"), "no trader, nothing saved")
	var sim: Simulation = _visited()
	_give_all(sim, 500)
	sim.trader.trade(1)
	_apply_trader(sim, 9, 5)
	var data: Dictionary = JSON.parse_string(JSON.stringify(sim.to_save()))
	assert_eq(Array(Simulation.save_problems(data)), [], "a save that loads")
	var back: Simulation = Simulation.from_save(data)
	assert_eq(back.trader.hash_parts(), sim.trader.hash_parts(), "as it was")
	assert_true(back.trader.is_taken(1))
	# A save from before him, its Beacon begun: he sets out.
	data.erase("trader")
	var old: Simulation = Simulation.from_save(data)
	assert_false(old.trader.is_known())
	old.step()
	assert_true(old.trader.is_known(), "he sets out")
	# Each wrong field is named.
	var good: Dictionary = sim.to_save()
	_names_the_field(good, [], 3, "trader:")
	_names_the_field(good, ["here"], null, "trader.here")
	_names_the_field(good, ["left"], 0, "trader.left")
	_names_the_field(good, ["offers"], [], "trader.offers:")
	_names_the_field(good, ["offers", 1, "taken"], 1, "trader.offers[1].taken")
	_names_the_field(good, ["offers", 0, "trade"], "a_cow", "trader.offers[0].trade")


## Checks that [param good] with [param value] put at [param path] of its trader has one problem,
## naming [param field].
func _names_the_field(good: Dictionary, path: Array, value: Variant, field: String) -> void:
	var bad: Dictionary = good.duplicate(true)
	var within: Variant = bad
	var key: Variant = "trader"
	for step: Variant in path:
		within = within[key]
		key = step
	within[key] = value
	var problems: PackedStringArray = Simulation.save_problems(bad)
	assert_eq(problems.size(), 1, "%s: one problem" % field)
	if problems.size() == 1:
		assert_string_starts_with(problems[0], field)
