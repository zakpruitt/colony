extends ColonyTest
## Acceptance tests for specs/323-rules-that-hold-wherever-the-party-stands/spec.md, one per
## requirement.

const SEED: int = 7
const MOSSY: StringName = &"mossy_hollow"
const CLAYPITS: StringName = &"claypits"
const EMBER: StringName = &"ember_deep"
const TONIC: StringName = &"tonic"
## A party no monster of the first two areas slows.
const STRONG: int = 60


## Sends [param sim]'s party to [param stage] of [param area] and steps until it has arrived.
func _journey(sim: Simulation, area: StringName, stage: int) -> void:
	var run: Expedition = sim.expedition
	sim.set_destination(area, stage)
	step_until(sim, func() -> bool: return run.state == Expedition.State.JOURNEYING, 3000)
	step_until(sim, func() -> bool: return run.state != Expedition.State.JOURNEYING, 200)
	assert_eq(run.place, area, "setup: arrived")


# --- R1 ------------------------------------------------------------------------


## Every price and pay in gold of [param sim]: each trade's two sides, then each place's request.
static func _gold_told(sim: Simulation) -> Array[int]:
	var told: Array[int] = []
	for id: StringName in Content.trade_ids():
		var def: TradeDef = Content.trade(id)
		if def.wants == TradeDef.GOLD:
			told.append(sim.trader.wants_of(id))
		if def.gives == TradeDef.GOLD:
			told.append(sim.trader.gives_of(id))
	for place: int in Requests.PLACES:
		told.append(sim.requests.gold_at(place))
	return told


## What [method _gold_told] says when a kill is worth one of level [param level].
static func _gold_at_level(sim: Simulation, level: int) -> Array[int]:
	var each: float = QuestDef.kill_value(level).x
	var grown: float = sim.upgrades.multiplier(UpgradeDef.Stat.GOLD)
	var told: Array[int] = []
	for id: StringName in Content.trade_ids():
		var def: TradeDef = Content.trade(id)
		if def.wants == TradeDef.GOLD:
			told.append(roundi(def.wants_count * each * grown))
		if def.gives == TradeDef.GOLD:
			told.append(roundi(def.gives_count * each * grown))
	for place: int in Requests.PLACES:
		var asked: RequestDef = Content.request(sim.requests.request_at(place))
		var mastered: float = sim.expedition.mastery.bonus(sim.requests.area_at(place))
		told.append(roundi(roundi(asked.gold_kills * each) * (grown * mastered)))
	return told


func test_r1_gold_is_worth_the_same_wherever_the_party_stands() -> void:
	var sim := Simulation.new(SEED)
	var run: Expedition = sim.expedition
	sim.set_auto_push(false)
	raise_party(sim, STRONG)
	sim.upgrades.set_rank(&"fat_purse", 4)
	run.mastery.restore(CLAYPITS, AreaMastery.KILLS * 9)
	var areas: Array[StringName] = [MOSSY, CLAYPITS, MOSSY]
	for place: int in Requests.PLACES:
		sim.requests.restore(place, Content.request_ids()[place], areas[place], 0, 0)
	run.last_stable_depth = 3
	run.deepest_depth = 6
	var mossy: AreaDef = Content.area(MOSSY)
	assert_eq(_gold_told(sim), _gold_at_level(sim, mossy.level_at(3)), "one area: its safe stage")
	run.travel.open[CLAYPITS] = true
	run.travel.open[EMBER] = true
	var ember: AreaDef = Content.area(EMBER)
	var one_price: Array[int] = _gold_at_level(sim, ember.level_at(1))
	assert_eq(_gold_told(sim), one_price, "an area open and never been in: its stage 1")
	run.depth = 2
	assert_eq(_gold_told(sim), one_price, "on another stage")
	run.depth = 6
	assert_eq(_gold_told(sim), one_price, "past the safe stage")
	run.depth = 1
	sim.set_destination(EMBER, 1)
	step_until(sim, func() -> bool: return run.state == Expedition.State.JOURNEYING, 3000)
	assert_eq(_gold_told(sim), one_price, "on the way")
	_journey(sim, EMBER, 1)
	assert_eq(_gold_told(sim), one_price, "in the other area")
	run.last_stable_depth = 4
	var deeper: Array[int] = _gold_at_level(sim, ember.level_at(4))
	assert_eq(_gold_told(sim), deeper, "a deeper safe stage")
	for i: int in deeper.size():
		assert_gt(deeper[i], one_price[i], "raises each")
	_journey(sim, MOSSY, 1)
	assert_eq(_gold_told(sim), deeper, "and is kept by going back")
	# The best is neither the last area nor the last one opened.
	var stage: int = 1
	while mossy.level_at(stage) <= ember.level_at(4):
		stage += 1
	run.last_stable_depth = stage
	var first_best: Array[int] = _gold_at_level(sim, mossy.level_at(stage))
	assert_gt(first_best[0], deeper[0], "setup: the first area is worth the most now")
	assert_eq(_gold_told(sim), first_best, "the first area's safe stage")


