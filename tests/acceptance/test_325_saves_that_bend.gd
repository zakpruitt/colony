extends ColonyTest
## Acceptance tests for specs/325-saves-that-bend-and-less-in-the-simulation/spec.md.

const SEEDS: Array[int] = [1, 2, 3]
## The id of the benched hero in the saves that bend.
const BENCHED: int = 5
## How many times each board, visit and room is drawn for a seed.
const ROUNDS: int = 3
## What each of the four weighted draws gives, a line a seed. Content decides them: a request, a
## trade, a find or a monster added, or a weight moved, changes them, and nothing else may.
const REQUESTS_DRAWN: Array[String] = [
	(
		"hunt_the_marked@mossy_hollow best_it_again@mossy_hollow "
		+ "break_the_bold@mossy_hollow empty_the_caches@mossy_hollow "
		+ "count_the_hoards@mossy_hollow lend_a_hand@mossy_hollow "
		+ "hunt_the_marked@mossy_hollow break_the_bold@old_crypt cull_the_nests@claypits"
	),
	(
		"empty_the_caches@mossy_hollow prove_it_twice@claypits "
		+ "hunt_the_marked@mossy_hollow cull_the_nests@mossy_hollow "
		+ "best_it_again@mossy_hollow break_the_bold@mossy_hollow lend_a_hand@mossy_hollow "
		+ "hunt_the_marked@claypits do_the_rounds@mossy_hollow"
	),
	(
		"break_the_bold@mossy_hollow count_the_hoards@mossy_hollow "
		+ "hunt_the_marked@old_crypt cull_the_nests@claypits do_the_rounds@mossy_hollow "
		+ "empty_the_caches@mossy_hollow do_the_rounds@mossy_hollow "
		+ "hunt_the_marked@ember_deep prove_it_twice@mossy_hollow"
	),
]
const TRADES_DRAWN: Array[String] = [
	(
		"bones_for_caps clay_for_embers embers_for_tonics bones_for_clay "
		+ "gold_for_firebrick caps_for_embers gold_for_tonics clay_for_tonics "
		+ "caps_for_embers"
	),
	(
		"caps_for_gold embers_for_clay clay_for_tonics clay_for_tonics bones_for_gold "
		+ "gold_for_firebrick firebrick_for_tonics embers_for_tonics gold_for_tonics"
	),
	(
		"bones_for_firebrick caps_for_firebrick clay_for_tonics embers_for_tonics "
		+ "gold_for_firebrick caps_for_bones embers_for_tonics caps_for_gold "
		+ "gold_for_tonics"
	),
]
const FINDS_DRAWN: Array[String] = [
	"windfall purse salvage purse purse salvage purse purse windfall purse purse " + "purse 211778",
	(
		"purse purse purse salvage salvage windfall purse purse windfall windfall purse "
		+ "purse 56878"
	),
	(
		"windfall windfall windfall purse purse salvage purse purse purse windfall "
		+ "windfall purse 444535"
	),
]
const MONSTERS_DRAWN: Array[String] = [
	(
		"cave_bat goblin goblin clay_hound clay_hound clay_hound skeleton ghoul ghoul "
		+ "deep_horror deep_horror 932533"
	),
	"goblin goblin mud_golem mud_golem wraith wraith crystal_beetle deep_horror 56878",
	(
		"cave_bat goblin mud_golem mud_golem clay_hound wraith ghoul fire_imp fire_imp "
		+ "deep_horror 440967"
	),
]

# --- Helpers -------------------------------------------------------------------


## A game of [param seed_value] with every area open and its guardian beaten, every workshop built
## and the Beacon begun: nothing keeps a request or a trade from being drawn.
static func _all_open(seed_value: int) -> Simulation:
	var sim := Simulation.new(seed_value)
	for area: StringName in Content.area_ids():
		sim.expedition.travel.open[area] = true
		sim.expedition.travel.note_beaten(area, Content.area(area).guardian_stage)
	for id: StringName in Content.workshop_ids():
		sim.works.restore_workshop(id, 1, 0, 0, 0)
	sim.works.great.restore(&"beacon", 1)
	return sim


