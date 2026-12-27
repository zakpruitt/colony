extends ColonyTest
## Acceptance tests for specs/396-equal-pay/spec.md, one per requirement. R4, eight hours of play in
## each area, is measured: docs/balance.md, "After spec 396", and the pull request's.

const SEED: int = 396
## The level of a party that wins any fight here at once.
const STRONG: int = 60

## The first of each area's four stages that ask the same of a party, and how many there are.
const SETS: Dictionary[StringName, int] = {
	&"ember_deep": 6, &"old_crypt": 11, &"claypits": 16, &"mossy_hollow": 31
}
const SET_STAGES: int = 4
## The party that holds them: its level, and the ranks it has bought.
const LEVEL: int = 54
const RANKS: Dictionary[StringName, int] = {
	&"sharp_blades": 25, &"stout_armor": 25, &"colony_banner": 18, &"colony_rampart": 18
}
## How long each stage is held: five minutes by the clock, which tell the areas apart much as an
## hour does. They flatter Mossy Hollow, whose quests and caches are all fresh, by some 0.03.
const HOLD_TICKS: int = 4500
## Three seeds that stand for many: held so long, each area's share of Ember Deep's pay is within
## three hundredths of what sixty seeds give it. Three others fail one time in five, so when a
## change to the rooms or the quests fails this, measure many seeds before believing it.
const HOLD_SEEDS: Array[int] = [58, 59, 60]
## How far from Ember Deep's an area's pay may be.
const AN_EIGHTH: float = 0.125

## Each area's deep pay as its data holds it: the stage from which it is all paid, and how many
## times over a kill's XP and gold count there.
const DEEP: Dictionary[StringName, Array] = {
	&"mossy_hollow": [30, 5.0, 2.0],
	&"claypits": [15, 1.9, 1.4],
	&"old_crypt": [10, 1.4, 1.35],
	&"ember_deep": [0, 1.0, 1.0],
}
## How many times over a kill's XP and gold count on some stages of each, worked out by hand from
## those: once up to stage 5, the first guardian's, and evenly more on each stage after it.
const TIMES: Dictionary[StringName, Dictionary] = {
	&"mossy_hollow":
	{
		4: Vector2(1.0, 1.0),
		5: Vector2(1.0, 1.0),
		6: Vector2(1.16, 1.04),
		20: Vector2(3.4, 1.6),
		29: Vector2(4.84, 1.96),
		30: Vector2(5.0, 2.0),
		31: Vector2(5.0, 2.0),
		45: Vector2(5.0, 2.0),
	},
	&"claypits":
	{
		5: Vector2(1.0, 1.0),
		6: Vector2(1.09, 1.04),
		10: Vector2(1.45, 1.2),
		14: Vector2(1.81, 1.36),
		15: Vector2(1.9, 1.4),
		20: Vector2(1.9, 1.4),
	},
	&"old_crypt":
	{
		5: Vector2(1.0, 1.0),
		6: Vector2(1.08, 1.07),
		9: Vector2(1.32, 1.28),
		10: Vector2(1.4, 1.35),
		15: Vector2(1.4, 1.35),
	},
	&"ember_deep": {5: Vector2(1.0, 1.0), 6: Vector2(1.0, 1.0), 20: Vector2(1.0, 1.0)},
}


## One seed's rooms for every area: its stages 6 to 9, over and over. Each set of four stages is
## held in the same rooms, so that what is compared is the pay and not the luck of the rooms.
class SharedRooms:
	extends Labyrinth

	func _init(seed_in: int) -> void:
		super(seed_in, "shared/", Labyrinth.Shape.WINDING)

	func level(depth: int) -> LabyrinthLevel:
		return super(5 + depth % 5)


## Stands [param sim]'s party on [param stage] of [param area], every area open, to hold it.
static func _hold_stage(sim: Simulation, area: StringName, stage: int) -> void:
	var run: Expedition = sim.expedition
	run.travel.restore(run, area, Content.area_ids(), {} as Dictionary[StringName, Vector2i])
	Arrival.from_save(run, 0, stage, stage, stage, false)


# --- R1 ------------------------------------------------------------------------


