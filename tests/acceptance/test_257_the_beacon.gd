extends ColonyTest
## Acceptance tests for specs/257-the-beacon/spec.md, one per requirement.

const SEED: int = 7
const BEACON: StringName = &"beacon"
const FIREBRICK: StringName = &"firebrick"
## R1's table: per stage, its name, its price in firebrick and what is seen.
const STAGES: Array[Array] = [
	["Footing", 20, "A stone base at camp. The party's torch burns wider."],
	["Tower", 120, "The tower stands. Dark stretches show their monsters sooner."],
	["Lamp room", 300, "A lit window. Side paths glow from a distance."],
	["The light", 720, "A beam over the camp. Every stage is lit to its walls."],
]
## Every stage's price together.
const ALL_FOUR: int = 1160
## The first two stages' prices.
const FOOTING: int = 20
const TOWER: int = 120
## The state hash of a new game of [constant SEED], new and after 3000 ticks, recorded on dev
## before this spec changed anything (spec 255 recorded the same).
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const TODAY_HASHES: Array[int] = [908131921, 1549397438]
## Real seconds in an hour, in ticks at the game's pace.
const AN_HOUR: int = 3600 * 15

# --- Helpers -------------------------------------------------------------------


## A new game of [constant SEED] with [param firebrick] in the store; stepped once.
static func _beacon_game(firebrick: int = 0) -> Simulation:
	var sim := Simulation.new(SEED)
	sim.works.restore_material(FIREBRICK, firebrick)
	sim.step()
	sim.drain_events()
	return sim


## Steps [param sim] once and returns what that step's GREAT_WORK_RAISED events told, a row
## each: tick, great work, stage reached.
static func _raised_step(sim: Simulation) -> Array:
	sim.step()
	var told: Array = []
	for e: SimEvent in sim.drain_events():
		if e.kind == SimEvent.Kind.GREAT_WORK_RAISED:
			told.append([e.tick, e.source_id, e.amount])
	return told


# --- R1 ------------------------------------------------------------------------


func test_r1_the_beacon_is_data() -> void:
	assert_eq(Content.great_work_ids()[0], BEACON, "the first great work")
	var beacon: GreatWorkDef = Content.great_work(BEACON)
	assert_not_null(beacon, "the Beacon is content")
	if beacon == null:
		return
	assert_eq(beacon.key(), BEACON, "found by its id")
	assert_eq(beacon.display_name, "The Beacon", "its name")
	assert_eq(beacon.material, FIREBRICK, "paid in firebrick")
	assert_eq(beacon.stage_names.size(), 4, "four stages")
	for i: int in STAGES.size():
		var row: Array = STAGES[i]
		var what: String = "stage %d" % (i + 1)
		assert_eq(beacon.stage_names[i], row[0] as String, what + "'s name")
		assert_eq(beacon.stage_prices[i], row[1] as int, what + "'s price")
		assert_eq(beacon.stage_lines[i], row[2] as String, what + "'s line")
	assert_eq(beacon.validate(), PackedStringArray(), "the Beacon is sound")
	var uneven: GreatWorkDef = beacon.duplicate() as GreatWorkDef
	uneven.stage_prices = [10, 30, 60] as Array[int]
	assert_true(" ".join(uneven.validate()).contains("stage_prices"), "uneven prices refused")
	var short_lines: GreatWorkDef = beacon.duplicate() as GreatWorkDef
	short_lines.stage_lines = ["a", "b"] as Array[String]
	assert_true(" ".join(short_lines.validate()).contains("stage_lines"), "uneven lines refused")
	var odd: GreatWorkDef = beacon.duplicate() as GreatWorkDef
	odd.material = &"glass"
	assert_true(" ".join(odd.validate()).contains("material"), "an unknown material refused")
	var resource: GreatWorkDef = beacon.duplicate() as GreatWorkDef
	resource.material = &"clay"
	assert_true(" ".join(resource.validate()).contains("material"), "a resource is no material")
	var free: GreatWorkDef = beacon.duplicate() as GreatWorkDef
	free.stage_prices = [10, 0, 60, 150] as Array[int]
	assert_true(" ".join(free.validate()).contains("stage_prices[1]"), "a price of 0 refused")


# --- R2 ------------------------------------------------------------------------


