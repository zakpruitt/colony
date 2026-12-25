extends ColonyTest
## Acceptance tests for specs/253-gathering-trips/spec.md, one per requirement.

const SEED: int = 7
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const SHORT: StringName = &"short_trip"
const DAY: StringName = &"day_trip"
const LONG: StringName = &"long_trip"
## R1's table: id to name, game minutes, real hours and haul.
const TRIPS: Dictionary[StringName, Array] = {
	SHORT: ["Short trip", 180, 2, 15],
	DAY: ["Day trip", 360, 4, 24],
	LONG: ["Long trip", 720, 8, 36],
}
## R3's hauls: level to the haul of each trip, in R1's order.
const HAULS: Dictionary[int, Array] = {1: [7, 12, 18], 50: [15, 24, 36], 100: [22, 36, 54]}
## A trip of two game minutes, put among the trips by [method _quick_trip], so a test can play a
## whole one through the simulation.
const QUICK: StringName = &"test_quick_trip"
## The state hash of a new game of [constant SEED], new and after 3000 ticks, and its save's keys,
## recorded on dev before this spec changed anything.
## Re-recorded by spec 308, whose Spider, Ogre, Wraith and Fire imp have a trick each.
## Re-recorded by spec 310, whose heroes work quicker in the skill their class teaches.
## Re-recorded by spec 309, whose party walks well into a room before its quest begins.
## Re-recorded by spec 311, whose fine and grand quests pay more and take longer.
## Re-recorded by spec 312, whose practised skills work quicker and pay more.
## Re-recorded by spec 351, whose party goes back to a gate it fought past and whose rooms wait.
const TODAY_HASHES: Array[int] = [908131921, 1549397438]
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
		_put_content(Content.Kind.TRIPS, QUICK, null)
		_quick_added = false
	super()


# --- Helpers -------------------------------------------------------------------


## A new game of [constant SEED] with [param count] heroes of the classes not going down added to
## its bench at [param level], their artifacts found, with ids from [param first_id] on, each
## [param gap] past the last; stepped once.
static func _benched_game(
	count: int, level: int = 50, first_id: int = 5, gap: int = 1
) -> Simulation:
	var sim := Simulation.new(SEED)
	var id: int = first_id
	for class_id: StringName in Content.hero_class_ids():
		if sim.party.bench.size() >= count:
			break
		if sim.party.has_class(class_id):
			continue
		var hero := Hero.new(id, Content.hero_class(class_id))
		hero.upgrades = sim.upgrades
		hero.level = level
		hero.xp = Hero.xp_for_level(level)
		hero.health = hero.max_health()
		sim.party.bench.append(hero)
		sim.party.artifacts.append(class_id)
		id += gap
	sim.step()
	sim.drain_events()
	return sim


## The benched heroes' ids, in bench order.
static func _bench_ids(sim: Simulation) -> Array[int]:
	var ids: Array[int] = []
	for hero: Hero in sim.party.bench:
		ids.append(hero.id)
	return ids


## Steps [param sim] once and returns that step's events of the trips' kinds.
static func _trip_step(sim: Simulation) -> Array[SimEvent]:
	sim.step()
	var found: Array[SimEvent] = []
	for e: SimEvent in sim.drain_events():
		if (
			e.kind
			in [SimEvent.Kind.TRIP_STARTED, SimEvent.Kind.TRIP_ENDED, SimEvent.Kind.TRIP_COLLECTED]
		):
			found.append(e)
	return found


## [param events] as plain rows: kind, tick, source, target, amount, flag.
static func _rows(events: Array[SimEvent]) -> Array:
	var rows: Array = []
	for e: SimEvent in events:
		rows.append([e.kind, e.tick, e.source_id, e.target_id, e.amount, e.flag])
	return rows


## Puts [constant QUICK] among the trips until the test ends: two game minutes, a haul of 60.
func _quick_trip() -> TripDef:
	var def := TripDef.new()
	def.id = QUICK
	def.display_name = "Quick trip"
	def.order = 9
	def.game_minutes = 2
	def.haul = 60
	_put_content(Content.Kind.TRIPS, QUICK, def)
	_quick_added = true
	return def


## What [param sim]'s gathering holds of hero [param id]: state, area, trip, ticks left, haul.
static func _trip_of(sim: Simulation, id: int) -> Array:
	var g: Gathering = sim.gathering
	return [g.state_of(id), g.area_of(id), g.trip_of(id), g.ticks_left(id), g.haul_of(id)]


