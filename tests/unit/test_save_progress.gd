extends ColonyTest
## Unit tests for loading saved progress (Simulation.from_save, save_problems).

## The four of [method _valid]: class, level and XP, one for each role in the roles' order.
const FOUR: Array[Array] = [["knight", 1, 10], ["rogue", 2, 40], ["bard", 1, 0], ["cleric", 3, 100]]


## A save written by hand: four heroes with nothing spent, every later field at what a game that
## never used it holds.
func _valid() -> Dictionary:
	var heroes: Array = []
	for hero: Array in FOUR:
		var paragon: Dictionary = {}
		for training_id: StringName in Content.training_ids():
			paragon[String(training_id)] = 0
		(
			heroes
			. append(
				{
					"class": hero[0],
					"level": hero[1],
					"xp": hero[2],
					"talents": [],
					"used": [],
					"paragon": paragon,
				}
			)
		)
	return {
		"version": Simulation.SAVE_VERSION,
		"seed": 5,
		"tick": 1200,
		"gold": 40,
		"heroes": heroes,
		"last_stable_depth": 2,
		"deepest_depth": 3,
		"target_depth": 3,
		"auto_push": true,
		"upgrades": {},
		"auto_buy": false,
		"pace": "steady",
		"guardian_order": "challenge",
		"side_paths": "explore",
		"area": "mossy_hollow",
		"areas": {},
		"open_areas": ["mossy_hollow"],
		"resources": {},
		"guardians_beaten": [],
		"gathered": [],
		"bench": [],
		"artifacts": [],
		"wardrobe": {"owned": [], "worn": {}},
		"forage_kept": {},
		"mastery": {},
		"pets": {"found": [], "fielded": ""},
	}


func test_whole_floats_load_as_ints() -> void:
	var data: Dictionary = _valid()
	for field: String in ["version", "seed", "tick", "gold", "last_stable_depth"]:
		var number: int = data[field]
		data[field] = float(number)
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null:
		return
	assert_eq(sim.tick, 1200)
	assert_eq(sim.party.gold, 40)
	assert_eq(sim.expedition.last_stable_depth, 2)
	var seed_value: int = sim.to_save()["seed"]
	assert_eq(seed_value, 5)


func test_fractional_and_unrepresentable_numbers_are_refused() -> void:
	for bad: float in [1.5, INF, -INF, NAN, 1e300]:
		var data: Dictionary = _valid()
		data["gold"] = bad
		var problems: PackedStringArray = Simulation.save_problems(data)
		assert_eq(problems.size(), 1, "gold %s: %s" % [bad, problems])
		assert_true(problems.size() == 1 and problems[0].begins_with("gold"))


func test_heroes_come_back_in_order_with_fresh_ids() -> void:
	var sim: Simulation = Simulation.from_save(_valid())
	assert_not_null(sim)
	if sim == null:
		return
	var seen: Array = []
	for hero: Hero in sim.party.heroes:
		seen.append([hero.id, String(hero.class_id), hero.level, hero.xp])
	var expected: Array = []
	for i: int in FOUR.size():
		expected.append([i + 1] + FOUR[i])
	assert_eq(seen, expected)


func test_problems_name_the_hero() -> void:
	var data: Dictionary = _valid()
	var rogue: Dictionary = (data["heroes"] as Array)[1]
	rogue["level"] = 0
	assert_eq(Simulation.save_problems(data), PackedStringArray(["heroes[1].level: below 1"]))


func test_saved_target_is_kept_without_a_change_event() -> void:
	var sim: Simulation = Simulation.from_save(_valid())
	assert_not_null(sim)
	if sim == null:
		return
	sim.step()
	assert_eq(sim.expedition.target_depth, 3)
	for event: SimEvent in sim.drain_events():
		assert_ne(event.kind, SimEvent.Kind.TARGET_DEPTH_CHANGED, "the target was not reset")
		assert_ne(event.kind, SimEvent.Kind.DEPTH_CHANGED, "the party did not move depth")


func test_saving_a_loaded_simulation_gives_the_same_data() -> void:
	var sim: Simulation = Simulation.from_save(_valid())
	assert_not_null(sim)
	if sim != null:
		# Every upgrade is saved, at rank 0 when none is bought.
		var expected: Dictionary = _valid()
		expected["upgrades"] = sim.to_save()["upgrades"]
		# And every hero's skill, its class's own when the save named none.
		for hero: Dictionary in expected["heroes"]:
			var class_id: StringName = StringName(hero["class"] as String)
			hero["skill"] = String(Content.hero_class(class_id).natural_skill())
		assert_eq(sim.to_save(), expected)