## What the party is given holding [param stage] of [param area] in the rooms of
## [param seed_value]: Vector2(each hero's XP, the gold).
func _pay_held(area: StringName, stage: int, seed_value: int) -> Vector2:
	var sim: Simulation = winding_simulation(seed_value)
	for id: StringName in RANKS:
		sim.upgrades.set_rank(id, RANKS[id])
	for hero: Hero in sim.party.heroes:
		raise_spent(hero, LEVEL)
	sim.expedition.travel._labyrinths[area] = SharedRooms.new(seed_value)
	_hold_stage(sim, area, stage)
	var first: Hero = sim.party.heroes[0]
	var before := Vector2(first.xp, sim.party.gold)
	for i: int in HOLD_TICKS:
		sim.step()
		sim.drain_events()
	var what: String = "stage %d of %s, seed %d" % [stage, area, seed_value]
	assert_eq([sim.expedition.place, sim.expedition.depth], [area, stage], "held: " + what)
	assert_eq(first.level, LEVEL, "the same party all along: " + what)
	return Vector2(first.xp, sim.party.gold) - before


func test_r1_as_hard_pays_as_much() -> void:
	var paid: Dictionary[StringName, Vector2] = {}
	for area: StringName in SETS:
		paid[area] = Vector2.ZERO
		for stage: int in range(SETS[area], SETS[area] + SET_STAGES):
			for seed_value: int in HOLD_SEEDS:
				paid[area] += _pay_held(area, stage, seed_value)
	var ember_deep: Vector2 = paid[&"ember_deep"]
	assert_gt(ember_deep.x, 0.0, "Ember Deep gives XP")
	assert_gt(ember_deep.y, 0.0, "and gold")
	for area: StringName in SETS:
		var share: Vector2 = paid[area] / ember_deep
		assert_between(share.x, 1.0 - AN_EIGHTH, 1.0 + AN_EIGHTH, "%s's XP to Ember Deep's" % area)
		assert_between(
			share.y, 1.0 - AN_EIGHTH, 1.0 + AN_EIGHTH, "%s's gold to Ember Deep's" % area
		)


# --- R2 ------------------------------------------------------------------------


## A game whose party, able to win at once, stands on [param stage] of [param area].
func _strong_on(area: StringName, stage: int) -> Simulation:
	var sim: Simulation = winding_simulation(SEED)
	raise_party(sim, STRONG)
	_hold_stage(sim, area, stage)
	return sim


## Kills [param def_id] in play on the stage [param sim]'s party stands on, a [param champion] or
## not, and holds its pay to what its level gives, counted [param times] over (XP, gold). Returns
## what was told.
func _check_kill(
	sim: Simulation, def_id: StringName, times: Vector2, champion: bool = false
) -> Array[SimEvent]:
	var run: Expedition = sim.expedition
	var def: MonsterDef = Content.monster(def_id)
	var level: int = run.level_at(run.depth)
	var dead := Combatant.from_monster(def, level, Expedition.FIRST_MONSTER_ID)
	dead.health = 1
	dead.champion = champion
	var room: LabyrinthChamber = null
	for chamber: LabyrinthChamber in sim.labyrinth.level(run.depth).chambers:
		if chamber.kind != LabyrinthChamber.Kind.VAULT:
			room = chamber
	run.chambers.fill(run.depth, room.index).monsters = [dead]
	# A twin of the stream its gold is rolled from, to know the roll.
	var twin := SimRng.new(0)
	twin._rng.state = run._loot_rng.save_state()["state"]
	var rolled: int = twin.next_int(def.gold_min, def.gold_max)
	sim.drain_events()
	run._start_battle(room)
	step_until(sim, func() -> bool: return run.battle == null, LIMIT_TICKS_90_S)
	var told: Array[SimEvent] = sim.drain_events()
	var above: int = maxi(level - def.base_level, 0)
	var what: String = "%s, stage %d of %s" % [def_id, run.depth, run.place]
	if champion:
		what += ", a champion"
	var xp: int = roundi(def.xp * pow(1.05, above) * times.x) * Champions.xp_times(dead)
	var gold: int = roundi(rolled * pow(1.08, above) * times.y) * Champions.gold_times(dead)
	var given: Array[int] = []
	given.assign(
		_of_kind(told, SimEvent.Kind.XP_GAINED).map(func(e: SimEvent) -> int: return e.amount)
	)
	# Each hero going down has all of it, and then each at Camp its share.
	var due: Array[int] = [xp, xp, xp, xp]
	for hero: Hero in sim.party.bench:
		due.append(roundi(xp * sim.upgrades.bench_share()))
	assert_eq(given, due, "each hero's XP: " + what)
	given.assign(
		_of_kind(told, SimEvent.Kind.GOLD_GAINED).map(func(e: SimEvent) -> int: return e.amount)
	)
	assert_eq(given, [gold] as Array[int], "the gold: " + what)
	return told