## [method _all_open]'s save through JSON, a tinker on the bench as hero [constant BENCHED].
func _open_save() -> Dictionary:
	var sim: Simulation = _all_open(1)
	bench_hero(sim, Content.hero_class(&"tinker"), 1, BENCHED)
	return _through_json(sim.to_save())


## [method _open_save] with that hero back from a trip with a purse of 5 and a tale.
func _with_trip() -> Dictionary:
	var data: Dictionary = _open_save()
	var trip: Dictionary = {
		"hero": BENCHED,
		"area": "mossy_hollow",
		"trip": "day_trip",
		"ticks_left": 0,
		"haul": 30,
	}
	trip.merge({"back": true, "find": "purse", "find_amount": 5, "tale": "crypt_grave"})
	data["trips"] = [trip]
	return data


## [method _open_save] with the board open: [param first] posted at its first place, the others
## empty for a while.
func _with_request(first: String, progress: int) -> Dictionary:
	var data: Dictionary = _open_save()
	var empty: Dictionary = {"request": "", "area": "", "progress": 0, "wait": 500}
	var posted: Dictionary = {
		"request": first, "area": "mossy_hollow", "progress": progress, "wait": 0
	}
	data["requests"] = {"open": true, "places": [posted, empty, empty.duplicate()]}
	return data


## Loads [param data], which bends at [param field] alone: said once in the log, by name, and not
## again by the save written after it. Null, with a failed assert, when it is refused.
func _bent(data: Dictionary, field: String) -> Simulation:
	assert_eq(Array(Simulation.save_problems(data)), [], "%s is no reason to refuse" % field)
	assert_push_warning_count(0, "asking says nothing: only the load does")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim, "%s loads" % field)
	if sim == null:
		return null
	assert_push_warning(field, "told by its field")
	assert_push_warning_count(1, "and once")
	assert_not_null(Simulation.from_save(_through_json(sim.to_save())), "and loads again")
	assert_push_warning_count(1, "with nothing left to say")
	return sim


## [param data] is refused for [param field].
func _refused(data: Dictionary, field: String) -> void:
	var problems: PackedStringArray = Simulation.save_problems(data)
	assert_eq(problems.size(), 1, "%s: one problem: %s" % [field, ", ".join(problems)])
	if problems.size() == 1:
		assert_string_starts_with(problems[0], field)
	assert_null(Simulation.from_save(data), "%s: not loaded" % field)


# --- R1 ------------------------------------------------------------------------


func test_r1_a_tale_no_longer_told() -> void:
	var data: Dictionary = _with_trip()
	data["trips"][0]["tale"] = "gone_tale"
	var sim: Simulation = _bent(data, "trips[0].tale")
	if sim == null:
		return
	assert_eq(sim.gathering.state_of(BENCHED), Gathering.State.BACK, "the trip is home")
	assert_eq(sim.gathering.tale_of(BENCHED), &"", "without its tale")
	assert_eq(sim.gathering.haul_of(BENCHED), 30, "its haul kept")
	assert_eq(sim.gathering.find_of(BENCHED), &"purse", "and its find")
	assert_eq(sim.gathering.find_amount_of(BENCHED), 5, "whole")


func test_r1_a_find_no_longer_found() -> void:
	var data: Dictionary = _with_trip()
	data["trips"][0]["find"] = "gone_find"
	var sim: Simulation = _bent(data, "trips[0].find")
	if sim == null:
		return
	assert_eq(sim.gathering.find_of(BENCHED), &"", "the find is dropped")
	assert_eq(sim.gathering.find_amount_of(BENCHED), 0, "with what it gave")
	assert_eq(sim.gathering.tale_of(BENCHED), &"crypt_grave", "the tale kept")
	var caps_before: int = sim.party.resource(&"glowcaps")
	sim.gathering.collect(BENCHED)
	sim.gathering.apply(sim.tick + 1)
	assert_eq(sim.party.resource(&"glowcaps"), caps_before + 30, "and the haul is collected")


