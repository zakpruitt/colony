extends ColonyTest
## Acceptance tests for specs/268-draughts/spec.md, one per requirement.

const SEED: int = 7
const TONIC: StringName = &"tonic"
const KEEN: StringName = &"keen_draught"
const STOUT: StringName = &"stout_draught"
const LUCKY: StringName = &"lucky_draught"
const WISE: StringName = &"wise_draught"
## R1's table: id, name, stat, amount, game minutes, price in tonics.
const TABLE: Array[Array] = [
	[KEEN, "Keen draught", UpgradeDef.Stat.DAMAGE, 0.10, 240, 12],
	[STOUT, "Stout draught", UpgradeDef.Stat.HEALTH, 0.10, 240, 12],
	[LUCKY, "Lucky draught", UpgradeDef.Stat.GOLD, 0.05, 240, 12],
	[WISE, "Wise draught", UpgradeDef.Stat.XP, 0.15, 240, 12],
]
## A draught of two game minutes, put among the draughts by [method _quick_draught], so a test can
## play the whole of one through the simulation.
const QUICK: StringName = &"test_quick_draught"
## The state hash of a new game of [constant SEED], new and after 3000 ticks, and its save's keys,
## as test_255 recorded them on dev.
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
	"skills",
	"target_depth",
	"tick",
	"upgrades",
	"version",
	"wardrobe",
]

var _quick_added: bool = false


func after_each() -> void:
	if _quick_added:
		_put_content(Content.Kind.DRAUGHTS, QUICK, null)
		_quick_added = false
	super()


# --- Helpers -------------------------------------------------------------------


## A new game of [constant SEED] whose store holds [param tonics] tonics.
static func _tonic_game(tonics: int) -> Simulation:
	var sim := Simulation.new(SEED)
	sim.works.restore_material(TONIC, tonics)
	return sim


## Pours [param id] in [param sim] and steps once; returns that step's events of the draughts'
## kinds.
static func _pour(sim: Simulation, id: StringName) -> Array[SimEvent]:
	sim.drain_events()
	sim.draughts.pour(id)
	sim.step()
	return _draught_events(sim.drain_events())


## The events of the draughts' kinds among [param events].
static func _draught_events(events: Array[SimEvent]) -> Array[SimEvent]:
	var found: Array[SimEvent] = []
	for e: SimEvent in events:
		if e.kind in [SimEvent.Kind.DRAUGHT_POURED, SimEvent.Kind.DRAUGHT_SPENT]:
			found.append(e)
	return found


## Every stat's multiplier in [param sim], by stat.
static func _multipliers(sim: Simulation) -> Dictionary[int, float]:
	var by_stat: Dictionary[int, float] = {}
	for stat: int in UpgradeDef.Stat.values():
		by_stat[stat] = sim.upgrades.multiplier(stat as UpgradeDef.Stat)
	return by_stat


## Puts [constant QUICK] among the draughts until the test ends: the keen draught, two game
## minutes long.
func _quick_draught() -> DraughtDef:
	var def: DraughtDef = Content.draught(KEEN).duplicate() as DraughtDef
	def.id = QUICK
	def.game_minutes = 2
	_put_content(Content.Kind.DRAUGHTS, QUICK, def)
	_quick_added = true
	return def


## A game of [method _game] with 12 tonics whose party, raised to level 60, has journeyed to Ember
## Deep: its kills pay enough gold and XP that 1 + a draught's amount shows past the rounding.
func _in_ember_deep() -> Simulation:
	var sim: Simulation = _tonic_game(12)
	raise_party(sim, 60)
	sim.expedition.travel.open[&"ember_deep"] = true
	sim.set_destination(&"ember_deep", 1)
	step_until(sim, func() -> bool: return sim.expedition.area == &"ember_deep", 600)
	sim.drain_events()
	return sim


## The amount of the first event of [param kind] in [param sim] within
## [param limit] ticks; -1 when none came.
static func _first_amount(sim: Simulation, kind: SimEvent.Kind, limit: int) -> int:
	for i: int in limit:
		sim.step()
		for e: SimEvent in sim.drain_events():
			if e.kind == kind:
				return e.amount
	return -1


