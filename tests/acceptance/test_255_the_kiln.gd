extends ColonyTest
## Acceptance tests for specs/255-the-kiln/spec.md, one per requirement.

const SEED: int = 7
const KILN: StringName = &"kiln"
const FIREBRICK: StringName = &"firebrick"
const EMBER_DEEP: StringName = &"ember_deep"
const CLAYPITS: StringName = &"claypits"
const MOSSY: StringName = &"mossy_hollow"
## R1's table: per level, its name, gold, batches held and game minutes a batch.
const LEVELS: Array[Array] = [
	["Kiln", 25_000, 1, 180],
	["Woodpile", 150_000, 2, 180],
	["Potter", 400_000, 2, 135],
	["Clay store", 1_200_000, 4, 135],
]
## Every level's gold together.
const ALL_GOLD: int = 1_775_000
## A batch's clay.
const CLAY: int = 40
## A kiln whose batches take two game minutes, put among the workshops by [method _quick_kiln], so
## a test can play its batches through the whole simulation.
const QUICK: StringName = &"test_quick_kiln"
## The state hash of a new game of [constant SEED], new and after 3000 ticks, and its save's keys,
## recorded on dev before this spec changed anything.
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
const TODAY_HASHES: Array[int] = [908131921, 1891354870]
const TODAY_KEYS: Array[String] = [
	"area",
	"areas",
	"artifacts",
	"auto_buy",
	"auto_push",
	"bench",
	"deepest_depth",
	"forage_kept",
	"gathered",
	"gold",
	"guardian_order",
	"guardians_beaten",
	"heroes",
	"last_stable_depth",
	"mastery",
	"open_areas",
	"pace",
	"pets",
	"resources",
	"seed",
	"side_paths",
	"target_depth",
	"tick",
	"upgrades",
	"version",
	"wardrobe",
]
## Real seconds in eight hours, in ticks at the game's pace.
const EIGHT_HOURS: int = 8 * 3600 * 15

var _quick_added: bool = false


func after_each() -> void:
	if _quick_added:
		_put_content(Content.Kind.WORKSHOPS, QUICK, null)
		_quick_added = false
	super()


# --- Helpers -------------------------------------------------------------------


## A new game of [constant SEED] with Ember Deep open, [param gold] gold, and enough clay and
## embers for [param batches] batches; stepped once.
static func _kiln_game(gold: int = 0, batches: int = 0) -> Simulation:
	var sim := Simulation.new(SEED)
	sim.expedition.travel.open[EMBER_DEEP] = true
	sim.party.gold = gold
	_give_batches(sim, batches)
	sim.step()
	sim.drain_events()
	return sim


## Gives [param sim]'s party the clay and embers of [param batches] kiln batches.
static func _give_batches(sim: Simulation, batches: int) -> void:
	sim.party.set_resource(&"clay", sim.party.resource(&"clay") + CLAY * batches)
	sim.party.set_resource(&"embers", sim.party.resource(&"embers") + 150 * batches)


## A game of [method _kiln_game] with workshop [param id] built to [param level], its gold spent.
func _built(level: int, id: StringName = KILN, batches: int = 0) -> Simulation:
	var sim: Simulation = _kiln_game(0, batches)
	for i: int in level:
		sim.party.gold += Content.workshop(id).level_gold[i]
		sim.works.build(id)
		sim.step()
	sim.drain_events()
	assert_eq(sim.works.level(id), level, "(%s built to level %d)" % [id, level])
	return sim


## Steps [param sim] once and returns that step's events of the works' kinds.
static func _works_step(sim: Simulation) -> Array[SimEvent]:
	sim.step()
	var found: Array[SimEvent] = []
	for e: SimEvent in sim.drain_events():
		if (
			e.kind
			in [SimEvent.Kind.WORKSHOP_BUILT, SimEvent.Kind.BATCH_QUEUED, SimEvent.Kind.BATCH_FIRED]
		):
			found.append(e)
	return found