# --- R1 ------------------------------------------------------------------------


func test_r1_three_trips() -> void:
	assert_eq(Content.trip_ids(), [SHORT, DAY, LONG] as Array[StringName], "by order")
	for id: StringName in TRIPS:
		var row: Array = TRIPS[id]
		var def: TripDef = Content.trip(id)
		assert_not_null(def, "%s is content" % id)
		if def == null:
			continue
		assert_eq(def.key(), id, "%s found by its id" % id)
		var shown: String = row[0]
		var minutes: int = row[1]
		var haul: int = row[3]
		assert_eq(def.display_name, shown, "%s's name" % id)
		assert_eq(def.game_minutes, minutes, "%s's game minutes" % id)
		assert_eq(
			def.ticks(), (row[1] as int) * 60 * Simulation.TICKS_PER_SECOND, "%s's ticks" % id
		)
		assert_eq(def.ticks(), (row[2] as int) * 3600 * 15, "%s is %d real hours" % [id, row[2]])
		assert_eq(def.haul, haul, "%s's haul" % id)
		assert_eq(def.validate(), PackedStringArray(), "%s is sound" % id)
	var no_minutes: TripDef = Content.trip(SHORT).duplicate() as TripDef
	no_minutes.game_minutes = 0
	assert_true(" ".join(no_minutes.validate()).contains("game_minutes"), "no minutes is refused")
	var no_haul: TripDef = Content.trip(SHORT).duplicate() as TripDef
	no_haul.haul = 0
	assert_true(" ".join(no_haul.validate()).contains("haul"), "no haul is refused")
	assert_null(Content.trip(&"no_such_trip"), "an unknown trip is null")


# --- R2 ------------------------------------------------------------------------


func test_r2_sending() -> void:
	var sim: Simulation = _benched_game(3)
	var ids: Array[int] = _bench_ids(sim)
	var first: int = ids[0]
	assert_eq(sim.expedition.place, MOSSY, "the party is in Mossy Hollow")
	sim.gathering.send(first, MOSSY, SHORT)
	assert_eq(sim.gathering.state_of(first), Gathering.State.NONE, "nothing before the step")
	var events: Array[SimEvent] = _trip_step(sim)
	var place: int = Content.area_ids().find(MOSSY)
	var expected: Array = [[SimEvent.Kind.TRIP_STARTED, sim.tick, first, place, 15, false]]
	assert_eq(_rows(events), expected, "the next step starts it, to the party's own area")
	assert_eq(_trip_of(sim, first), [Gathering.State.OUT, MOSSY, SHORT, 108_000, 15], "out")
	# Refused sends: each does nothing.
	sim.gathering.send(1, MOSSY, SHORT)  # a hero going down
	sim.gathering.send(first, MOSSY, DAY)  # already out
	assert_false(sim.expedition.travel.is_open(CLAYPITS), "the Claypits are closed")
	sim.gathering.send(ids[1], CLAYPITS, SHORT)  # a closed area
	sim.gathering.send(ids[1], MOSSY, &"no_such_trip")  # an unknown trip
	sim.gathering.send(ids[1], &"no_such_area", SHORT)  # an unknown area
	sim.roster.swap(ids[2], 1)
	assert_true(sim.roster.swap_waits(ids[2]), "(a swap waits for camp)")
	sim.gathering.send(ids[2], MOSSY, SHORT)  # named in a waiting swap
	assert_eq(_trip_step(sim), [] as Array[SimEvent], "no refused send has an event")
	assert_eq(sim.gathering.state_of(1), Gathering.State.NONE, "a hero going down is not sent")
	assert_eq(sim.gathering.trip_of(first), SHORT, "one already out keeps its trip")
	assert_eq(sim.gathering.ticks_left(first), 107_999, "and goes on")
	assert_eq(sim.gathering.state_of(ids[1]), Gathering.State.NONE, "nobody sent to a closed area")
	assert_eq(sim.gathering.state_of(ids[2]), Gathering.State.NONE, "nor one in a waiting swap")
	# A second out at once, to another open area.
	sim.expedition.travel.open[CLAYPITS] = true
	sim.gathering.send(ids[1], CLAYPITS, DAY)
	events = _trip_step(sim)
	place = Content.area_ids().find(CLAYPITS)
	expected = [[SimEvent.Kind.TRIP_STARTED, sim.tick, ids[1], place, 24, false]]
	assert_eq(_rows(events), expected, "a second hero sets out")
	assert_eq(sim.gathering.state_of(first), Gathering.State.OUT, "the first still out")
	assert_eq(_trip_of(sim, ids[1]), [Gathering.State.OUT, CLAYPITS, DAY, 216_000, 24], "both out")


