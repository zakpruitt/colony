extends CampFixture
## Spec 352: the notice board pays no material that has no use left, a hero called home with nothing
## is simply home, and a purse is worth the same wherever the party stands.

const SEED: int = 7
const KILN: StringName = &"kiln"
const BEACON: StringName = &"beacon"
const FIREBRICK: StringName = &"firebrick"
const TONIC: StringName = &"tonic"
const PURSE: StringName = &"purse"

## The finds' weights and the trips' chances as the content has them.
var _weights: Dictionary[StringName, int] = {}
var _chances: Dictionary[StringName, float] = {}


func before_each() -> void:
	super()
	for id: StringName in Content.find_ids():
		_weights[id] = Content.find(id).weight
	for id: StringName in Content.trip_ids():
		_chances[id] = Content.trip(id).find_chance


func after_each() -> void:
	for id: StringName in _weights:
		Content.find(id).weight = _weights[id]
	for id: StringName in _chances:
		Content.trip(id).find_chance = _chances[id]
	super()


# --- Helpers -------------------------------------------------------------------


## A game with both workshops built, a guardian beaten and the Beacon at stage [param stage].
static func _built(stage: int) -> Simulation:
	var sim := Simulation.new(SEED)
	sim.expedition.travel.guardians_beaten[sim.expedition.place] = true
	for id: StringName in Content.workshop_ids():
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	sim.works.great.restore(BEACON, stage)
	return sim


## How many of 1,200 requests posted in [param sim] pay each material, by its id ("" for none).
static func _posted(sim: Simulation) -> Dictionary[StringName, int]:
	var paid: Dictionary[StringName, int] = {&"": 0, FIREBRICK: 0, TONIC: 0}
	for tick: int in 1200 / Requests.PLACES:
		for place: int in Requests.PLACES:
			sim.requests.restore(place, &"", &"", 0, 0)
		sim.requests.apply(tick, [] as Array[SimEvent])
		for place: int in Requests.PLACES:
			var material: StringName = Content.request(sim.requests.request_at(place)).material
			paid[material] += 1
	return paid


# --- R1 ------------------------------------------------------------------------


func test_r1_the_board_pays_nothing_without_a_use() -> void:
	var last: int = Content.great_work(BEACON).stages()
	var building: Dictionary[StringName, int] = _posted(_built(last - 1))
	assert_gt(building[FIREBRICK], 100, "while the Beacon takes it, firebrick is paid")
	assert_gt(building[TONIC], 100, "and tonics")
	var finished: Dictionary[StringName, int] = _posted(_built(last))
	assert_eq(finished[FIREBRICK], 0, "the Beacon finished: none pays firebrick")
	assert_gt(finished[TONIC], 100, "tonics go on being paid")


func test_r1_one_rule_for_all_who_ask() -> void:
	var last: int = Content.great_work(BEACON).stages()
	for stage: int in [0, last - 1, last]:
		var works: Works = _built(stage).works
		assert_eq(MaterialRules.has_use(works, FIREBRICK), stage < last, "firebrick, %d" % stage)
		assert_true(MaterialRules.has_use(works, TONIC), "a draught takes a tonic")
		assert_eq(MaterialRules.maker_of(works, FIREBRICK), KILN)
	assert_eq(MaterialRules.maker_of(Simulation.new(SEED).works, FIREBRICK), &"", "no kiln yet")


# --- R2 ------------------------------------------------------------------------


func test_r2_called_home_with_nothing_a_hero_is_home() -> void:
	for trip: StringName in Content.trip_ids():
		var sim := Simulation.new(SEED)
		var hero: Hero = bench_others(sim, 1, 1)[0]
		var mossy: StringName = sim.expedition.place
		sim.gathering.send(hero.id, mossy, trip)
		run_ticks(sim, 10)
		assert_eq(sim.gathering.state_of(hero.id), Gathering.State.OUT, "setup: %s, out" % trip)
		sim.gathering.call_home(hero.id)
		var told: Array[SimEvent] = _of_kind(run_ticks(sim, 1), SimEvent.Kind.TRIP_ENDED)
		var line: String = "TRIP_ENDED %d %d %d %d %s" % [sim.tick, hero.id, -1, 0, true]
		assert_eq(event_lines(told), [line] as Array[String], "%s: told, with nothing" % trip)
		assert_eq(sim.gathering.state_of(hero.id), Gathering.State.NONE, "%s: home" % trip)
		assert_eq(sim.gathering.waiting(), 0, "%s: nothing to collect" % trip)
		sim.gathering.send(hero.id, mossy, trip)
		sim.step()
		assert_eq(sim.gathering.state_of(hero.id), Gathering.State.OUT, "%s: out again" % trip)
		sim.gathering.call_home(hero.id)
		sim.step()
		sim.roster.swap(hero.id, sim.party.heroes[0].id)
		assert_true(sim.roster.swap_waits(hero.id), "%s: or free to go down" % trip)