## What [param events] told, a row each: kind, tick, workshop, amount, flag (the works' events
## name no target).
static func _works_told(events: Array[SimEvent]) -> Array:
	var told: Array = []
	for e: SimEvent in events:
		told.append([e.kind, e.tick, e.source_id, e.amount, e.flag])
	return told


## The kiln's place in [method Content.workshop_ids]: the source of its events.
static func _kiln_place() -> int:
	return Content.workshop_ids().find(KILN)


## Puts [constant QUICK] among the workshops until the test ends: the kiln with batches of two
## game minutes at every level, opened by Mossy Hollow.
func _quick_kiln() -> WorkshopDef:
	var def: WorkshopDef = Content.workshop(KILN).duplicate() as WorkshopDef
	def.id = QUICK
	def.opened_by = MOSSY
	def.level_minutes = [2, 2, 2, 2] as Array[int]
	_put_content(Content.Kind.WORKSHOPS, QUICK, def)
	_quick_added = true
	return def


## What [param sim]'s works hold of workshop [param id]: level, held, ticks left, idle, fired.
static func _shop(sim: Simulation, id: StringName = KILN) -> Array:
	var w: Works = sim.works
	return [w.level(id), w.held(id), w.ticks_left(id), w.idle(id), w.fired(id)]


# --- R1 ------------------------------------------------------------------------


func test_r1_the_kiln_is_data() -> void:
	assert_true(Content.workshop_ids().has(KILN), "a workshop")
	assert_true(Content.material_ids().has(FIREBRICK), "a material")
	var kiln: WorkshopDef = Content.workshop(KILN)
	var brick: MaterialDef = Content.material(FIREBRICK)
	assert_not_null(kiln, "the kiln is content")
	assert_not_null(brick, "firebrick is content")
	if kiln == null or brick == null:
		return
	assert_eq(kiln.key(), KILN, "found by its id")
	assert_eq(brick.key(), FIREBRICK, "found by its id")
	assert_eq([brick.display_name, brick.plural], ["Firebrick", "firebrick"], "its names")
	assert_eq(kiln.display_name, "Kiln", "the kiln's name")
	assert_eq(kiln.opened_by, EMBER_DEEP, "built once Ember Deep is open")
	assert_eq(kiln.inputs, {&"clay": CLAY, &"embers": 150}, "a batch costs 40 clay, 150 embers")
	assert_eq([kiln.output, kiln.amount], [FIREBRICK, 10], "and makes 10 firebrick")
	assert_eq(kiln.finish_at, [25, 100, 400] as Array[int], "its finish")
	assert_eq(kiln.levels(), 4, "four levels")
	for i: int in LEVELS.size():
		var row: Array = LEVELS[i]
		var what: String = "level %d" % (i + 1)
		assert_eq(kiln.level_names[i], row[0] as String, what + "'s name")
		assert_eq(kiln.level_gold[i], row[1] as int, what + "'s gold")
		assert_eq(kiln.level_holds[i], row[2] as int, what + "'s batches held")
		assert_eq(kiln.level_minutes[i], row[3] as int, what + "'s minutes")
		var ticks: int = (row[3] as int) * 60 * Simulation.TICKS_PER_SECOND
		assert_eq(kiln.batch_ticks(i + 1), ticks, what + "'s batch in ticks")
	assert_eq(kiln.batch_ticks(1), 2 * 3600 * 15, "a first-level batch is 2 real hours")
	assert_eq(kiln.validate(), PackedStringArray(), "the kiln is sound")
	assert_eq(brick.validate(), PackedStringArray(), "firebrick is sound")
	var uneven: WorkshopDef = kiln.duplicate() as WorkshopDef
	uneven.level_holds = [1, 2, 2] as Array[int]
	assert_true(" ".join(uneven.validate()).contains("level_holds"), "uneven levels refused")
	var odd_input: WorkshopDef = kiln.duplicate() as WorkshopDef
	odd_input.inputs = {&"clay": 400, &"no_such_resource": 1}
	assert_true(" ".join(odd_input.validate()).contains("inputs"), "an unknown input refused")
	var brick_input: WorkshopDef = kiln.duplicate() as WorkshopDef
	brick_input.inputs = {FIREBRICK: 1}
	assert_true(" ".join(brick_input.validate()).contains("inputs"), "a material is no input")
	var odd_output: WorkshopDef = kiln.duplicate() as WorkshopDef
	odd_output.output = &"clay"
	assert_true(" ".join(odd_output.validate()).contains("output"), "a resource is no output")
	var no_name: MaterialDef = brick.duplicate() as MaterialDef
	no_name.plural = ""
	assert_true(" ".join(no_name.validate()).contains("plural"), "a material without a plural")
	# Not a zone resource.
	assert_false(Content.resource_ids().has(FIREBRICK), "firebrick is no resource")
	assert_null(Content.resource_def(FIREBRICK), "nor found as one")
	for area_id: StringName in Content.area_ids():
		assert_ne(Content.area(area_id).resource, FIREBRICK, "%s does not drop it" % area_id)
	for upgrade_id: StringName in Content.upgrade_ids():
		assert_ne(Content.upgrade(upgrade_id).resource, FIREBRICK, "%s's price" % upgrade_id)
	var sim: Simulation = _built(1, KILN, 1)
	sim.works.queue(KILN)
	for i: int in kiln.batch_ticks(1) + 1:
		sim.works.apply(sim.tick)
	assert_eq(sim.works.material(FIREBRICK), 10, "(firebrick made)")
	assert_eq(sim.party.resource(FIREBRICK), 0, "the party's purse holds none")
	assert_false(sim.party.has_resources(), "and lists nothing")


