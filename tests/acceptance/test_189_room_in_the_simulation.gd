extends "res://tests/colony_test.gd"
## Acceptance tests for specs/189-room-in-the-simulation/spec.md (R6 is shown by the caps' test
## in tools/tests/, R7 by the timings in the pull request, R8 is read).

const SEED: int = 7
## R1's run: 20 game minutes, its hash taken every 600 ticks.
const RUN_TICKS: int = 12_000
const HASH_EVERY: int = 600
## The level R1's heroes start at: every talent point earned, and six paragon points.
const RUN_LEVEL: int = 30
## Ticks before which a hand buy, a node and a paragon point are asked together, with gold for more
## than one upgrade and auto-buy on for the one tick of buying that follows: the step after each
## buys, trains and auto-buys in that order.
const TOGETHER: Array[int] = [6009, 9009]
## R1's run as it was recorded on dev before the change: the state hash every 600 ticks, how many
## events, and an md5 of their kinds, ticks, sources and amounts in order and of the save (its
## keys sorted).
const HASHES: Array[int] = [
	545924122,
	909799491,
	1862071009,
	2955774546,
	1226340762,
	2193137285,
	4117691891,
	3983301629,
	2111655571,
	4066944775,
	4271306193,
	775252356,
	3558055497,
	1962085151,
	2602637291,
	4154322856,
	2901033003,
	3916819970,
	3219589375,
	561136643,
]
const EVENT_COUNT: int = 3742
const EVENTS_MD5: String = "2ba0854741a9ca8bd38437a27f6d25e2"
const SAVE_MD5: String = "0e7b8ab3d8f2483e77115d90defa111a"


## R1's commands, given on fixed ticks or on the first tick after one that finds the party in or
## out of a fight.
func _command(sim: Simulation, t: int, done: Dictionary[String, bool]) -> void:
	var fighting: bool = sim.expedition.battle != null
	var first: Hero = sim.party.heroes[0]
	var second: Hero = sim.party.heroes[1]
	if t == 100 or t == 8000:
		sim.camp.buy_upgrade(Content.upgrade_ids()[0])
		sim.camp.buy_upgrade(Content.upgrade_ids()[0])
		sim.camp.buy_upgrade(&"no_such_upgrade")
	if t == 300 or t == 5000:
		for hero: Hero in sim.party.heroes:
			sim.training.take_talent(hero.id, AbilityTree.open(hero.def(), hero.talents())[0])
	if t == 600:
		sim.camp.set_auto_buy(true)
	if t == 3000:
		sim.camp.set_auto_buy(false)
	if t + 9 in TOGETHER or t - 1 in TOGETHER:
		sim.camp.set_auto_buy(t + 9 in TOGETHER)
	if t in TOGETHER:
		sim.party.gold += 2_000_000
		sim.camp.buy_upgrade(sim.upgrades.cheapest_affordable(sim.party))
		sim.training.take_talent(second.id, AbilityTree.open(second.def(), second.talents())[0])
		sim.training.spend_paragon(second.id, TrainingDef.Stat.POWER)
	if t > 1000 and fighting and not done.has("paragon in"):
		done["paragon in"] = true
		sim.training.spend_paragon(first.id, TrainingDef.Stat.POWER)
		sim.training.spend_paragon(second.id, TrainingDef.Stat.TOUGHNESS)
	if t > 2000 and not fighting and not done.has("paragon out"):
		done["paragon out"] = true
		sim.training.spend_paragon(first.id, TrainingDef.Stat.QUICKNESS)
	if t > 4000 and fighting and not done.has("reset in"):
		done["reset in"] = true
		sim.training.reset_talents(second.id)
	if t > 4000 and not fighting and not done.has("reset out"):
		done["reset out"] = true
		sim.training.reset_talents(first.id)
		sim.training.take_talent(first.id, AbilityTree.open(first.def(), first.talents())[0])