func test_r1_a_kills_worth_follows_what_it_is_worked_out_from() -> void:
	var sim := Simulation.new(SEED)
	var run: Expedition = sim.expedition
	var untouched: int = sim.state_hash()
	var mossy: AreaDef = Content.area(MOSSY)
	assert_eq(run.travel.kill_gold(), QuestDef.kill_value(mossy.level_at(1)).x, "a new game")
	assert_eq(sim.state_hash(), untouched, "asking for it is no state")
	run.last_stable_depth = 6
	run.deepest_depth = 6
	var deeper: float = QuestDef.kill_value(mossy.level_at(6)).x
	assert_eq(run.travel.kill_gold(), deeper, "a new safe stage")
	var saved: Dictionary = _through_json(sim.to_save())
	var loaded: Simulation = Simulation.from_save(saved)
	assert_eq(loaded.expedition.travel.kill_gold(), deeper, "a load")
	loaded.expedition.travel.open[EMBER] = true
	var ember: float = QuestDef.kill_value(Content.area(EMBER).level_at(1)).x
	assert_gt(ember, deeper, "setup: Ember Deep is worth more")
	assert_eq(loaded.expedition.travel.kill_gold(), ember, "an area opened")
	loaded.expedition.travel.stages[EMBER] = Vector2i(3, 3)
	var held: float = QuestDef.kill_value(Content.area(EMBER).level_at(3)).x
	assert_eq(loaded.expedition.travel.kill_gold(), held, "a safe stage of an area elsewhere")


# --- R3 ------------------------------------------------------------------------


## A party beaten on stage 4, whose last safe stage is 2, heading for stage 5: down.
static func _down() -> Simulation:
	var sim := Simulation.new(SEED)
	var run: Expedition = sim.expedition
	run.depth = 4
	run.deepest_depth = 4
	run.last_stable_depth = 2
	run.target_depth = 5
	sim.step()
	for hero: Hero in sim.party.heroes:
		hero.health = 0
	sim.step()
	return sim


func test_r3_a_save_made_while_down_remembers_the_defeat() -> void:
	# The target asked for while down (0 for none), and the one the party goes on with.
	for asked: Vector2i in [Vector2i(0, 2), Vector2i(3, 3)]:
		var open: Simulation = _down()
		assert_eq(open.expedition.state, Expedition.State.REVIVING, "setup: down")
		assert_eq(open.expedition.target_depth, 5, "setup: still heading at what beat it")
		if asked.x > 0:
			open.set_target_depth(asked.x)
		var loaded: Simulation = Simulation.from_save(_through_json(open.to_save()))
		var up: Callable = func() -> bool: return open.expedition.state != Expedition.State.REVIVING
		step_until(open, up, 100)
		assert_eq(open.expedition.target_depth, asked.y, "left open")
		assert_eq(loaded.expedition.target_depth, asked.y, "loaded: the same target")
		assert_eq(loaded.expedition.depth, open.expedition.depth, "on the same stage")


# --- R4 ------------------------------------------------------------------------


## Pours [param id] twice in [param sim], its heroes full, hurt, nearly down and fallen, and
## asserts that the second pour moves no health; [param what] says where.
func _pour_over(sim: Simulation, id: StringName, what: String) -> void:
	var draughts: Draughts = sim.draughts
	sim.works.restore_material(TONIC, 1000)
	draughts.pour(id)
	draughts.apply(sim.tick)
	var fight: Battle = sim.expedition.battle
	for rank: int in sim.party.heroes.size():
		var hero: Hero = sim.party.heroes[rank]
		hero.health = [hero.max_health(), hero.max_health() / 2, 1, 0][rank]
		if fight != null:
			fight.combatant(hero.id).health = hero.health
	var before: Array = _healths(sim)
	var held: int = sim.works.material(TONIC)
	draughts.pour(id)
	var events: Array[SimEvent] = draughts.apply(sim.tick + 1)
	assert_eq(_healths(sim), before, "%s %s: every health as it was" % [id, what])
	assert_eq(events.size(), 1, "it is poured")
	assert_eq(events[0].kind, SimEvent.Kind.DRAUGHT_POURED)
	assert_eq(draughts.ticks_left(), Content.draught(id).ticks(), "whole again")
	assert_eq(sim.works.material(TONIC), held - Content.draught(id).price, "and paid")


## Every hero's health and maximum, and its fighter's mid-battle.
static func _healths(sim: Simulation) -> Array:
	var all: Array = []
	for hero: Hero in sim.party.heroes:
		all.append([hero.health, hero.max_health()])
		if sim.expedition.battle != null:
			var fighter: Combatant = sim.expedition.battle.combatant(hero.id)
			all.append([fighter.health, fighter.max_health])
	return all


func test_r4_a_draught_poured_over_itself_does_not_heal() -> void:
	assert_gte(Content.draught_ids().size(), 4, "the four draughts")
	for id: StringName in Content.draught_ids():
		var sim := Simulation.new(SEED)
		raise_party(sim, 20)
		_pour_over(sim, id, "at rest")
		sim = Simulation.new(SEED)
		raise_party(sim, 20)
		step_until(sim, func() -> bool: return sim.expedition.battle != null, 3000)
		_pour_over(sim, id, "mid-fight")