# --- R2 ------------------------------------------------------------------------


func test_r2_building() -> void:
	var sim := Simulation.new(SEED)
	sim.party.gold = 1_000_000
	sim.step()
	assert_false(sim.expedition.travel.is_open(EMBER_DEEP), "(Ember Deep is closed)")
	assert_false(sim.works.can_build(KILN), "not before Ember Deep opens")
	sim.works.build(KILN)
	assert_eq(_works_step(sim), [] as Array[SimEvent], "nothing told")
	assert_eq(sim.works.level(KILN), 0, "nothing built")
	assert_eq(sim.party.gold, 1_000_000, "nothing paid")
	sim.expedition.travel.open[EMBER_DEEP] = true
	sim.party.gold = (LEVELS[0][1] as int) - 1
	assert_false(sim.works.can_build(KILN), "not without the gold")
	sim.works.build(KILN)
	assert_eq(_works_step(sim), [] as Array[SimEvent], "nothing told without the gold")
	assert_eq(
		[sim.works.level(KILN), sim.party.gold],
		[0, (LEVELS[0][1] as int) - 1],
		"nothing built or paid"
	)
	sim.works.build(&"no_such_workshop")
	assert_eq(_works_step(sim), [] as Array[SimEvent], "an unknown workshop does nothing")
	sim.party.gold = ALL_GOLD + 5
	for i: int in LEVELS.size():
		var gold: int = sim.party.gold
		assert_true(sim.works.can_build(KILN), "level %d can be built" % (i + 1))
		sim.works.build(KILN)
		assert_eq(sim.works.level(KILN), i, "not before the step")
		var events: Array[SimEvent] = _works_step(sim)
		var expected: Array = [
			[SimEvent.Kind.WORKSHOP_BUILT, sim.tick, _kiln_place(), i + 1, false]
		]
		assert_eq(_works_told(events), expected, "level %d told" % (i + 1))
		assert_eq(sim.works.level(KILN), i + 1, "level %d built" % (i + 1))
		assert_eq(sim.party.gold, gold - (LEVELS[i][1] as int), "level %d paid" % (i + 1))
	assert_eq(sim.party.gold, 5, "(all four paid)")
	sim.party.gold = 1_000_000
	assert_false(sim.works.can_build(KILN), "no fifth level")
	sim.works.build(KILN)
	assert_eq(_works_step(sim), [] as Array[SimEvent], "a fifth does nothing")
	assert_eq([sim.works.level(KILN), sim.party.gold], [4, 1_000_000], "nothing built or paid")
	# A level raised mid-batch: the Potter shortens the next batch, not the one firing.
	var mid: Simulation = _built(2, KILN, 2)
	mid.works.queue(KILN)
	mid.works.queue(KILN)
	mid.step()
	var started: int = mid.tick
	for i: int in 1000:
		mid.step()
	mid.party.gold = LEVELS[2][1]
	mid.works.build(KILN)
	mid.step()
	assert_eq(mid.works.level(KILN), 3, "(the Potter built mid-batch)")
	assert_eq(mid.works.ticks_left(KILN), 108_000 - 1001, "the batch firing keeps its length")
	var fired_at: int = -1
	var tick: int = mid.tick
	while fired_at < 0 and tick < started + 200_000:
		tick += 1
		for e: SimEvent in mid.works.apply(tick):
			fired_at = e.tick
	assert_eq(fired_at, started + 108_000, "and fires at its end")
	assert_eq(mid.works.ticks_left(KILN), 81_000, "the next takes the Potter's 135 minutes")