## What a locked chest, a rune stone and a cache pay on [param stage] of [param area], gold and XP
## as told.
func _pay_beside_kills(area: StringName, stage: int) -> Array[int]:
	var sim: Simulation = _strong_on(area, stage)
	var run: Expedition = sim.expedition
	var worker: int = sim.party.heroes[1].id
	for quest: StringName in [&"locked_chest", &"rune_stone"]:
		run.work._quest = quest
		run.work._key = Vector2i(stage, 0)
		run.work._worker = worker
		run.work.step(run)
	run.side_path = 0
	run._side._opener = worker
	run._side._pay(run)
	var paid: Array[int] = []
	var kinds: Array[SimEvent.Kind] = [SimEvent.Kind.GOLD_GAINED, SimEvent.Kind.XP_GAINED]
	for event: SimEvent in _of_kinds(run.drain_events(), kinds):
		paid.append(event.amount)
	return paid


func test_r2_deep_pay() -> void:
	for id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(id)
		assert_eq([area.deep_stage, area.deep_xp, area.deep_gold], DEEP[id], "%s's data" % id)
		assert_eq(area.validate(), PackedStringArray(), "%s is usable" % id)
		for stage: int in TIMES[id]:
			var times: Vector2 = TIMES[id][stage]
			var sim: Simulation = _strong_on(id, stage)
			_check_kill(sim, area.monsters[0], times)
			_check_kill(sim, area.monsters[0], times, true)
			if EncounterRoll.guardian_at(area, stage) != &"":
				_check_kill(sim, area.guardian, times)
	var drilled: Simulation = _strong_on(&"mossy_hollow", 30)
	drilled.upgrades.set_rank(&"drill_yard", 5)
	bench_others(drilled, 1)
	_check_kill(drilled, Content.area(&"mossy_hollow").monsters[0], TIMES[&"mossy_hollow"][30])
	_check_the_rest_as_before()
	_check_half_filled()


## Quests, caches and drops take no notice of the deep pay.
func _check_the_rest_as_before() -> void:
	# Mossy Hollow's stage 20 and Ember Deep's stage 5 are both of level 20, and Ember Deep has no
	# deep pay.
	var paid: Array[int] = _pay_beside_kills(&"mossy_hollow", 20)
	assert_eq(
		paid.size(), 10, "a chest's gold, a stone's XP to four, a cache's gold and XP to four"
	)
	assert_eq(paid, _pay_beside_kills(&"ember_deep", 5), "quests and caches pay by the level alone")
	# A guardian drops 6 on the first stage, and a quarter more on each stage after it.
	var king: Array[SimEvent] = _check_kill(
		_strong_on(&"mossy_hollow", 30), &"slime_king", TIMES[&"mossy_hollow"][30]
	)
	var drops: Array[SimEvent] = _of_kind(king, SimEvent.Kind.RESOURCE_GAINED)
	assert_eq(drops.size(), 1, "the Slime King drops glowcaps")
	assert_eq(drops[0].amount, 50, "as many as it did on stage 30")


## An area with some of its deep pay and not the rest is refused, each part missing by its name.
func _check_half_filled() -> void:
	var none: Dictionary[String, Variant] = {"deep_stage": 0, "deep_xp": 1.0, "deep_gold": 1.0}
	for field: String in none:
		var lacking: AreaDef = Content.area(&"mossy_hollow").duplicate() as AreaDef
		lacking.set(field, none[field])
		var problems: PackedStringArray = lacking.validate()
		assert_eq(problems.size(), 1, "without its %s: %s" % [field, problems])
		assert_string_contains("".join(problems), field)
		var alone: AreaDef = Content.area(&"ember_deep").duplicate() as AreaDef
		alone.set(field, Content.area(&"mossy_hollow").get(field))
		problems = alone.validate()
		assert_eq(problems.size(), 2, "with only its %s: %s" % [field, problems])
		for other: String in none:
			if other != field:
				assert_string_contains("".join(problems), other)
	var early: AreaDef = Content.area(&"mossy_hollow").duplicate() as AreaDef
	early.deep_stage = early.guardian_stage
	assert_eq(
		early.validate().size(),
		1,
		"all of it from the first guardian's stage: %s" % early.validate()
	)


# --- R3 ------------------------------------------------------------------------


func test_r3_the_first_stages() -> void:
	for id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(id)
		assert_eq(area.guardian_stage, 5, "%s's first guardian" % id)
		for stage: int in range(1, 6):
			var sim: Simulation = _strong_on(id, stage)
			for i: int in area.monsters.size():
				if area.monster_stages[i] <= stage:
					_check_kill(sim, area.monsters[i], Vector2.ONE)
			_check_kill(sim, area.monsters[0], Vector2.ONE, true)
		_check_kill(_strong_on(id, 5), area.guardian, Vector2.ONE)