func test_a_wardrobe_saved_out_of_order_is_written_in_content_order() -> void:
	var data: Dictionary = _valid()
	data["wardrobe"] = {
		"owned": ["witch_doctor_bloodhex", "rogue_viper", "knight_verdigris"],
		"worn": {"rogue": {"colourway": "rogue_viper"}},
	}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "it loads")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null:
		return
	assert_eq(sim.wardrobe.worn(&"rogue", CosmeticDef.Kind.COLOURWAY), &"rogue_viper")
	var written: Dictionary = sim.to_save()["wardrobe"]
	var owned: Array = written["owned"]
	assert_eq(owned, ["knight_verdigris", "rogue_viper", "witch_doctor_bloodhex"], "in order")
	assert_eq(sim.party.gold, 40, "loading buys nothing")


## A save from a game that found and wore charms still loads: the game holds none, and what the
## save says of them is left unread.
func test_a_save_with_charms_still_loads() -> void:
	var saved: Dictionary = _valid()
	saved["charms"] = {"finds": {"bat_ear": 4, "knucklebone": 1}, "worn": {"knight": "bat_ear"}}
	assert_eq(Simulation.save_problems(saved), PackedStringArray(), "the save is accepted")
	var sim: Simulation = Simulation.from_save(saved)
	assert_eq(sim.party.heroes.size(), 4, "and loads its party")
	assert_eq(sim.party.gold, 40, "and its gold")


## Trips written by hand, their numbers floats as JSON gives them, load on the benched hero they
## name: its id is the one it takes on loading, after the four going down. A trip whose hero is
## not saved is refused even when the bench is empty.
func test_trips_load_on_the_hero_they_name() -> void:
	var data: Dictionary = _valid()
	var tinker: Dictionary = ((data["heroes"] as Array)[0] as Dictionary).duplicate(true)
	tinker["class"] = "tinker"
	data["bench"] = [tinker]
	data["artifacts"] = ["tinker"]
	var trip: Dictionary = {
		"hero": 5.0, "area": "mossy_hollow", "trip": "day_trip", "ticks_left": 500.0, "haul": 96.0
	}
	trip["back"] = false
	data["trips"] = [trip]
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save is accepted")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null:
		return
	assert_eq(sim.party.hero(5).class_id, &"tinker", "(hero 5 is the benched tinker)")
	assert_eq(sim.gathering.state_of(5), Gathering.State.OUT, "out")
	assert_eq(sim.gathering.ticks_left(5), 500, "with its ticks left")
	assert_eq(sim.gathering.haul_of(5), 96, "and its haul")
	var written: Array = _through_json(sim.to_save())["trips"]
	assert_eq(written, [trip], "and written back the same")
	data["bench"] = []
	assert_eq(
		Simulation.save_problems(data),
		PackedStringArray(["trips[0].hero: unknown hero 5"]),
		"no such hero"
	)


## Works written by hand, their numbers floats as JSON gives them, load and are written back the
## same; a workshop with no batch loads idle, whatever ticks it was saved with, and the works are
## written only while a workshop is built.
func test_works_load_as_written() -> void:
	var data: Dictionary = _valid()
	var kiln: Dictionary = {"level": 4.0, "held": 3.0, "ticks_left": 900.0, "fired": 26.0}
	data["works"] = {"workshops": {"kiln": kiln}, "materials": {"firebrick": 70.0}}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save is accepted")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null:
		return
	assert_eq(sim.works.level(&"kiln"), 4, "its level")
	assert_eq(sim.works.held(&"kiln"), 3, "its batches")
	assert_eq(sim.works.ticks_left(&"kiln"), 900, "the ticks left of the one firing")
	assert_eq(sim.works.finish(&"kiln"), 1, "its finish, from the batches fired")
	assert_eq(sim.works.material(&"firebrick"), 70, "the store")
	var written: Dictionary = _through_json(sim.to_save())["works"]
	assert_eq(written, data["works"] as Dictionary, "and written back the same")
	kiln["held"] = 0.0
	var idle: Simulation = Simulation.from_save(data)
	assert_true(idle.works.idle(&"kiln"), "a kiln saved holding none is idle")
	assert_eq(idle.works.ticks_left(&"kiln"), 0, "with no ticks left")
	data["works"] = {"workshops": {}, "materials": {}}
	var empty: Simulation = Simulation.from_save(data)
	assert_false(empty.to_save().has("works"), "nothing built, nothing written")


