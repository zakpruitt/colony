extends AbilityKitFixture
## Spec 383: a point of Quickness is 3% more strikes; haste and slow are what they say, whatever the
## fighter's own wait; and what a hero gains in a fight counts in it.

const HERO: int = 1
const FOE: int = 11
## Ticks a pace is counted over, and how far from the one promised it may be.
const COUNTED: int = 4000
const NEAR: float = 0.01
const POINTS: Array[int] = [1, 5, 10, 30, 76]
const ENDLESS: int = 100_000_000
const PLENTY: int = 1_000_000

# --- Helpers -------------------------------------------------------------------


## The ticks fighter [param id] begins its strikes on in [param battle], over [constant COUNTED].
func _strikes(battle: Battle, id: int) -> Array[int]:
	return _ticks_of(_of_kind(run_battle(battle, COUNTED), SimEvent.Kind.ATTACK_STARTED, id))


## The mean ticks from one of [param struck] to the next.
func _apart(struck: Array[int]) -> float:
	return (struck[-1] - struck[0]) / float(struck.size() - 1)


## [param fighter] alone, with no ability, against a foe that stands still and cannot fall.
func _striking(fighter: Combatant) -> Battle:
	fighter.abilities = []
	return _battle([fighter], [_dummy(FOE, {"max_health": ENDLESS, "attack_range": 1.0})])


## The ticks from strike to strike the data of [param windup] and [param interval] seconds gives.
static func _data_ticks(windup: float, interval: float) -> int:
	return Combatant.seconds_to_ticks(windup) + Combatant.seconds_to_ticks(interval)


## A party of level 40 in a fight that nobody falls in.
func _endless_fight() -> Simulation:
	var sim := Simulation.new(SEED)
	set_party_level(sim, 40)
	var fighting: Callable = func() -> bool: return sim.expedition.battle != null
	assert_true(step_until(sim, fighting, 3000), "setup: a fight")
	for monster: Combatant in sim.expedition.battle.monsters:
		monster.max_health = ENDLESS
		monster.health = ENDLESS
		monster.damage = 1
		monster.abilities = []
	return sim


## Every hero of [param sim] fights with the numbers it would enter a fight with now.
func _assert_up_to_date(sim: Simulation, what: String) -> void:
	for hero: Hero in sim.party.heroes:
		var fighter: Combatant = sim.expedition.battle.combatant(hero.id)
		var now: Combatant = hero.combatant()
		var who: String = "%s: the %s's " % [what, hero.class_id]
		assert_eq(fighter.level, now.level, who + "level")
		assert_eq(fighter.damage, now.damage, who + "damage")
		assert_eq(fighter.heal_power, now.heal_power, who + "healing")
		assert_eq(fighter.max_health, now.max_health, who + "most health")
		assert_eq(fighter.plain_strike_ticks(), now.plain_strike_ticks(), who + "speed")


# --- R1 ------------------------------------------------------------------------


func test_r1_a_point_is_three_percent() -> void:
	var party: Party = Simulation.new(SEED).party
	for class_id: StringName in Content.hero_class_ids():
		var hero: Hero = stand_in(party, class_id, 0)
		set_level(hero, Hero.LEVEL_CAP)
		var def: HeroClassDef = hero.def()
		var plain: int = _data_ticks(def.windup, def.attack_interval)
		for points: int in POINTS:
			hero.paragon.set_rank(TrainingDef.Stat.QUICKNESS, points)
			var struck: Array[int] = _strikes(_striking(hero.combatant()), hero.id)
			var faster: float = plain / _apart(struck)
			var said: float = 1.0 + 0.03 * points
			assert_almost_eq(faster / said, 1.0, NEAR, "%s, %d points" % [class_id, points])


# --- R2 ------------------------------------------------------------------------


func test_r2_haste_and_slow_are_what_they_say() -> void:
	var amounts: Dictionary[String, float] = {"HASTED": 0.5, "SLOWED": 1.4}
	for kind: String in amounts:
		for wait: int in [5, 7, 11, 16]:
			var on: Array = [_st(kind, NEVER, amounts[kind], "SELF")]
			var fighter: Combatant = _hero(HERO, {"attack_interval": wait / 10.0})
			var battle: Battle = _striking(fighter)
			_give(fighter, [_passive(&"always", "FIGHT_STARTS", on)])
			battle = _battle([fighter], [_dummy(FOE, {"max_health": ENDLESS})])
			var waited: float = _apart(_strikes(battle, HERO)) - fighter.windup_ticks
			var said: float = wait * amounts[kind]
			assert_almost_eq(waited / said, 1.0, NEAR, "%s, a wait of %d ticks" % [kind, wait])


func test_r2_nothing_else_moves_a_strike() -> void:
	for class_id: StringName in Content.hero_class_ids():
		var def: HeroClassDef = Content.hero_class(class_id)
		var struck: Array[int] = _strikes(_striking(Combatant.from_hero(def, 1, HERO)), HERO)
		_check_steady(struck, _data_ticks(def.windup, def.attack_interval), class_id)
	for id: StringName in Content.monster_ids():
		var def: MonsterDef = Content.monster(id)
		var monster: Combatant = Combatant.from_monster(def, def.base_level, FOE)
		monster.abilities = []
		var hero: Combatant = _hero(HERO, STILL.merged({"max_health": ENDLESS}))
		var struck: Array[int] = _strikes(_battle([hero], [monster]), FOE)
		_check_steady(struck, _data_ticks(def.windup, def.attack_interval), id)