# --- R1 ------------------------------------------------------------------------


func test_r1_four_draughts() -> void:
	var ids: Array[StringName] = []
	for row: Array in TABLE:
		ids.append(row[0] as StringName)
	assert_eq(Content.draught_ids(), ids, "the four draughts, in order")
	for row: Array in TABLE:
		var def: DraughtDef = Content.draught(row[0] as StringName)
		if def == null:
			fail_test("no draught %s" % row[0])
			continue
		var what: String = String(def.id)
		assert_eq(def.display_name, row[1] as String, what + "'s name")
		assert_eq(def.stat, row[2] as UpgradeDef.Stat, what + "'s stat")
		assert_almost_eq(def.amount, row[3] as float, 0.0001, what + "'s amount")
		assert_eq(def.game_minutes, row[4] as int, what + "'s game minutes")
		assert_eq(def.ticks(), 240 * 60 * Simulation.TICKS_PER_SECOND, what + "'s ticks")
		assert_eq(def.material, TONIC, what + " is poured from tonics")
		assert_eq(def.price, row[5] as int, what + "'s price")
		assert_eq(def.validate(), PackedStringArray(), what + " validates")
	var base: DraughtDef = Content.draught(KEEN)
	if base == null:
		return
	var refusals: Array[Array] = [
		["material", &"clay", "material: unknown material 'clay'"],
		["price", 0, "price 0 is below 1: a draught costs something"],
		["game_minutes", 0, "game_minutes 0 is below 1: a draught runs a while"],
		["amount", 0.0, "amount 0.0 is not above 0: a draught raises its stat"],
		["stat", UpgradeDef.Stat.TRAVEL_SPEED, "stat 3 is not damage, health, gold or XP"],
	]
	for refusal: Array in refusals:
		var bad: DraughtDef = base.duplicate() as DraughtDef
		bad.set(refusal[0] as String, refusal[1])
		assert_eq(
			bad.validate(), PackedStringArray([refusal[2] as String]), "refused: %s" % refusal[0]
		)


# --- R2 ------------------------------------------------------------------------


func test_r2_pouring() -> void:
	var sim: Simulation = _tonic_game(25)
	sim.draughts.pour(KEEN)
	assert_eq(sim.draughts.running(), &"", "nothing runs before the next step")
	assert_eq(sim.works.material(TONIC), 25, "nothing paid before the next step")
	sim.step()
	var poured: Array[SimEvent] = _draught_events(sim.drain_events())
	assert_eq(poured.size(), 1, "one event on the step")
	if poured.size() == 1:
		assert_eq(poured[0].kind, SimEvent.Kind.DRAUGHT_POURED, "it is poured")
		assert_eq(poured[0].tick, sim.tick, "on that step")
		assert_eq(poured[0].source_id, Content.draught_ids().find(KEEN), "naming the draught")
		assert_eq(poured[0].amount, Content.draught(KEEN).ticks(), "with its ticks")
	assert_eq(sim.draughts.running(), KEEN, "the keen draught runs")
	assert_eq(sim.works.material(TONIC), 13, "the store is 12 lower")

	var replaced: Array[SimEvent] = _pour(sim, LUCKY)
	assert_eq(replaced.size(), 1, "a second pour: one event, no spent")
	if replaced.size() == 1:
		assert_eq(replaced[0].kind, SimEvent.Kind.DRAUGHT_POURED, "the second is poured")
		assert_eq(replaced[0].source_id, Content.draught_ids().find(LUCKY), "the lucky draught")
	assert_eq(sim.draughts.running(), LUCKY, "the second replaces the first")
	assert_eq(sim.draughts.ticks_left(), Content.draught(LUCKY).ticks(), "and starts whole")
	assert_eq(sim.works.material(TONIC), 1, "it costs again")
	assert_eq(sim.upgrades.multiplier(UpgradeDef.Stat.DAMAGE), 1.0, "the first's boon is gone")

	var short: Simulation = _tonic_game(11)
	assert_eq(_pour(short, KEEN).size(), 0, "with 11 tonics: no event")
	assert_eq(short.draughts.running(), &"", "with 11 tonics: nothing runs")
	assert_eq(short.works.material(TONIC), 11, "with 11 tonics: nothing paid")
	var unknown: Simulation = _tonic_game(12)
	assert_eq(_pour(unknown, &"no_such_draught").size(), 0, "an unknown id: no event")
	assert_eq(unknown.draughts.running(), &"", "an unknown id: nothing runs")
	assert_eq(unknown.works.material(TONIC), 12, "an unknown id: nothing paid")