func test_r1_a_request_no_longer_asked() -> void:
	var sim: Simulation = _bent(_with_request("gone_request", 7), "requests.places[0].request")
	if sim == null:
		return
	assert_eq(sim.requests.request_at(0), &"", "its place is empty")
	assert_eq(sim.requests.area_at(0), &"", "with no area")
	assert_eq(sim.requests.progress_at(0), 0, "and no progress")
	assert_eq(sim.requests.wait_at(1), 500, "the other places as they were")
	sim.step()
	assert_ne(sim.requests.request_at(0), &"", "and fills on the next step")


func test_r1_an_offer_no_longer_made() -> void:
	var data: Dictionary = _open_save()
	data["trader"] = {
		"here": true,
		"left": 900,
		"offers":
		[
			{"trade": "gone_trade", "taken": true},
			{"trade": "bones_for_caps", "taken": true},
			{"trade": "caps_for_bones", "taken": false},
		],
	}
	var sim: Simulation = _bent(data, "trader.offers[0].trade")
	if sim == null:
		return
	assert_true(sim.trader.is_here(), "the trader is here still")
	assert_eq(sim.trader.offer_at(0), &"", "the offer is gone")
	assert_false(sim.trader.is_taken(0), "a place with none, as any is")
	assert_eq(sim.trader.offer_at(1), &"bones_for_caps", "the others stand")
	assert_true(sim.trader.is_taken(1), "one taken")
	assert_eq(sim.trader.offer_at(2), &"caps_for_bones", "one not")


func test_r1_a_draught_shorter_now() -> void:
	var data: Dictionary = _open_save()
	var length: int = Content.draught(&"wise_draught").ticks()
	data["draught"] = {"id": "wise_draught", "ticks_left": length + 1}
	var sim: Simulation = _bent(data, "draught.ticks_left")
	if sim == null:
		return
	assert_eq(sim.draughts.running(), &"wise_draught", "it runs")
	assert_eq(sim.draughts.ticks_left(), length, "for its length now")


func test_r1_a_workshop_that_holds_less_now() -> void:
	var data: Dictionary = _open_save()
	var holds: int = Content.workshop(&"kiln").level_holds[0]
	data["works"]["workshops"]["kiln"] = {
		"level": 1, "held": holds + 2, "ticks_left": 900, "fired": 4
	}
	var sim: Simulation = _bent(data, "works.workshops.kiln.held")
	if sim == null:
		return
	assert_eq(sim.works.held(&"kiln"), holds, "held to what its level holds")
	assert_eq(sim.works.ticks_left(&"kiln"), 900, "the one firing goes on")
	assert_eq(sim.works.fired(&"kiln"), 4, "its count kept")


func test_r1_a_request_that_asks_less_now() -> void:
	var count: int = Content.request(&"cull_the_nests").count
	var data: Dictionary = _with_request("cull_the_nests", count + 40)
	var sim: Simulation = _bent(data, "requests.places[0].progress")
	if sim == null:
		return
	assert_eq(sim.requests.progress_at(0), count, "held to its count")
	assert_true(sim.requests.done_at(0), "so it reads as done")


func test_r1_an_area_past_a_beaten_door() -> void:
	var data: Dictionary = _open_save()
	(data["open_areas"] as Array).erase("claypits")
	var sim: Simulation = _bent(data, "open_areas")
	if sim != null:
		assert_true(sim.expedition.travel.is_open(&"claypits"), "Mossy Hollow's guardian opens it")
	# With that guardian standing it stays shut.
	(data["guardians_beaten"] as Array).erase("mossy_hollow")
	(data["guardian_stages"] as Dictionary).erase("mossy_hollow")
	var shut: Simulation = Simulation.from_save(data)
	assert_not_null(shut, "the save loads")
	if shut != null:
		assert_false(shut.expedition.travel.is_open(&"claypits"), "shut behind its guardian")