# --- R3 ------------------------------------------------------------------------


func test_r3_the_haul() -> void:
	var trips: Array[StringName] = [SHORT, DAY, LONG]
	for level: int in HAULS:
		var sim: Simulation = _benched_game(3, level)
		var ids: Array[int] = _bench_ids(sim)
		# The Old Crypt: none of the bard, the ranger and the tinker has a knack for it.
		sim.expedition.travel.open[&"old_crypt"] = true
		for i: int in 3:
			var haul: int = HAULS[level][i]
			var what: String = "level %d, %s" % [level, trips[i]]
			assert_eq(sim.gathering.haul_for(ids[i], trips[i]), haul, what + ": would bring")
			sim.gathering.send(ids[i], &"old_crypt", trips[i])
		var events: Array[SimEvent] = _trip_step(sim)
		for i: int in 3:
			var what: String = "level %d, %s" % [level, trips[i]]
			var haul: int = HAULS[level][i]
			assert_eq(sim.gathering.haul_of(ids[i]), haul, what + ": brings")
			assert_eq(events[i].amount if i < events.size() else -1, haul, what + ": told")
	# Fixed as it starts: a level gained while out, or a forager rank, changes nothing.
	var fixed: Simulation = _benched_game(2, 1)
	var out: int = _bench_ids(fixed)[0]
	var home: int = _bench_ids(fixed)[1]
	fixed.gathering.send(out, MOSSY, LONG)
	fixed.step()
	raise(fixed.party.hero(out), Hero.LEVEL_CAP)
	fixed.upgrades.set_rank(&"foragers", 10)
	fixed.step()
	assert_eq(fixed.gathering.haul_of(out), 18, "a level gained while out changes nothing")
	assert_eq(fixed.gathering.haul_for(out, LONG), 54, "(a new trip would bring more)")
	assert_eq(fixed.gathering.haul_for(home, LONG), 18, "a forager rank changes nothing")


# --- R4 ------------------------------------------------------------------------


func test_r4_coming_back() -> void:
	var quick: TripDef = _quick_trip()
	assert_eq(quick.ticks(), 1200, "(two game minutes)")
	var sim: Simulation = _benched_game(1)
	var id: int = _bench_ids(sim)[0]
	sim.expedition.travel.open[CLAYPITS] = true
	sim.gathering.send(id, MOSSY, QUICK)
	sim.step()
	var started: int = sim.tick
	sim.drain_events()
	# A journey, then a wipe, while the hero is out.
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
	assert_eq(_of_kind(seen, SimEvent.Kind.TRIP_ENDED), [] as Array[SimEvent], "not yet back")
	assert_eq(_trip_of(sim, id), [Gathering.State.OUT, MOSSY, QUICK, 1, 60], "a tick to go")
	var events: Array[SimEvent] = _trip_step(sim)
	var expected: Array = [[SimEvent.Kind.TRIP_ENDED, started + 1200, id, -1, 60, false]]
	assert_eq(_rows(events), expected, "back on the tick its length ends")
	assert_eq(_trip_of(sim, id), [Gathering.State.BACK, MOSSY, QUICK, 0, 60], "back, waiting")
	assert_eq(sim.gathering.waiting(), 1, "one waits")
	var told: int = 0
	for i: int in 100_000:
		told += sim.gathering.apply(sim.tick + 1 + i).size()
	assert_eq(sim.gathering.haul_of(id), 60, "the haul still waits 100,000 ticks later")
	assert_eq(sim.gathering.state_of(id), Gathering.State.BACK, "with the hero")
	assert_eq(told, 0, "and nothing more happens to it")


# --- R5 ------------------------------------------------------------------------