func test_r1_a_run_with_every_command_is_as_recorded() -> void:
	var sim: Simulation = winding_simulation(SEED)
	raise_party(sim, RUN_LEVEL)
	sim.party.gold = 20_000
	var done: Dictionary[String, bool] = {}
	var hashes: Array[int] = []
	var told: PackedStringArray = []
	var counts: Dictionary[int, int] = {}
	var steps: Array[SimEvent.Kind] = [
		SimEvent.Kind.UPGRADE_BOUGHT,
		SimEvent.Kind.TALENT_TAKEN,
		SimEvent.Kind.PARAGON_SPENT,
		SimEvent.Kind.UPGRADE_BOUGHT,
	]
	for t: int in RUN_TICKS:
		_command(sim, t, done)
		sim.step()
		var events: Array[SimEvent] = sim.drain_events()
		if t in TOGETHER:
			var first_four: Array[SimEvent.Kind] = _kinds_in_order(events.slice(0, 4))
			assert_eq(first_four, steps, "tick %d: camp, training, then auto-buy" % sim.tick)
		for event: SimEvent in events:
			told.append("%d:%d:%d:%d" % [event.kind, event.tick, event.source_id, event.amount])
			counts[event.kind] = counts.get(event.kind, 0) + 1
		if sim.tick % HASH_EVERY == 0:
			hashes.append(sim.state_hash())
	assert_eq(done.size(), 4, "every command was given")
	var bought: int = counts.get(SimEvent.Kind.UPGRADE_BOUGHT, 0)
	var spent: int = counts.get(SimEvent.Kind.PARAGON_SPENT, 0)
	var resets: int = counts.get(SimEvent.Kind.TALENTS_RESET, 0)
	var taken: int = counts.get(SimEvent.Kind.TALENT_TAKEN, 0)
	assert_gt(bought, 4, "upgrades bought, by hand and by auto-buy")
	assert_eq(spent, 5, "five paragon points spent")
	assert_eq(resets, 1, "one fresh start, out of a fight")
	assert_eq(taken, 11, "nodes taken")
	var events_md5: String = "\n".join(told).md5_text()
	var save_md5: String = JSON.stringify(sim.to_save(), "", true).md5_text()
	assert_eq(hashes, HASHES, "the state hash every 600 ticks")
	assert_eq(told.size(), EVENT_COUNT, "as many events")
	assert_eq(events_md5, EVENTS_MD5, "the same events in the same order")
	assert_eq(save_md5, SAVE_MD5, "the same save")


## True if [param object] declares none of [param names].
func _has_none(object: Object, names: Array[StringName]) -> bool:
	for method: StringName in names:
		if object.has_method(method):
			return false
	return true


## The kinds of [param events], in order.
static func _kinds_in_order(events: Array[SimEvent]) -> Array[SimEvent.Kind]:
	var kinds: Array[SimEvent.Kind] = []
	for event: SimEvent in events:
		kinds.append(event.kind)
	return kinds


## Puts status [param kind] on [param c] for a long while.
static func _lay_status(c: Combatant, kind: AbilityEffect.Status) -> void:
	c.statuses[kind] = CombatStatus.new(kind, c.id, &"probe", 1.0, 0, 1000)


func test_r2_the_camp_buys() -> void:
	var sim: Simulation = winding_simulation(SEED)
	var camp: Camp = sim.camp
	var first: StringName = Content.upgrade_ids()[0]
	sim.party.gold = sim.upgrades.cost(first)
	camp.buy_upgrade(first)
	assert_eq(sim.upgrades.rank(first), 0, "not before the step")
	sim.step()
	var bought: Array[SimEvent] = sim.drain_events()
	assert_eq(sim.upgrades.rank(first), 1, "bought on the next step")
	assert_eq(_kinds_in_order(bought).count(SimEvent.Kind.UPGRADE_BOUGHT), 1, "and told")
	assert_eq(sim.party.gold, 0, "for its price")
	camp.buy_upgrade(first)
	sim.step()
	assert_eq(sim.upgrades.rank(first), 1, "one the party cannot pay for is not bought")

	sim.party.gold = 1_000_000
	camp.set_auto_buy(true)
	assert_false(camp.auto_buy, "auto-buy is not on before the step")
	var events: Array[SimEvent] = run_ticks(sim, ticks_in(5.0))
	assert_true(camp.auto_buy, "on after it")
	var ticks: Array[int] = []
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.UPGRADE_BOUGHT:
			ticks.append(event.tick)
	assert_eq(ticks.size(), 5, "one a second for five seconds")
	for i: int in range(1, ticks.size()):
		assert_eq(ticks[i] - ticks[i - 1], ticks_in(Camp.AUTO_BUY_SECONDS), "a second apart")
	var moved: Array[StringName] = [&"buy_upgrade", &"set_auto_buy", &"has_gathered"]
	assert_true(_has_none(sim, moved), "Simulation no longer declares the camp's commands")
	assert_false(&"auto_buy" in sim, "nor auto_buy")