func test_r2_raising() -> void:
	var sim: Simulation = _beacon_game(ALL_FOUR)
	var held: int = ALL_FOUR
	for i: int in STAGES.size():
		sim.works.raise(BEACON)
		assert_eq(sim.works.stage(BEACON), i, "stage %d not before the step" % (i + 1))
		var told: Array = _raised_step(sim)
		assert_eq(told, [[sim.tick, 0, i + 1]], "stage %d told" % (i + 1))
		held -= STAGES[i][1] as int
		assert_eq(sim.works.stage(BEACON), i + 1, "stage %d built" % (i + 1))
		assert_eq(sim.works.material(FIREBRICK), held, "stage %d paid from the store" % (i + 1))
	assert_eq(held, 0, "(all four paid)")
	sim.works.restore_material(FIREBRICK, 1000)
	sim.works.raise(BEACON)
	assert_eq(_raised_step(sim), [], "a fifth tells nothing")
	assert_eq(sim.works.stage(BEACON), 4, "a fifth builds nothing")
	assert_eq(sim.works.material(FIREBRICK), 1000, "a fifth pays nothing")
	# One short.
	var short: Simulation = _beacon_game(FOOTING - 1)
	short.works.raise(BEACON)
	assert_eq(_raised_step(short), [], "one firebrick short tells nothing")
	assert_eq(short.works.stage(BEACON), 0, "one short builds nothing")
	assert_eq(short.works.material(FIREBRICK), FOOTING - 1, "one short pays nothing")
	short.works.raise(&"no_such_work")
	assert_eq(_raised_step(short), [], "an unknown great work does nothing")
	# Two in a step: both when both are paid, one when the second is not.
	var both: Simulation = _beacon_game(FOOTING + TOWER)
	both.works.raise(BEACON)
	both.works.raise(BEACON)
	var told_both: Array = _raised_step(both)
	assert_eq(told_both, [[both.tick, 0, 1], [both.tick, 0, 2]], "two raised in one step")
	assert_eq([both.works.stage(BEACON), both.works.material(FIREBRICK)], [2, 0], "both paid")
	var one: Simulation = _beacon_game(FOOTING + TOWER - 1)
	one.works.raise(BEACON)
	one.works.raise(BEACON)
	assert_eq(_raised_step(one), [[one.tick, 0, 1]], "only the first can be paid")
	assert_eq([one.works.stage(BEACON), one.works.material(FIREBRICK)], [1, TOWER - 1], "one paid")


# --- R3 ------------------------------------------------------------------------


func test_r3_read() -> void:
	var sim: Simulation = _beacon_game()
	assert_eq(sim.works.stage(BEACON), 0, "none built")
	assert_false(sim.works.can_raise(BEACON), "none can be paid with an empty store")
	assert_eq(sim.works.stage(&"no_such_work"), 0, "an unknown great work has no stage")
	assert_false(sim.works.can_raise(&"no_such_work"), "nor can be raised")
	for i: int in STAGES.size():
		var price: int = STAGES[i][1]
		sim.works.restore_material(FIREBRICK, price - 1)
		assert_false(sim.works.can_raise(BEACON), "stage %d: not one short" % (i + 1))
		sim.works.restore_material(FIREBRICK, price)
		assert_true(sim.works.can_raise(BEACON), "stage %d: with its price" % (i + 1))
		assert_eq(sim.works.stage(BEACON), i, "stage %d: %d before" % [i + 1, i])
		sim.works.raise(BEACON)
		sim.step()
		assert_eq(sim.works.stage(BEACON), i + 1, "stage %d: %d after" % [i + 1, i + 1])
	sim.works.restore_material(FIREBRICK, 10_000)
	assert_false(sim.works.can_raise(BEACON), "nothing past the last")


# --- R4 ------------------------------------------------------------------------