func test_r5_called_home() -> void:
	var sim: Simulation = _benched_game(2)
	var ids: Array[int] = _bench_ids(sim)
	sim.gathering.send(ids[0], MOSSY, LONG)
	sim.gathering.send(ids[1], MOSSY, LONG)
	sim.step()
	sim.drain_events()
	# A quarter of the long trip out: 108,000 of its 432,000 ticks.
	for i: int in 107_999:
		sim.gathering.apply(sim.tick)
	sim.gathering.call_home(ids[0])
	var events: Array[SimEvent] = _trip_step(sim)
	assert_eq(sim.gathering.ticks_left(ids[1]), 432_000 - 108_000, "(the other out a quarter)")
	var expected: Array = [[SimEvent.Kind.TRIP_ENDED, sim.tick, ids[0], -1, 9, true]]
	assert_eq(_rows(events), expected, "called home a quarter of the way: a quarter of 36")
	assert_eq(_trip_of(sim, ids[0]), [Gathering.State.BACK, MOSSY, LONG, 0, 9], "back with it")
	# Called home on the first tick: nothing.
	var early: Simulation = _benched_game(1)
	var id: int = _bench_ids(early)[0]
	early.gathering.send(id, MOSSY, LONG)
	early.step()
	early.drain_events()
	early.gathering.call_home(id)
	events = _trip_step(early)
	expected = [[SimEvent.Kind.TRIP_ENDED, early.tick, id, -1, 0, true]]
	assert_eq(_rows(events), expected, "called home on its first tick: a haul of nothing")
	assert_eq(early.gathering.state_of(id), Gathering.State.BACK, "back, with nothing")
	# Calling a hero who is back, or has none, does nothing.
	early.gathering.call_home(id)
	early.gathering.call_home(1)
	assert_eq(_trip_step(early), [] as Array[SimEvent], "nothing more")
	assert_eq(early.gathering.state_of(id), Gathering.State.BACK, "still back")
	assert_eq(early.gathering.state_of(1), Gathering.State.NONE, "and the other has none")


# --- R6 ------------------------------------------------------------------------


func test_r6_collecting() -> void:
	_quick_trip()
	var sim: Simulation = _benched_game(2)
	var ids: Array[int] = _bench_ids(sim)
	ids.reverse()  # the ranger first: the bard has a knack for the Claypits
	sim.expedition.travel.open[CLAYPITS] = true
	sim.upgrades.set_rank(&"foragers", 10)  # gathers more of a drop, never of a haul
	assert_false(sim.camp.has_gathered(&"clay"), "(no clay yet)")
	sim.gathering.send(ids[0], CLAYPITS, QUICK)
	sim.gathering.send(ids[1], CLAYPITS, LONG)
	sim.step()
	sim.drain_events()
	sim.gathering.collect(ids[0])
	sim.gathering.collect(ids[1])
	assert_eq(_trip_step(sim), [] as Array[SimEvent], "collecting a hero who is out does nothing")
	assert_eq(sim.gathering.state_of(ids[0]), Gathering.State.OUT, "still out")
	for i: int in 1199:
		sim.gathering.apply(sim.tick)
	assert_eq(sim.gathering.state_of(ids[0]), Gathering.State.BACK, "(back)")
	var before: int = sim.party.resource(&"clay")
	sim.gathering.collect(ids[0])
	var events: Array[SimEvent] = _trip_step(sim)
	var place: int = Content.resource_ids().find(&"clay")
	var expected: Array = [[SimEvent.Kind.TRIP_COLLECTED, sim.tick, ids[0], place, 60, false]]
	assert_eq(_rows(events), expected, "collected")
	assert_eq(sim.party.resource(&"clay"), before + 60, "the party's clay rises by the haul")
	assert_true(sim.camp.has_gathered(&"clay"), "clay counts as gathered")
	assert_eq(_trip_of(sim, ids[0]), [Gathering.State.NONE, &"", &"", 0, 0], "no trip again")
	assert_eq(sim.gathering.waiting(), 0, "none waits")
	sim.step()
	assert_true(sim.camp.has_gathered(&"clay"), "and stays gathered")
	var saved: Dictionary = _through_json(sim.to_save())
	assert_true((saved["gathered"] as Array).has("clay"), "as a save keeps it")
	_check_spent_at_once()