func test_r1_a_malformed_save_is_still_refused() -> void:
	var trips: Array[Array] = [["tale", 3], ["find", ["purse"]], ["find_amount", -1]]
	trips.append_array([["trip", "gone_trip"], ["area", "gone_area"], ["hero", 9]])
	for row: Array in trips:
		var data: Dictionary = _with_trip()
		data["trips"][0][row[0]] = row[1]
		_refused(data, "trips[0].%s" % row[0])
	# A trip still out has no story, known to the content or not.
	for key: String in ["tale", "find"]:
		var out: Dictionary = _with_trip()
		var trip: Dictionary = out["trips"][0]
		for told: String in ["tale", "find", "find_amount"]:
			trip.erase(told)
		trip["back"] = false
		trip[key] = "gone"
		_refused(out, "trips[0].%s" % key)
	_refused(_with_request("cull_the_nests", -1), "requests.places[0].progress")
	_refused(_with_request("gone_request", -1), "requests.places[0].progress")
	var asked: Dictionary = _with_request("cull_the_nests", 1)
	asked["requests"]["places"][0]["request"] = 4
	_refused(asked, "requests.places[0].request")
	var draught: Dictionary = _open_save()
	draught["draught"] = {"id": "wise_draught", "ticks_left": 0}
	_refused(draught, "draught.ticks_left")
	draught["draught"] = {"id": "gone_draught", "ticks_left": 5}
	_refused(draught, "draught.id")
	var kiln: Dictionary = _open_save()
	kiln["works"]["workshops"]["kiln"]["held"] = -1
	_refused(kiln, "works.workshops.kiln.held")
	var offers: Dictionary = _open_save()
	var offer: Dictionary = {"trade": 5, "taken": false}
	var none: Dictionary = {"trade": "", "taken": false}
	offers["trader"] = {"here": true, "left": 9, "offers": [offer, none, none]}
	_refused(offers, "trader.offers[0].trade")
	var hero: Dictionary = _open_save()
	hero["heroes"][0]["class"] = "gone_class"
	assert_null(Simulation.from_save(hero), "a class that does not exist")
	assert_push_warning_count(0, "and nothing refused is told as bent")


# --- R3 ------------------------------------------------------------------------


func test_r3_one_way_to_give_and_take() -> void:
	var works: Works = Simulation.new(1).works
	works.add_material(&"tonic", 5)
	works.add_material(&"tonic", 3)
	assert_eq(works.material(&"tonic"), 8, "given")
	works.add_material(&"tonic", -2)
	assert_eq(works.material(&"tonic"), 6, "taken")
	works.add_material(&"tonic", -7)
	assert_push_error("tonic", "more than is held is an error")
	assert_eq(works.material(&"tonic"), 6, "and takes nothing")
	works.add_material(&"tonic", -6)
	assert_eq(works.material(&"tonic"), 0, "all of it")
	assert_push_error_count(1, "with no other error")


# --- R4: one of each small rule ------------------------------------------------


func test_r4_a_weighted_draw() -> void:
	var weights: PackedInt32Array = [0, 3, 0, 1]
	var rng := SimRng.new(4)
	var twin := SimRng.new(4)
	var drawn: Array[int] = []
	var rolled: Array[int] = []
	for i: int in 40:
		drawn.append(rng.weighted(weights))
		rolled.append(1 if twin.next_int(1, 4) <= 3 else 3)
	assert_eq(drawn, rolled, "one number drawn a time, nothing of weight 0")
	assert_true(drawn.has(1) and drawn.has(3), "both of the others")
	assert_eq(rng.weighted([0, 0]), -1, "none when every weight is 0")
	assert_eq(rng.weighted([]), -1, "nor from nothing")
	assert_eq(rng.next_int(0, 9999), twin.next_int(0, 9999), "and no number drawn for it")