# --- R3 ------------------------------------------------------------------------


func test_r3_what_it_does() -> void:
	for row: Array in TABLE:
		var id: StringName = row[0]
		var stat: UpgradeDef.Stat = row[2]
		var sim: Simulation = _tonic_game(12)
		for upgrade: StringName in Content.upgrade_ids():
			sim.upgrades.set_rank(upgrade, 3)
		var before: Dictionary[int, float] = _multipliers(sim)
		var ranks_alone: float = sim.upgrades.ranks_factor(stat)
		assert_eq(ranks_alone, before[stat], "(%s: the ranks alone, before)" % id)
		_pour(sim, id)
		assert_eq(
			sim.upgrades.ranks_factor(stat), ranks_alone, "%s: the ranks alone do not move" % id
		)
		var after: Dictionary[int, float] = _multipliers(sim)
		for other: int in before:
			if other == stat:
				assert_almost_eq(
					after[other],
					before[other] * (1.0 + (row[3] as float)),
					0.000001,
					"%s raises its stat" % id
				)
				assert_gt(before[other], 1.0, "(%s: ranks on both shelves give the stat)" % id)
			else:
				assert_eq(after[other], before[other], "%s leaves stat %d" % [id, other])

	# A kill's gold and a kill's XP, each against a twin with no draught.
	var told: Array[Array] = [
		[LUCKY, SimEvent.Kind.GOLD_GAINED, 0.05], [WISE, SimEvent.Kind.XP_GAINED, 0.15]
	]
	for row: Array in told:
		var twin: Simulation = _in_ember_deep()
		var poured: Simulation = _in_ember_deep()
		twin.step()
		poured.draughts.pour(row[0] as StringName)
		poured.step()
		var kind: SimEvent.Kind = row[1]
		var plain: int = _first_amount(twin, kind, 6000)
		var raised: int = _first_amount(poured, kind, 6000)
		assert_gt(plain, 0, "(a %s without)" % SimEvent.Kind.keys()[kind])
		var expected: float = plain * (1.0 + (row[2] as float))
		assert_gt(raised, plain, "%s: more under it" % row[0])
		assert_almost_eq(float(raised), expected, 1.6, "%s: 1 + amount times the twin's" % row[0])

	# A hero's blow: each fighter's damage in the first fight, against a twin with no draught.
	var plain_fight: Simulation = _in_ember_deep()
	var keen_fight: Simulation = _in_ember_deep()
	plain_fight.step()
	keen_fight.draughts.pour(KEEN)
	keen_fight.step()
	step_until(plain_fight, func() -> bool: return plain_fight.expedition.battle != null, 6000)
	step_until(keen_fight, func() -> bool: return keen_fight.expedition.battle != null, 6000)
	if plain_fight.expedition.battle != null and keen_fight.expedition.battle != null:
		for hero: Hero in plain_fight.party.heroes:
			var plain_blow: int = plain_fight.expedition.battle.combatant(hero.id).damage
			var keen_blow: int = keen_fight.expedition.battle.combatant(hero.id).damage
			assert_gt(keen_blow, plain_blow, "the keen draught: hero %d's blow is more" % hero.id)
			assert_almost_eq(
				float(keen_blow), plain_blow * 1.1, 1.1, "1.1 times the twin's: hero %d" % hero.id
			)

	# The stout draught heals by the health it adds, and its end holds health to the maximum.
	var stout: Simulation = _tonic_game(12)
	var hurt: Hero = stout.party.heroes[0]
	var fallen: Hero = stout.party.heroes[1]
	hurt.health = 20
	fallen.health = 0
	var old_max: int = hurt.max_health()
	_pour(stout, STOUT)
	assert_gt(hurt.max_health(), old_max, "the stout draught raises maximum health")
	assert_eq(hurt.health, 20 + hurt.max_health() - old_max, "a living hero healed by what it adds")
	assert_eq(fallen.health, 0, "a fallen hero stays fallen")
	for hero: Hero in stout.party.heroes:
		hero.health = hero.max_health()
	var tick: int = stout.tick
	while stout.draughts.running() != &"":
		tick += 1
		stout.draughts.apply(tick)
	for hero: Hero in stout.party.heroes:
		assert_eq(hero.max_health(), roundi(hero.max_health()), "(whole)")
		assert_eq(
			hero.health, hero.max_health(), "held to the maximum as it ends: hero %d" % hero.id
		)
	assert_eq(hurt.max_health(), old_max, "the maximum is back")