## Great works written by hand, their stages floats as JSON gives them, load and are written back
## the same beside a workshop; with no workshop built they still are, and a stage of 0 is none.
func test_great_works_load_as_written() -> void:
	var data: Dictionary = _valid()
	var kiln: Dictionary = {"level": 1.0, "held": 0.0, "ticks_left": 0.0, "fired": 0.0}
	var works: Dictionary = {
		"workshops": {"kiln": kiln}, "materials": {"firebrick": 7.0}, "great_works": {"beacon": 3.0}
	}
	data["works"] = works
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save is accepted")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null:
		return
	assert_eq(sim.works.stage(&"beacon"), 3, "its stage")
	var written: Dictionary = _through_json(sim.to_save())["works"]
	assert_eq(written, works, "and written back the same")
	data["works"] = {"workshops": {}, "materials": {}, "great_works": {"beacon": 1.0}}
	var alone: Simulation = Simulation.from_save(data)
	assert_eq(alone.works.stage(&"beacon"), 1, "a stage with no workshop loads")
	var kept: Dictionary = _through_json(alone.to_save())["works"]
	assert_eq(kept, data["works"] as Dictionary, "and is written back")
	data["works"] = {"workshops": {}, "materials": {}, "great_works": {"beacon": 0.0}}
	var none: Simulation = Simulation.from_save(data)
	assert_eq(none.works.stage(&"beacon"), 0, "a stage of 0 is none built")
	assert_false(none.to_save().has("works"), "and nothing is written")


## A draught written by hand, its ticks a float as JSON gives them, loads running with its boon,
## the heroes standing up full at the health it adds, and is written back the same.
func test_a_draught_loads_as_written() -> void:
	var data: Dictionary = _valid()
	var plain: Simulation = Simulation.from_save(data)
	data["draught"] = {"id": "stout_draught", "ticks_left": 500.0}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save is accepted")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null or plain == null:
		return
	assert_eq(sim.draughts.running(), &"stout_draught", "the draught")
	assert_eq(sim.draughts.ticks_left(), 500, "its ticks left")
	assert_almost_eq(sim.upgrades.multiplier(UpgradeDef.Stat.HEALTH), 1.1, 0.000001, "its boon")
	for i: int in sim.party.heroes.size():
		var hero: Hero = sim.party.heroes[i]
		assert_gt(hero.max_health(), plain.party.heroes[i].max_health(), "a higher maximum")
		assert_eq(hero.health, hero.max_health(), "standing up full")
	var written: Dictionary = _through_json(sim.to_save())["draught"]
	assert_eq(written, data["draught"] as Dictionary, "and written back the same")


## A notice board written by hand, its numbers floats as JSON gives them, loads open with each
## place as written, and is written back the same.
func test_a_board_loads_as_written() -> void:
	var data: Dictionary = _valid()
	var places: Array = [
		{"request": "cull_the_nests", "area": "mossy_hollow", "progress": 7.0, "wait": 0.0},
		{"request": "", "area": "", "progress": 0.0, "wait": 900.0},
		{"request": "lend_a_hand", "area": "mossy_hollow", "progress": 4.0, "wait": 0.0},
	]
	data["requests"] = {"places": places}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save is accepted")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null:
		return
	assert_true(sim.requests.is_open(), "the board is open")
	assert_eq(sim.requests.request_at(0), &"cull_the_nests", "the first request")
	assert_eq(sim.requests.progress_at(0), 7, "its progress")
	assert_eq(sim.requests.wait_at(1), 900, "the empty place's wait")
	assert_true(sim.requests.done_at(2), "the third is done")
	assert_eq(sim.requests.waiting(), 1, "and waits to be handed in")
	var written: Dictionary = _through_json(sim.to_save())["requests"]
	assert_eq(written, data["requests"] as Dictionary, "and written back the same")
	data["requests"]["places"][2] = places[0]
	assert_eq(
		Simulation.save_problems(data),
		PackedStringArray(["requests.places[2].request: 'cull_the_nests' is on the board twice"]),
		"one request in two places is refused"
	)


## Practice written by hand, its counts floats as JSON gives them, loads at the ranks it is worth
## and is written back the same; a count of 0 or less, or of no skill of the game's, is dropped.
func test_practice_loads_as_written() -> void:
	var data: Dictionary = _valid()
	data["skills"] = {"lockpicker": float(SkillRanks.RANK_AT[1]), "strongarm": 3.0}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "the save is accepted")
	var sim: Simulation = Simulation.from_save(data)
	assert_not_null(sim)
	if sim == null:
		return
	assert_eq(sim.party.skills.rank(&"lockpicker"), 3, "its rank")
	assert_eq(sim.party.skills.practice(&"strongarm"), 3, "its practice")
	var written: Dictionary = _through_json(sim.to_save())["skills"]
	assert_eq(written, data["skills"] as Dictionary, "and written back the same")
	data["skills"] = {"lockpicker": 0.0, "mender": -2.0, "juggling": 9.0}
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "nor is this a problem")
	var none: Simulation = Simulation.from_save(data)
	assert_false(none.party.skills.any(), "but it is no practice")
	assert_false(none.to_save().has("skills"), "and nothing is written")