func test_r3_training_applies_on_the_step() -> void:
	var sim: Simulation = winding_simulation(SEED)
	raise_party(sim, RUN_LEVEL)
	sim.party.gold = 1_000_000
	var training: Training = sim.training
	var hero: Hero = sim.party.heroes[0]
	var node: StringName = AbilityTree.open(hero.def(), hero.talents())[0]
	var points: int = hero.paragon.points()
	training.take_talent(hero.id, node)
	training.spend_paragon(hero.id, TrainingDef.Stat.POWER)
	training.reset_talents(hero.id)
	assert_eq(hero.talents().size(), 0, "nothing before the step")
	sim.step()
	var told: Array[SimEvent.Kind] = _kinds_in_order(sim.drain_events())
	var asked: Array[SimEvent.Kind] = [
		SimEvent.Kind.TALENT_TAKEN, SimEvent.Kind.PARAGON_SPENT, SimEvent.Kind.TALENTS_RESET
	]
	assert_eq(told.filter(func(kind: int) -> bool: return kind in asked), asked, "in that order")
	assert_eq(hero.talents().size(), 0, "the node taken, then given back")
	assert_eq(hero.paragon.points(), points - 1, "a paragon point spent")
	assert_eq(sim.party.gold, 1_000_000 - Training.reset_price(hero), "the fresh start paid for")
	var queue: Array = training.get(&"_asked")
	assert_true(queue.is_typed(), "the queue is of typed values")

	training.take_talent(hero.id, node)
	assert_true(step_until(sim, func() -> bool: return sim.expedition.battle != null, 20_000))
	training.reset_talents(hero.id)
	sim.step()
	assert_false(
		SimEvent.Kind.TALENTS_RESET in _kinds_in_order(sim.drain_events()), "not in a fight"
	)
	assert_eq(hero.talents(), [node] as Array[StringName], "the node kept")
	var moved: Array[StringName] = [&"take_talent", &"spend_paragon", &"reset_talents"]
	assert_true(_has_none(sim, moved), "Simulation no longer declares the training commands")
	assert_false(sim.has_method(&"reset_price"), "nor the price")


func test_r4_areas_answer_for_themselves() -> void:
	var sim: Simulation = winding_simulation(SEED)
	var run: Expedition = sim.expedition
	var travel: AreaTravel = run.travel
	assert_false(travel.is_open(&"claypits"), "a closed area")
	assert_true(travel.is_open(&"mossy_hollow"), "the first is open")
	run.last_stable_depth = 3
	run.deepest_depth = 4
	assert_eq(travel.progress_of(&"mossy_hollow"), Vector2i(3, 4), "the one the party is in")
	travel.open_after(&"mossy_hollow")
	assert_true(travel.is_open(&"claypits"), "opened")
	assert_eq(travel.progress_of(&"claypits"), Vector2i(1, 0), "an open area never entered")
	for id: StringName in [&"mossy_hollow", &"claypits"]:
		assert_eq(travel.progress_of(id), travel.progress(run, id), "as progress() answers")
	assert_false(travel.is_beaten(&"mossy_hollow"), "a guardian not beaten")
	travel.guardians_beaten[&"mossy_hollow"] = true
	assert_true(travel.is_beaten(&"mossy_hollow"), "one beaten")
	assert_false(travel.is_beaten(&"claypits"), "and only that one")
	var moved: Array[StringName] = [&"is_area_open", &"area_progress", &"is_guardian_beaten"]
	assert_true(_has_none(sim, moved), "Simulation no longer declares them")