# --- R4 ------------------------------------------------------------------------


func test_r4_running_out() -> void:
	var def: DraughtDef = _quick_draught()
	var sim: Simulation = _tonic_game(12)
	for upgrade: StringName in Content.upgrade_ids():
		sim.upgrades.set_rank(upgrade, 2)
	var ranks: float = sim.upgrades.multiplier(UpgradeDef.Stat.DAMAGE)
	_pour(sim, QUICK)
	var poured_at: int = sim.tick
	var events: Array[SimEvent] = []
	# A journey: to the Claypits, opened for the test.
	sim.expedition.travel.open[&"claypits"] = true
	sim.set_destination(&"claypits", 1)
	var arrived: bool = step_until(
		sim, func() -> bool: return sim.expedition.area == &"claypits", 600
	)
	events.append_array(sim.drain_events())
	assert_true(arrived, "(the party journeyed)")
	# A wipe: every hero falls in the next fight.
	step_until(sim, func() -> bool: return sim.expedition.battle != null, 600)
	if sim.expedition.battle != null:
		for c: Combatant in sim.expedition.battle.heroes:
			c.health = 0
	var end: int = poured_at + def.ticks()
	while sim.tick < end - 1:
		sim.step()
		events.append_array(sim.drain_events())
	assert_gt(_of_kind(events, SimEvent.Kind.PARTY_WIPED).size(), 0, "(the party was wiped)")
	assert_eq(_of_kind(events, SimEvent.Kind.DRAUGHT_SPENT).size(), 0, "not spent before its end")
	assert_eq(sim.draughts.running(), QUICK, "running one tick before its length")
	assert_eq(sim.draughts.ticks_left(), 1, "with a tick left")
	sim.step()
	var spent: Array[SimEvent] = _draught_events(sim.drain_events())
	assert_eq(spent.size(), 1, "one event on the tick its length ends")
	if spent.size() == 1:
		assert_eq(spent[0].kind, SimEvent.Kind.DRAUGHT_SPENT, "it is spent")
		assert_eq(spent[0].tick, end, "on that tick")
		assert_eq(spent[0].source_id, Content.draught_ids().find(QUICK), "naming the draught")
	assert_eq(sim.draughts.running(), &"", "nothing runs after")
	assert_eq(sim.upgrades.multiplier(UpgradeDef.Stat.DAMAGE), ranks, "the ranks' alone again")
	assert_eq(_draught_events(run_ticks(sim, 100)).size(), 0, "nothing renews it")


# --- R5 ------------------------------------------------------------------------


func test_r5_asked() -> void:
	var sim: Simulation = _tonic_game(12)
	assert_eq(sim.draughts.running(), &"", "none before")
	assert_eq(sim.draughts.ticks_left(), 0, "no ticks before")
	assert_true(sim.draughts.can_pour(WISE), "12 tonics pour one")
	assert_false(sim.draughts.can_pour(&"no_such_draught"), "an unknown id cannot be poured")
	assert_false(_tonic_game(11).draughts.can_pour(WISE), "11 tonics pour none")
	_pour(sim, WISE)
	assert_eq(sim.draughts.running(), WISE, "the wise draught during")
	assert_eq(sim.draughts.ticks_left(), Content.draught(WISE).ticks(), "its whole length")
	sim.step()
	assert_eq(sim.draughts.ticks_left(), Content.draught(WISE).ticks() - 1, "a tick less a step")
	assert_false(sim.draughts.can_pour(WISE), "the store is empty during")
	sim.works.restore_material(TONIC, 12)
	assert_true(sim.draughts.can_pour(KEEN), "another can be poured over it")
	var tick: int = sim.tick
	while sim.draughts.running() != &"":
		tick += 1
		sim.draughts.apply(tick)
	assert_eq(sim.draughts.ticks_left(), 0, "no ticks after")
	assert_true(sim.draughts.can_pour(WISE), "and one can be poured after")