# --- R3 ------------------------------------------------------------------------


func test_r3_queueing() -> void:
	var unbuilt: Simulation = _kiln_game(0, 1)
	assert_false(unbuilt.works.can_queue(KILN), "not unbuilt")
	unbuilt.works.queue(KILN)
	assert_eq(_works_step(unbuilt), [] as Array[SimEvent], "nothing told unbuilt")
	assert_eq(unbuilt.party.resource(&"clay"), CLAY, "nothing paid unbuilt")
	var sim: Simulation = _built(1, KILN, 1)
	assert_true(sim.works.can_queue(KILN), "a batch can be queued")
	sim.works.queue(KILN)
	assert_eq(sim.party.resource(&"clay"), CLAY, "not paid before the step")
	assert_eq(sim.works.held(KILN), 0, "nor held")
	var events: Array[SimEvent] = _works_step(sim)
	var expected: Array = [[SimEvent.Kind.BATCH_QUEUED, sim.tick, _kiln_place(), 1, false]]
	assert_eq(_works_told(events), expected, "queued, told")
	assert_eq([sim.party.resource(&"clay"), sim.party.resource(&"embers")], [0, 0], "paid")
	assert_eq(_shop(sim), [1, 1, 108_000, false, 0], "into an idle kiln: firing on that step")
	var first: int = sim.tick
	# Full at each level's count.
	for level: int in [1, 2, 3, 4]:
		if level > 1:
			sim.party.gold = LEVELS[level - 1][1]
			sim.works.build(KILN)
			sim.step()
			sim.drain_events()
		var holds: int = LEVELS[level - 1][2]
		for n: int in holds - sim.works.held(KILN):
			_give_batches(sim, 1)
			sim.works.queue(KILN)
			events = _works_step(sim)
			assert_eq(events.size(), 1, "level %d takes a batch" % level)
		_give_batches(sim, 1)
		assert_false(sim.works.can_queue(KILN), "level %d full at %d" % [level, holds])
		sim.works.queue(KILN)
		assert_eq(_works_step(sim), [] as Array[SimEvent], "level %d: full, nothing" % level)
		assert_eq(sim.works.held(KILN), holds, "level %d holds %d" % [level, holds])
		assert_eq(sim.party.resource(&"clay"), CLAY, "level %d: nothing paid when full" % level)
		sim.party.set_resource(&"clay", 0)
		sim.party.set_resource(&"embers", 0)
	var gone: int = sim.tick - first
	assert_eq(sim.works.ticks_left(KILN), 108_000 - gone, "queueing behind leaves the first be")
	# Short of either resource.
	var short: Simulation = _built(1)
	for case: Array in [[CLAY - 1, 150, "clay"], [CLAY, 149, "embers"]]:
		short.party.set_resource(&"clay", case[0] as int)
		short.party.set_resource(&"embers", case[1] as int)
		assert_false(short.works.can_queue(KILN), "short of %s" % case[2])
		short.works.queue(KILN)
		assert_eq(_works_step(short), [] as Array[SimEvent], "short of %s: nothing" % case[2])
		assert_eq(short.works.held(KILN), 0, "short of %s: none held" % case[2])
		assert_eq(
			short.party.resource(&"clay"), case[0] as int, "short of %s: nothing paid" % case[2]
		)