func test_r4_who_makes_a_material() -> void:
	var works: Works = Simulation.new(1).works
	assert_eq(MaterialRules.maker_of(works, &"tonic"), &"", "none is built")
	works.restore_workshop(&"kiln", 1, 0, 0, 0)
	assert_eq(MaterialRules.maker_of(works, &"tonic"), &"", "the kiln does not make it")
	works.restore_workshop(&"apothecary", 1, 0, 0, 0)
	assert_eq(MaterialRules.maker_of(works, &"tonic"), &"apothecary")
	assert_eq(MaterialRules.maker_of(works, &"firebrick"), &"kiln")
	assert_eq(MaterialRules.maker_of(works, &"no_such_material"), &"")


func test_r4_game_minutes_in_ticks() -> void:
	assert_eq(Simulation.minutes_to_ticks(1), 600, "a game minute")
	assert_eq(Simulation.minutes_to_ticks(180), 108_000, "three game hours")


# --- R4: the four weighted draws -----------------------------------------------


func test_r4_the_requests_drawn() -> void:
	var none: Array[SimEvent] = []
	for i: int in SEEDS.size():
		var sim: Simulation = _all_open(SEEDS[i])
		var drawn := PackedStringArray()
		for tick: int in range(1, ROUNDS + 1):
			for place: int in Requests.PLACES:
				sim.requests.restore(place, &"", &"", 0, 0)
			sim.requests.apply(tick, none)
			for place: int in Requests.PLACES:
				drawn.append(
					"%s@%s" % [sim.requests.request_at(place), sim.requests.area_at(place)]
				)
		assert_eq(" ".join(drawn), REQUESTS_DRAWN[i], "seed %d" % SEEDS[i])


func test_r4_the_trades_drawn() -> void:
	var offers: Array[StringName] = [&"", &"", &""]
	var taken: Array[bool] = [false, false, false]
	for i: int in SEEDS.size():
		var sim: Simulation = _all_open(SEEDS[i])
		var drawn := PackedStringArray()
		for tick: int in range(1, ROUNDS + 1):
			sim.trader.restore(false, 1, offers, taken)
			sim.trader.apply(tick)
			for place: int in Trader.PLACES:
				drawn.append(String(sim.trader.offer_at(place)))
		assert_eq(" ".join(drawn), TRADES_DRAWN[i], "seed %d" % SEEDS[i])


## With a workshop built and with none; the last number is the stream's next, so a draw that took
## more or fewer numbers shows.
func test_r4_the_finds_drawn() -> void:
	for i: int in SEEDS.size():
		var rng := SimRng.new(SEEDS[i])
		var drawn := PackedStringArray()
		for open: bool in [true, false]:
			for n: int in 6:
				drawn.append(String(FindDef.draw(rng, open)))
		drawn.append(str(rng.next_int(0, 999_999)))
		assert_eq(" ".join(drawn), FINDS_DRAWN[i], "seed %d" % SEEDS[i])


func test_r4_the_monsters_drawn() -> void:
	var room := LabyrinthChamber.new()
	room.index = 1
	room.kind = LabyrinthChamber.Kind.VAULT
	room.rect = Rect2i(0, 0, 20, 5)
	for i: int in SEEDS.size():
		var rng := SimRng.new(SEEDS[i])
		var drawn := PackedStringArray()
		for area: StringName in Content.area_ids():
			for fighter: Combatant in EncounterRoll.roll(room, Content.area(area), 12, 0, &"", rng):
				drawn.append(String(fighter.def_id))
		drawn.append(str(rng.next_int(0, 999_999)))
		assert_eq(" ".join(drawn), MONSTERS_DRAWN[i], "seed %d" % SEEDS[i])