func test_r4_no_count_changes() -> void:
	var plain: Simulation = _beacon_game()
	var lit: Simulation = _beacon_game(ALL_FOUR)
	for i: int in STAGES.size():
		lit.works.raise(BEACON)
	for i: int in AN_HOUR:
		plain.step()
		lit.step()
	assert_eq(lit.works.stage(BEACON), 4, "(the Beacon stands at stage 4)")
	assert_eq(plain.works.stage(BEACON), 0, "(none in the other)")
	assert_eq(lit.party.gold, plain.party.gold, "the same gold")
	assert_gt(plain.party.gold, 0, "(gold was earned)")
	assert_eq(_xp(lit), _xp(plain), "the same XP")
	assert_eq(_kills(lit), _kills(plain), "the same kills")
	assert_gt(_kills(plain), 0, "(monsters were killed)")
	var depths: Array[int] = [plain.expedition.deepest_depth, plain.expedition.last_stable_depth]
	var lit_depths: Array[int] = [lit.expedition.deepest_depth, lit.expedition.last_stable_depth]
	assert_eq(lit_depths, depths, "the same depth")
	assert_ne(lit.state_hash(), plain.state_hash(), "(the Beacon is in the hash)")


## Each hero's level and XP, in roster order.
static func _xp(sim: Simulation) -> Array:
	var xp: Array = []
	for hero: Hero in sim.party.roster():
		xp.append([hero.level, hero.xp])
	return xp


## The kills in every area.
static func _kills(sim: Simulation) -> int:
	var count: int = 0
	for id: StringName in Content.area_ids():
		count += sim.expedition.mastery.kills(id)
	return count


# --- R5 ------------------------------------------------------------------------


func test_r5_saved() -> void:
	var sim: Simulation = _beacon_game(FOOTING + TOWER + 5)
	sim.works.raise(BEACON)
	sim.works.raise(BEACON)
	sim.step()
	assert_eq(sim.works.stage(BEACON), 2, "(stage 2 built)")
	var data: Dictionary = _through_json(sim.to_save())
	assert_true(data.has("works"), "works are saved once a stage is built")
	var works: Dictionary = data.get("works", {})
	var great_works: Dictionary = works.get("great_works", {})
	var expected: Dictionary = {"beacon": 2.0}
	assert_eq(great_works, expected, "the stage, by id")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads: %s" % ", ".join(Simulation.save_problems(data)))
	if loaded == null:
		return
	assert_eq(loaded.works.stage(BEACON), 2, "stage 2 loads")
	assert_eq(loaded.works.material(FIREBRICK), 5, "and the store left")
	assert_eq(loaded.works.hash_parts(), sim.works.hash_parts(), "the works hash the same")
	# The old shapes.
	var kiln_only: Dictionary = data.duplicate(true)
	var kiln: Dictionary = {"level": 1, "held": 0, "ticks_left": 0, "fired": 0}
	kiln_only["works"] = {"workshops": {"kiln": kiln}, "materials": {}}
	var old: Simulation = Simulation.from_save(kiln_only)
	assert_not_null(old, "works with no great_works load")
	if old != null:
		assert_eq(old.works.stage(BEACON), 0, "with none built")
		var written: Dictionary = _through_json(old.to_save())["works"]
		assert_false(written.has("great_works"), "none written")
	var no_works: Dictionary = data.duplicate(true)
	no_works.erase("works")
	var older: Simulation = Simulation.from_save(no_works)
	assert_not_null(older, "a save with no works loads")
	if older != null:
		assert_eq(older.works.stage(BEACON), 0, "with none built")
	# Each bad value refused by name.
	var cases: Array[Array] = [
		["works.great_works", "not a dictionary", [2]],
		["works.great_works.lighthouse", "an unknown great work", {"beacon": 2, "lighthouse": 1}],
		["works.great_works.beacon", "a stage past the last", {"beacon": 5}],
		["works.great_works.beacon", "a stage below 0", {"beacon": -1}],
	]
	for case: Array in cases:
		var bad: Dictionary = data.duplicate(true)
		(bad["works"] as Dictionary)["great_works"] = case[2]
		var problems: PackedStringArray = Simulation.save_problems(bad)
		var field: String = case[0]
		var named: bool = false
		for problem: String in problems:
			named = named or problem.begins_with(field + ":")
		assert_true(named, "%s is refused by %s: %s" % [case[1], field, ", ".join(problems)])
		assert_null(Simulation.from_save(bad), "%s does not load" % case[1])
	# Unbuilt: today's hash.
	var fresh := Simulation.new(SEED)
	assert_false(fresh.to_save().has("works"), "nothing built, no works written")
	var hashes: Array[int] = [fresh.state_hash()]
	for i: int in 3000:
		fresh.step()
	hashes.append(fresh.state_hash())
	assert_eq(hashes, TODAY_HASHES, "an unbuilt simulation's state hash is today's")