# --- R4 ------------------------------------------------------------------------


func test_r4_firing() -> void:
	var quick: WorkshopDef = _quick_kiln()
	assert_eq(quick.batch_ticks(2), 1200, "(two game minutes)")
	var place: int = Content.workshop_ids().find(QUICK)
	var sim: Simulation = _built(2, QUICK, 2)
	sim.expedition.travel.open[CLAYPITS] = true
	sim.works.queue(QUICK)
	sim.works.queue(QUICK)
	sim.step()
	var started: int = sim.tick
	sim.drain_events()
	# A journey, then a wipe, while it fires.
	sim.set_destination(CLAYPITS, 1)
	var seen: Array[SimEvent] = []
	var wiped: bool = false
	while sim.tick < started + 1199:
		sim.step()
		seen.append_array(sim.drain_events())
		if not wiped and not _of_kind(seen, SimEvent.Kind.AREA_CHANGED).is_empty():
			end_fight(sim)
			_wipe(sim)
			wiped = true
	assert_false(_of_kind(seen, SimEvent.Kind.AREA_CHANGED).is_empty(), "the party journeyed")
	assert_false(_of_kind(seen, SimEvent.Kind.PARTY_WIPED).is_empty(), "and was wiped")
	assert_eq(_of_kind(seen, SimEvent.Kind.BATCH_FIRED), [] as Array[SimEvent], "not a tick early")
	assert_eq(_shop(sim, QUICK), [2, 2, 1, false, 0], "a tick to go")
	var events: Array[SimEvent] = _works_step(sim)
	var expected: Array = [[SimEvent.Kind.BATCH_FIRED, started + 1200, place, 10, false]]
	assert_eq(_works_told(events), expected, "fired on the tick its length ends")
	assert_eq(sim.works.material(FIREBRICK), 10, "the store up by 10")
	assert_eq(_shop(sim, QUICK), [2, 1, 1200, false, 1], "the next starts on that tick")
	seen.clear()
	for i: int in 1200:
		sim.step()
		seen.append_array(sim.drain_events())
	expected = [[SimEvent.Kind.BATCH_FIRED, started + 2400, place, 10, true]]
	assert_eq(
		_works_told(_of_kind(seen, SimEvent.Kind.BATCH_FIRED)), expected, "the second, idle after"
	)
	assert_eq(sim.works.material(FIREBRICK), 20, "the store up by 10 again")
	assert_eq(_shop(sim, QUICK), [2, 0, 0, true, 2], "nothing left")


# --- R5 ------------------------------------------------------------------------


func test_r5_idle() -> void:
	var sim: Simulation = _kiln_game(0, 1)
	assert_false(sim.works.idle(KILN), "an unbuilt kiln is not idle")
	sim = _built(1, KILN, 1)
	assert_true(sim.works.idle(KILN), "idle when built")
	sim.works.queue(KILN)
	sim.step()
	assert_false(sim.works.idle(KILN), "not while a batch is held")
	var told: int = 0
	for i: int in 108_000:
		told += sim.works.apply(sim.tick + 1 + i).size()
	assert_eq(told, 1, "(the batch fired)")
	assert_true(sim.works.idle(KILN), "idle again after the last")
	told = 0
	for i: int in 100_000:
		told += sim.works.apply(sim.tick + 108_001 + i).size()
	assert_true(sim.works.idle(KILN), "still idle 100,000 ticks on")
	assert_eq(told, 0, "with nothing told")
	assert_eq(sim.works.material(FIREBRICK), 10, "and nothing more made")


# --- R6 ------------------------------------------------------------------------