## A haul of nothing marks nothing; a haul that auto-buy spends whole on the step it is collected
## still marks its resource gathered.
func _check_spent_at_once() -> void:
	var quick: TripDef = Content.trip(QUICK)
	var sim: Simulation = _benched_game(2)
	var id: int = _bench_ids(sim)[1]  # the ranger: the bard has a knack for the Claypits
	sim.expedition.travel.open[CLAYPITS] = true
	sim.gathering.send(id, CLAYPITS, QUICK)
	sim.step()
	sim.gathering.call_home(id)
	sim.step()
	sim.gathering.collect(id)
	sim.step()
	assert_eq(sim.gathering.state_of(id), Gathering.State.NONE, "(a haul of nothing collected)")
	assert_false(sim.camp.has_gathered(&"clay"), "a haul of nothing marks nothing")
	# Stout Armor's rank 3 to 4 asks 4 clay; every other upgrade is at its last rank.
	for upgrade_id: StringName in Content.upgrade_ids():
		sim.upgrades.set_rank(upgrade_id, Content.upgrade(upgrade_id).max_rank)
	sim.upgrades.set_rank(&"stout_armor", 3)
	assert_eq(sim.upgrades.resource_cost(&"stout_armor"), 4, "(4 clay asked)")
	sim.party.gold = 1_000_000
	quick.haul = 4
	sim.camp.set_auto_buy(true)
	sim.gathering.send(id, CLAYPITS, QUICK)
	sim.step()
	while sim.gathering.state_of(id) == Gathering.State.OUT:
		sim.gathering.apply(sim.tick)
	assert_eq(sim.gathering.haul_of(id), 4, "(back with 4 clay)")
	while (sim.tick + 1) % Combatant.seconds_to_ticks(Camp.AUTO_BUY_SECONDS) != 0:
		sim.step()
	sim.gathering.collect(id)
	sim.step()
	assert_eq(sim.upgrades.rank(&"stout_armor"), 4, "auto-buy spent the haul on that step")
	assert_eq(sim.party.resource(&"clay"), 0, "all of it")
	assert_true(sim.camp.has_gathered(&"clay"), "and the clay counts as gathered")


# --- R7 ------------------------------------------------------------------------


func test_r7_out_of_the_party() -> void:
	_quick_trip()
	var sim: Simulation = _benched_game(1)
	var id: int = _bench_ids(sim)[0]
	sim.gathering.send(id, MOSSY, QUICK)
	sim.step()
	sim.roster.swap(id, 1)
	assert_eq(sim.roster.waiting(), [] as Array[Vector2i], "no swap for a hero out")
	for i: int in 1200:
		sim.gathering.apply(sim.tick)
	assert_eq(sim.gathering.state_of(id), Gathering.State.BACK, "(back)")
	sim.roster.swap(id, 1)
	assert_eq(sim.roster.waiting(), [] as Array[Vector2i], "nor for one back, not collected")
	# While out, it is a benched hero: the bench's XP share and the forage bonus.
	sim.upgrades.set_rank(&"drill_yard", 3)
	sim.upgrades.set_rank(&"foragers", 5)
	assert_true(sim.party.bench.has(sim.party.hero(id)), "it stays on the bench")
	var xp_before: int = sim.party.hero(id).xp
	sim.expedition.bench.teach(100)
	var share: int = roundi(sim.upgrades.xp_of(100) * sim.upgrades.bench_share())
	assert_gt(share, 0, "(a share to give)")
	assert_eq(sim.party.hero(id).xp, xp_before + share, "given the bench's XP share")
	var resource: StringName = Content.area(sim.expedition.place).resource
	var held: int = sim.party.resource(resource)
	var drop: int = ResourceDrops.amount_at(MonsterDef.Size.LARGE, 1)
	for n: int in 50:
		ResourceDrops.on_quest(sim.expedition, -1, 1)
	var gained: int = sim.party.resource(resource) - held
	assert_eq(gained, 50 * drop * (100 + 10) / 100, "and counts in the forage bonus")
	# Collected, the swap works.
	sim.gathering.collect(id)
	sim.step()
	sim.roster.swap(id, 1)
	assert_eq(sim.roster.waiting(), [Vector2i(id, 1)] as Array[Vector2i], "a swap once collected")
	# The last going down kept at 1 health while travelling, so its next won fight ends in a rest.
	var fielded: Callable = func() -> bool:
		if sim.expedition.state == Expedition.State.TRAVELLING:
			var last: Hero = sim.party.heroes[sim.party.heroes.size() - 1]
			last.health = mini(last.health, 1)
		return sim.party.heroes.has(sim.party.hero(id))
	assert_true(step_until(sim, fielded, ticks_in(600.0)), "and it is made at camp")