func test_r2_called_home_with_something_it_waits() -> void:
	var sim := Simulation.new(SEED)
	var hero: Hero = bench_others(sim, 1, 50)[0]
	var trip: StringName = Content.trip_ids()[0]
	sim.gathering.restore(hero.id, sim.expedition.place, trip, 2, 6, false)
	sim.gathering.call_home(hero.id)
	sim.step()
	assert_eq(sim.gathering.state_of(hero.id), Gathering.State.BACK, "back")
	assert_eq(sim.gathering.haul_of(hero.id), 5, "with what it had")


func test_r2_the_screen_says_so() -> void:
	var main: Main = await _heroes_on(ROOM_SMALL, [&"ranger"] as Array[StringName])
	var sim: Simulation = main.simulation
	var card: RosterCard = main.hud.shop.heroes.bench_cards[0]
	var trip: StringName = Content.trip_ids()[0]
	sim.gathering.send(card.hero_id, sim.expedition.place, trip)
	_frame(main)
	await _play_still(main)
	assert_eq(card.trip_button.text, "Call home", "setup: out")
	assert_eq(card.trip_tip, "Comes home now with nothing", "its tip")
	_click(main, card.trip_button)
	_frame(main)
	await _play_still(main)
	assert_eq(card.trip_button.text, "Gather", "home, with nothing to collect")
	assert_eq(main.hud.journal.sentence_of(0), "The Ranger came home empty-handed", "told")
	assert_eq(main.hud.journal.tone_of(0), UiColours.SOFT, "as a loss is")
	main.free()


# --- R3 ------------------------------------------------------------------------


## The purse a hero back from a trip has, with [param run]'s party on stage [param stage].
func _purse_on(stage: int, reloaded: bool) -> int:
	var sim := Simulation.new(SEED)
	var hero: Hero = bench_others(sim, 1, 50)[0]
	var run: Expedition = sim.expedition
	run.last_stable_depth = 12
	run.deepest_depth = 20
	run.depth = stage
	sim.gathering.restore(hero.id, run.place, Content.trip_ids()[0], 5, 6, false)
	if reloaded:
		sim = Simulation.from_save(_through_json(sim.to_save()))
	for i: int in 5:
		sim.gathering.apply(100 + i)
	assert_eq(sim.gathering.find_of(hero.id), PURSE, "setup: a purse")
	return sim.gathering.find_amount_of(hero.id)


func test_r3_a_purse_is_worth_the_same_everywhere() -> void:
	for id: StringName in Content.find_ids():
		Content.find(id).weight = 1 if id == PURSE else 0
	for id: StringName in Content.trip_ids():
		Content.trip(id).find_chance = 1.0
	var each: float = QuestDef.kill_value(Content.area(&"mossy_hollow").level_at(12)).x
	var worth: int = roundi(Content.find(PURSE).amount * each)
	assert_eq(_purse_on(5, false), worth, "on stage 5: by the safe stage, 12")
	assert_eq(_purse_on(20, false), worth, "on stage 20")
	assert_eq(_purse_on(20, true), worth, "and after a save and a load")


# --- R4 ------------------------------------------------------------------------


func test_r4_a_board_saved_open_loads() -> void:
	var sim: Simulation = _built(0)
	run_ticks(sim, 2)
	var saved: Dictionary = _through_json(sim.to_save())
	var board: Dictionary = saved["requests"]
	assert_false(board.has("open"), "a board in a save is an open one")
	var older: Dictionary = saved.duplicate(true)
	(older["requests"] as Dictionary)["open"] = true
	for each: Dictionary in [saved, older]:
		assert_eq(Simulation.save_problems(each), PackedStringArray(), "it loads")
		var loaded: Simulation = Simulation.from_save(each)
		assert_eq(loaded.requests.hash_parts(), sim.requests.hash_parts(), "the same board")
	saved.erase("requests")
	var opened: Simulation = Simulation.from_save(saved)
	opened.step()
	assert_true(opened.requests.is_open(), "a guardian beaten and no board saved: it opens")


func test_r4_there_is_always_one_to_draw() -> void:
	var plain: int = 0
	for id: StringName in Content.request_ids():
		var def: RequestDef = Content.request(id)
		if def.material == &"" and def.kind != RequestDef.Kind.GUARDIAN:
			plain += 1
	assert_gte(plain, Requests.PLACES, "as many that need nothing first as the board has places")