func test_r6_use_is_counted() -> void:
	_quick_kiln()
	var sim: Simulation = _built(1, QUICK)
	assert_eq(sim.works.finish(QUICK), 0, "no finish when new")
	for row: Array in [[24, 0, 1], [99, 1, 2], [399, 2, 3]]:
		var before: int = row[0]
		sim.works.restore_workshop(QUICK, 1, 0, 0, before)
		assert_eq(sim.works.finish(QUICK), row[1] as int, "the finish at %d fired" % before)
		_give_batches(sim, 1)
		sim.works.queue(QUICK)
		sim.step()
		for i: int in 1200:
			sim.works.apply(sim.tick)
		assert_eq(sim.works.fired(QUICK), before + 1, "(one more fired)")
		assert_eq(sim.works.finish(QUICK), row[2] as int, "the finish at %d fired" % (before + 1))


# --- R7 ------------------------------------------------------------------------


func test_r7_the_store() -> void:
	var sim: Simulation = _built(1)
	sim.works.restore_material(FIREBRICK, 30)
	assert_eq(sim.works.material(FIREBRICK), 30, "(30 held)")
	sim.works.spend(FIREBRICK, 31)
	sim.step()
	assert_eq(sim.works.material(FIREBRICK), 30, "one past the store takes nothing")
	sim.works.spend(FIREBRICK, 12)
	assert_eq(sim.works.material(FIREBRICK), 30, "not before the step")
	sim.step()
	assert_eq(sim.works.material(FIREBRICK), 18, "a spend within the store takes it")
	sim.works.spend(FIREBRICK, -5)
	sim.works.spend(&"no_such_material", 1)
	sim.step()
	assert_eq(sim.works.material(FIREBRICK), 18, "a negative spend takes nothing")
	sim.works.spend(FIREBRICK, 18)
	sim.step()
	assert_eq(sim.works.material(FIREBRICK), 0, "the whole store can be spent")


# --- R8 ------------------------------------------------------------------------


func test_r8_saved() -> void:
	var sim: Simulation = _built(2, KILN, 2)
	sim.works.restore_material(FIREBRICK, 30)
	sim.works.queue(KILN)
	sim.works.queue(KILN)
	for i: int in 3001:
		sim.step()
	var data: Dictionary = _through_json(sim.to_save())
	assert_true(data.has("works"), "works are saved once a workshop is built")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads: %s" % ", ".join(Simulation.save_problems(data)))
	if loaded == null:
		return
	assert_eq(_shop(loaded), [2, 2, 108_000 - 3000, false, 0], "mid-batch, one waiting")
	assert_eq(_shop(loaded), _shop(sim), "the kiln loads the same")
	assert_eq(loaded.works.material(FIREBRICK), 30, "the store loads the same")
	assert_eq(loaded.works.hash_parts(), sim.works.hash_parts(), "the works hash the same")
	# Nothing built: none written, and a save without loads with nothing built.
	var fresh := Simulation.new(SEED)
	var keys: Array = fresh.to_save().keys()
	keys.sort()
	assert_eq(keys, TODAY_KEYS as Array, "a fresh game's save keys are today's")
	var none: Simulation = Simulation.from_save(_through_json(fresh.to_save()))
	assert_eq(_shop(none), [0, 0, 0, false, 0], "a save with no works loads unbuilt")
	var hashes: Array[int] = [fresh.state_hash()]
	for i: int in 3000:
		fresh.step()
	hashes.append(fresh.state_hash())
	assert_eq(hashes, TODAY_HASHES, "a fresh game's state hash is today's")
	var twin_a: Simulation = _built(1)
	var twin_b: Simulation = _kiln_game()
	for i: int in twin_a.tick - twin_b.tick:
		twin_b.step()
	assert_ne(twin_a.state_hash(), twin_b.state_hash(), "a built kiln is in the hash")
	_check_bad_works(data)
	_check_eight_hours(data)