# --- R8 ------------------------------------------------------------------------


func test_r8_saved() -> void:
	# Bench ids 7, 9 and 11 load as 5, 6 and 7: a trip follows its hero.
	var sim: Simulation = _benched_game(3, 50, 7, 2)
	var ids: Array[int] = _bench_ids(sim)
	sim.gathering.send(ids[0], MOSSY, SHORT)
	sim.gathering.send(ids[2], MOSSY, DAY)
	sim.step()
	for i: int in 3000:
		sim.step()
	sim.gathering.call_home(ids[2])
	sim.step()
	var data: Dictionary = _through_json(sim.to_save())
	assert_true(data.has("trips"), "trips are saved while any exists")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads: %s" % ", ".join(Simulation.save_problems(data)))
	if loaded == null:
		return
	for i: int in 3:
		var hero: Hero = sim.party.hero(ids[i])
		var twin: Hero = null
		for other: Hero in loaded.party.bench:
			if other.class_id == hero.class_id:
				twin = other
		var what: String = "the %s" % hero.class_id
		assert_eq(_trip_of(loaded, twin.id), _trip_of(sim, hero.id), what + "'s trip loads")
	assert_eq(loaded.gathering.state_of(5), Gathering.State.OUT, "(one out)")
	assert_eq(loaded.gathering.state_of(7), Gathering.State.BACK, "(one back)")
	assert_eq(loaded.gathering.haul_of(7), 24 * 3001 / 216_000, "(with what it brought)")
	# No trips: none written, and a save without loads with none.
	var fresh := Simulation.new(SEED)
	var keys: Array = fresh.to_save().keys()
	keys.sort()
	assert_eq(keys, TODAY_KEYS as Array, "a fresh game's save keys are today's")
	var none: Simulation = Simulation.from_save(_through_json(fresh.to_save()))
	assert_eq(none.gathering.waiting(), 0, "a save with no trips loads with none")
	assert_eq(none.gathering.state_of(1), Gathering.State.NONE, "none at all")
	# The state hash: today's with no trip; the trips in it while any exists.
	var hashes: Array[int] = [fresh.state_hash()]
	for i: int in 3000:
		fresh.step()
	hashes.append(fresh.state_hash())
	assert_eq(hashes, TODAY_HASHES, "a fresh game's state hash is today's")
	var twin_a: Simulation = _benched_game(1)
	var twin_b: Simulation = _benched_game(1)
	var a_id: int = _bench_ids(twin_a)[0]
	twin_a.gathering.send(a_id, MOSSY, SHORT)
	twin_a.step()
	twin_b.step()
	assert_ne(twin_a.state_hash(), twin_b.state_hash(), "a trip is in the hash")
	twin_a.gathering.call_home(a_id)
	twin_a.step()
	twin_b.step()
	twin_a.gathering.collect(a_id)
	twin_a.step()
	twin_b.step()
	assert_eq(twin_a.state_hash(), twin_b.state_hash(), "and gone with it")
	_check_bad_trips(data)
	_check_eight_hours()


## Each bad [code]trips[/code] of [param good] (a save with two) is refused by name.
func _check_bad_trips(good: Dictionary) -> void:
	var cases: Array[Array] = [
		["trips", "not a list", func(_t: Array) -> Variant: return {"hero": 5}],
		[
			"trips[0].hero",
			"unknown hero",
			func(t: Array) -> Variant: return _with_field(t, "hero", 99)
		],
		[
			"trips[0].hero",
			"not on the bench",
			func(t: Array) -> Variant: return _with_field(t, "hero", 1)
		],
		[
			"trips[0].area",
			"unknown area",
			func(t: Array) -> Variant: return _with_field(t, "area", "x")
		],
		[
			"trips[0].trip",
			"unknown trip",
			func(t: Array) -> Variant: return _with_field(t, "trip", "x")
		],
		["trips[1].hero", "twice", func(t: Array) -> Variant: return _with_field(t, "hero", 5, 1)],
		[
			"trips[0].ticks_left",
			"negative ticks",
			func(t: Array) -> Variant: return _with_field(t, "ticks_left", -1)
		],
		[
			"trips[0].haul",
			"negative haul",
			func(t: Array) -> Variant: return _with_field(t, "haul", -3)
		],
		[
			"trips[0].back",
			"not true or false",
			func(t: Array) -> Variant: return _with_field(t, "back", 1)
		],
	]
	for case: Array in cases:
		var data: Dictionary = good.duplicate(true)
		var change: Callable = case[2]
		data["trips"] = change.call((data["trips"] as Array).duplicate(true))
		var problems: PackedStringArray = Simulation.save_problems(data)
		var field: String = case[0]
		var named: bool = false
		for problem: String in problems:
			named = named or problem.begins_with(field + ":")
		assert_true(named, "%s is refused by %s: %s" % [case[1], case[0], ", ".join(problems)])
		assert_null(Simulation.from_save(data), "%s does not load" % case[1])