func _check_steady(struck: Array[int], ticks: int, who: StringName) -> void:
	assert_gt(struck.size(), 20, "%s strikes" % who)
	for i: int in range(1, struck.size()):
		if struck[i] - struck[i - 1] != ticks:
			fail_test("%s: %d ticks, not %d" % [who, struck[i] - struck[i - 1], ticks])
			return


# --- R3 ------------------------------------------------------------------------


func test_r3_each_gain_counts_at_once() -> void:
	var sim: Simulation = _endless_fight()
	sim.party.gold = PLENTY
	for id: StringName in Content.resource_ids():
		sim.party.set_resource(id, PLENTY)
	sim.works.restore_material(&"tonic", PLENTY)
	var gains: Dictionary[String, Callable] = {
		"Sharp Blades": func() -> void: sim.camp.buy_upgrade(&"sharp_blades"),
		"Stout Armor": func() -> void: sim.camp.buy_upgrade(&"stout_armor"),
		"a keen draught": func() -> void: sim.draughts.pour(&"keen_draught"),
		"a stout draught": func() -> void: sim.draughts.pour(&"stout_draught"),
	}
	for stat: String in TrainingDef.Stat:
		var into: TrainingDef.Stat = TrainingDef.Stat[stat]
		gains[stat] = func() -> void:
			for hero: Hero in sim.party.heroes:
				sim.training.spend_paragon(hero.id, into, 4)
	gains["a level"] = func() -> void:
		for hero: Hero in sim.party.heroes:
			hero.xp = Hero.xp_for_level(hero.level + 1) - 1
		sim.expedition.battle.monsters[0].health = 1
	var battle: Battle = sim.expedition.battle
	for what: String in gains:
		var before: Array[int] = _worth(sim)
		gains[what].call()
		if what == "a level":
			run_ticks(sim, 60)
		else:
			sim.step()
		assert_eq(sim.expedition.battle, battle, "%s: the same fight" % what)
		assert_ne(_worth(sim), before, "%s changes the heroes" % what)
		_assert_up_to_date(sim, what)


## What the heroes are worth by the party's own count: damage, healing, most health and speed.
func _worth(sim: Simulation) -> Array[int]:
	var found: Array[int] = []
	for hero: Hero in sim.party.heroes:
		var now: Combatant = hero.combatant()
		var speed: int = roundi(now.plain_strike_ticks() * 100.0)
		found.append_array([now.damage, now.heal_power, now.max_health, speed])
	return found


func test_r3_a_draught_takes_back_what_it_gave() -> void:
	for id: StringName in [&"keen_draught", &"stout_draught"]:
		var sim: Simulation = _endless_fight()
		var battle: Battle = sim.expedition.battle
		var before: Array[int] = _worth(sim)
		sim.works.restore_material(&"tonic", PLENTY)
		sim.draughts.pour(id)
		sim.step()
		assert_ne(_worth(sim), before, "%s changes the heroes" % id)
		sim.draughts._ticks_left = 1
		sim.step()
		assert_eq(sim.draughts.running(), &"", "%s: spent" % id)
		assert_eq(sim.expedition.battle, battle, "%s: the same fight" % id)
		assert_eq(_worth(sim), before, "%s: as they were" % id)
		_assert_up_to_date(sim, "%s spent" % id)
		for hero: Hero in sim.party.heroes:
			var fighter: Combatant = battle.combatant(hero.id)
			assert_lte(fighter.health, fighter.max_health, "%s: held to the most" % id)


func test_r3_what_heals_is_as_it_was() -> void:
	var sim: Simulation = _endless_fight()
	sim.party.gold = PLENTY
	sim.works.restore_material(&"tonic", PLENTY)
	for monster: Combatant in sim.expedition.battle.monsters:
		monster.ready_tick = PLENTY
		monster.state = Combatant.State.IDLE
	var knight: Hero = sim.party.heroes[0]
	var fighter: Combatant = sim.expedition.battle.combatant(knight.id)
	for hero: Hero in sim.party.heroes:
		sim.expedition.battle.combatant(hero.id).abilities = []
	fighter.health = fighter.max_health - 50
	var steps: Array[Array] = [
		["Stout Armor", func() -> void: sim.camp.buy_upgrade(&"stout_armor"), true],
		["a stout draught", func() -> void: sim.draughts.pour(&"stout_draught"), true],
		[
			"Toughness",
			func() -> void: sim.training.spend_paragon(knight.id, TrainingDef.Stat.TOUGHNESS, 4),
			false
		],
	]
	for step: Array in steps:
		var health: int = fighter.health
		var most: int = fighter.max_health
		(step[1] as Callable).call()
		sim.step()
		var gained: int = fighter.max_health - most
		assert_gt(gained, 0, "%s: more health to have" % step[0])
		var healed: int = gained if step[2] else 0
		assert_eq(fighter.health - health, healed, "%s: healed by" % step[0])


# --- R4 ------------------------------------------------------------------------


func test_r4_a_point_shows() -> void:
	var sim := Simulation.new(SEED)
	var hero: Hero = sim.party.heroes[0]
	var tab := HeroStatsTab.new(sim, hero.id, 300.0)
	add_child_autofree(tab)
	var said: Array[String] = []
	for points: int in 3:
		hero.paragon.set_rank(TrainingDef.Stat.QUICKNESS, points)
		tab.refresh()
		said.append(tab.value_labels[&"stat_attack_speed"].text)
	assert_eq(said, ["0.94/s", "0.97/s", "0.99/s"] as Array[String], "none, one and two points")