## Each bad [code]works[/code] of [param good] (a kiln holding two) is refused by name.
func _check_bad_works(good: Dictionary) -> void:
	var cases: Array[Array] = [
		["works", "not a dictionary", func(_w: Dictionary) -> Variant: return [1]],
		[
			"works.workshops.oven",
			"an unknown workshop",
			func(w: Dictionary) -> Variant: return _with(w, "workshops", "oven", {})
		],
		[
			"works.materials.glass",
			"an unknown material",
			func(w: Dictionary) -> Variant: return _with(w, "materials", "glass", 3)
		],
		[
			"works.materials.firebrick",
			"a negative store",
			func(w: Dictionary) -> Variant: return _with(w, "materials", "firebrick", -1)
		],
		[
			"works.workshops.kiln.level",
			"a level past the last",
			func(w: Dictionary) -> Variant: return _with_kiln(w, "level", 5)
		],
		[
			"works.workshops.kiln.held",
			"more batches than the level holds",
			func(w: Dictionary) -> Variant: return _with_kiln(w, "held", 3)
		],
		[
			"works.workshops.kiln.held",
			"negative batches",
			func(w: Dictionary) -> Variant: return _with_kiln(w, "held", -1)
		],
		[
			"works.workshops.kiln.ticks_left",
			"negative ticks",
			func(w: Dictionary) -> Variant: return _with_kiln(w, "ticks_left", -1)
		],
		[
			"works.workshops.kiln.fired",
			"a negative count",
			func(w: Dictionary) -> Variant: return _with_kiln(w, "fired", -2)
		],
		[
			"works.workshops.kiln.level",
			"a negative level",
			func(w: Dictionary) -> Variant: return _with_kiln(w, "level", -1)
		],
	]
	for case: Array in cases:
		var data: Dictionary = good.duplicate(true)
		var change: Callable = case[2]
		data["works"] = change.call((data["works"] as Dictionary).duplicate(true))
		var problems: PackedStringArray = Simulation.save_problems(data)
		var field: String = case[0]
		var named: bool = false
		for problem: String in problems:
			named = named or problem.begins_with(field + ":")
		assert_true(named, "%s is refused by %s: %s" % [case[1], case[0], ", ".join(problems)])
		assert_null(Simulation.from_save(data), "%s does not load" % case[1])


## [param works] with [param key] of its [param part] set to [param value].
static func _with(works: Dictionary, part: String, key: String, value: Variant) -> Dictionary:
	(works[part] as Dictionary)[key] = value
	return works


## [param works] with the kiln's [param field] set to [param value].
static func _with_kiln(works: Dictionary, field: String, value: Variant) -> Dictionary:
	((works["workshops"] as Dictionary)["kiln"] as Dictionary)[field] = value
	return works


## The save [param data], a kiln holding two batches, loaded and played through eight hours away
## at once, through the whole simulation, has fired both and stands idle, as the same save's
## kiln stepped a tick at a time does, each batch fired on the same tick. The tick at a time is
## the works' own step: the whole simulation a second time would add twenty seconds to the suite.
func _check_eight_hours(data: Dictionary) -> void:
	var away: Simulation = Simulation.from_save(data)
	var by_ticks: Simulation = Simulation.from_save(data)
	var replay := AwayReplay.new(away, 8 * 3600.0)
	assert_eq(replay.total_ticks, EIGHT_HOURS, "(eight hours away)")
	while not replay.is_done():
		replay.run(1 << 40)
	assert_eq(_shop(away), [2, 0, 0, true, 2], "both fired, idle, after eight hours away")
	assert_eq(away.works.material(FIREBRICK), 50, "the store up by 20")
	var saved_at: int = SaveChecks.whole(data["tick"])
	var fired_at: Array[int] = []
	for i: int in EIGHT_HOURS:
		for e: SimEvent in by_ticks.works.apply(saved_at + 1 + i):
			if e.kind == SimEvent.Kind.BATCH_FIRED:
				fired_at.append(e.tick)
	var expected: Array[int] = [saved_at + 105_000, saved_at + 213_000]
	assert_eq(fired_at, expected, "a tick at a time: each fired at its end")
	assert_eq(_shop(away), _shop(by_ticks), "the same kiln either way")
	assert_eq(away.works.material(FIREBRICK), by_ticks.works.material(FIREBRICK), "and store")
	assert_eq(away.tick, saved_at + EIGHT_HOURS, "(after the same ticks)")