## [param trips] with entry [param at]'s [param field] set to [param value].
static func _with_field(trips: Array, field: String, value: Variant, at: int = 0) -> Array:
	(trips[at] as Dictionary)[field] = value
	return trips


## A save made near the end of a short trip, loaded and played through the time away at once,
## has the hero back with the haul waiting, on the same tick as the same save stepped a tick at a
## time through the whole simulation, the trip read between ticks.
func _check_eight_hours() -> void:
	var sim: Simulation = _benched_game(1)
	var id: int = _bench_ids(sim)[0]
	sim.gathering.send(id, MOSSY, SHORT)
	sim.step()
	while sim.gathering.ticks_left(id) > 100:
		sim.gathering.apply(sim.tick)
	var data: Dictionary = _through_json(sim.to_save())
	var away: Simulation = Simulation.from_save(data)
	var by_ticks: Simulation = Simulation.from_save(data)
	assert_eq(away.gathering.ticks_left(5), 100, "(saved 100 ticks from its end)")
	var replay := AwayReplay.new(away, 20.0)
	assert_gt(replay.total_ticks, 100, "(the time away is past the trip's end)")
	replay.run(1 << 40)
	assert_true(replay.is_done(), "(the time away played through)")
	assert_eq(away.gathering.state_of(5), Gathering.State.BACK, "back after the time away")
	assert_eq(away.gathering.haul_of(5), 15, "with the haul waiting")
	var back_at: int = -1
	var wrong: String = ""
	for i: int in replay.total_ticks:
		var left: int = by_ticks.gathering.ticks_left(5)
		by_ticks.step()
		for e: SimEvent in by_ticks.drain_events():
			if e.kind == SimEvent.Kind.TRIP_ENDED:
				back_at = e.tick
		var now: int = by_ticks.gathering.ticks_left(5)
		if wrong.is_empty() and now != maxi(left - 1, 0):
			wrong = "tick %d: %d left after %d" % [by_ticks.tick, now, left]
	assert_eq(wrong, "", "a tick at a time, a tick off each step")
	assert_eq(back_at, SaveChecks.whole(data["tick"]) + 100, "back on the tick its length ends")
	assert_eq(_trip_of(away, 5), _trip_of(by_ticks, 5), "the same trip either way")
	assert_eq(away.tick, by_ticks.tick, "(after the same ticks)")


# --- Gathering.called_haul (spec 254) ------------------------------------------


## Gathering.called_haul is what a hero called home on the next step holds: at the start, part
## way and with a tick left; 0 for a hero not out.
func test_called_haul_is_what_call_home_leaves() -> void:
	# Ticks gone of the long trip's 432,000 when asked: none, a third and a bit, all but one.
	for gone: int in [0, 144_001, 431_999]:
		var sim: Simulation = _benched_game(1)
		var id: int = _bench_ids(sim)[0]
		sim.gathering.send(id, MOSSY, LONG)
		sim.step()
		sim.drain_events()
		for i: int in gone:
			sim.gathering.apply(sim.tick)
		var said: int = sim.gathering.called_haul(id)
		sim.gathering.call_home(id)
		sim.step()
		assert_eq(sim.gathering.state_of(id), Gathering.State.BACK, "%d gone: back" % gone)
		assert_eq(said, sim.gathering.haul_of(id), "%d gone: what it holds" % gone)
		assert_eq(sim.gathering.called_haul(id), 0, "%d gone: 0 once back" % gone)
	var none: Simulation = _benched_game(1)
	assert_eq(none.gathering.called_haul(_bench_ids(none)[0]), 0, "0 with no trip")
	assert_eq(none.gathering.called_haul(1), 0, "0 for a hero going down")