# --- R6 ------------------------------------------------------------------------


func test_r6_saved() -> void:
	var sim: Simulation = _tonic_game(12)
	_pour(sim, WISE)
	run_ticks(sim, 50)
	var saved: Dictionary = _through_json(sim.to_save())
	assert_true(saved.has("draught"), "a running draught is saved")
	assert_eq(Simulation.save_problems(saved), PackedStringArray(), "and loads")
	var loaded: Simulation = Simulation.from_save(saved)
	if loaded == null:
		return
	assert_eq(loaded.draughts.running(), WISE, "the same draught")
	assert_eq(loaded.draughts.ticks_left(), sim.draughts.ticks_left(), "the same ticks left")
	assert_eq(
		loaded.upgrades.multiplier(UpgradeDef.Stat.XP),
		sim.upgrades.multiplier(UpgradeDef.Stat.XP),
		"the same boon"
	)
	var without: Dictionary = saved.duplicate(true)
	without.erase("draught")
	var none: Simulation = Simulation.from_save(without)
	assert_not_null(none, "a save without it loads")
	if none != null:
		assert_eq(none.draughts.running(), &"", "with none running")
		# The two loads differ by the running draught alone: the wise draught changes no health.
		assert_ne(loaded.state_hash(), none.state_hash(), "a running draught is in the hash")
	var a: int = sim.tick
	var b: int = loaded.tick
	while sim.draughts.running() != &"":
		a += 1
		sim.draughts.apply(a)
	while loaded.draughts.running() != &"" and b < a + 10:
		b += 1
		loaded.draughts.apply(b)
	assert_eq(b, a, "runs out on the same tick as its twin")

	var length: int = Content.draught(WISE).ticks()
	var refusals: Array[Array] = [
		["not a draught", "draught: not a draught (id, ticks_left)"],
		[{"id": "no_such", "ticks_left": 10}, "draught.id: unknown draught 'no_such'"],
		[
			{"id": "wise_draught", "ticks_left": 0},
			"draught.ticks_left: 0 is not from 1 to %d" % length
		],
		[
			{"id": "wise_draught", "ticks_left": length + 1},
			"draught.ticks_left: %d is not from 1 to %d" % [length + 1, length]
		],
		[
			{"id": "wise_draught", "ticks_left": "ten"},
			"draught.ticks_left: missing or not a whole number"
		],
	]
	for refusal: Array in refusals:
		var bad: Dictionary = saved.duplicate(true)
		bad["draught"] = refusal[0]
		var problem: String = refusal[1]
		assert_eq(Simulation.save_problems(bad), PackedStringArray([problem]), problem)

	var fresh := Simulation.new(SEED)
	var hashes: Array[int] = [fresh.state_hash()]
	run_ticks(fresh, 3000)
	hashes.append(fresh.state_hash())
	assert_eq(hashes, TODAY_HASHES, "a fresh game's state hash is today's")
	var keys: Array = fresh.to_save().keys()
	keys.sort()
	assert_eq(keys, TODAY_KEYS as Array, "a fresh game's save keys are today's")


# --- R7 ------------------------------------------------------------------------


func test_r7_unchanged_without_one() -> void:
	var plain := Simulation.new(SEED)
	var given: Simulation = _tonic_game(60)
	var ticks: int = 20 * 60 * Simulation.TICKS_PER_SECOND
	run_ticks(plain, ticks)
	run_ticks(given, ticks)
	assert_eq(given.party.hash_parts(), plain.party.hash_parts(), "the party's hash parts")
	assert_eq(given.expedition.hash_parts(), plain.expedition.hash_parts(), "the expedition's")
	assert_eq(given.works.material(TONIC), 60, "(the tonics were never poured)")