func test_r5_paragon_and_aim() -> void:
	var hero := Hero.new(1, Content.hero_class(&"knight"))
	raise(hero, RUN_LEVEL)
	var paragon: Paragon = hero.paragon
	var points: int = paragon.points()
	assert_gt(points, 0, "(points to spend)")
	assert_true(paragon.spend(TrainingDef.Stat.POWER), "a point spent")
	assert_eq(paragon.rank(TrainingDef.Stat.POWER), 1, "raises the rank")
	var per_rank: float = TalentRules.stat_def(TrainingDef.Stat.POWER).per_rank
	assert_almost_eq(paragon.multiplier(TrainingDef.Stat.POWER), 1.0 + per_rank, 0.0001)
	assert_eq(paragon.points(), points - 1, "and lowers the points")
	paragon.set_rank(TrainingDef.Stat.TOUGHNESS, points - 1)
	assert_eq(paragon.points(), 0, "none left")
	assert_false(paragon.spend(TrainingDef.Stat.QUICKNESS), "with none, nothing is spent")
	assert_eq(paragon.rank(TrainingDef.Stat.QUICKNESS), 0, "nothing changes")
	assert_eq(paragon.multiplier(TrainingDef.Stat.QUICKNESS), 1.0, "nor its factor")
	var gone: Array[StringName] = [&"paragon_points", &"paragon_rank", &"spend_paragon"]
	gone.append_array([&"set_paragon_rank", &"paragon_multiplier"] as Array[StringName])
	assert_true(_has_none(hero, gone), "Hero no longer declares them")

	var knight: Combatant = Combatant.from_hero(Content.hero_class(&"knight"), 10, 1)
	var near: Combatant = Combatant.from_monster(Content.monster(&"slime"), 1, 100)
	var taunting: Combatant = Combatant.from_monster(Content.monster(&"slime"), 1, 101)
	var heroes: Array[Combatant] = [knight]
	var monsters: Array[Combatant] = [near, taunting]
	var battle := Battle.new(heroes, monsters, 0.0, 14.0, true, SimRng.new(SEED))
	var aim: BattleAim = battle.aim
	knight.x = 0.0
	knight.attack_range = 2.0
	near.x = 1.0
	taunting.x = 1.5
	assert_true(is_same(aim.allies_of(knight), battle.heroes), "the battle's own list")
	assert_eq(aim.nearest_enemy(knight), near, "the nearest")
	_lay_status(taunting, AbilityEffect.Status.TAUNTING)
	assert_eq(aim.nearest_enemy(knight), taunting, "a taunting enemy in reach")
	taunting.x = 6.0
	assert_eq(aim.nearest_enemy(knight), near, "not one out of reach")
	_lay_status(near, AbilityEffect.Status.UNTOUCHABLE)
	assert_true(aim.untouchable(knight, near), "untouchable")
	assert_eq(aim.best_enemy(knight, AbilityDef.Aim.NEAREST_ENEMY), taunting, "passed over")
	_lay_status(taunting, AbilityEffect.Status.UNTOUCHABLE)
	assert_eq(aim.best_enemy(knight, AbilityDef.Aim.NEAREST_ENEMY), near, "unless all are")
	knight.health = 1
	assert_eq(aim.hurt_ally(knight), knight, "a hurt ally")
	var asked: Array[StringName] = [&"allies_of", &"enemies_of", &"untouchable", &"hurt_ally"]
	asked.append_array([&"nearest_enemy", &"best_enemy"] as Array[StringName])
	assert_true(_has_none(battle, asked), "Battle no longer declares them")
