extends ColonyTest
## Spec 391: every party of one hero for each role, measured against the guardians. The command as a
## whole, `python tools/dev.py parties`, is tried in tools/tests/runs/test_parties.py.

## How many classes of one role the made-up list has; one of each other.
const OF_ONE_ROLE: int = 3
## The games whose guardian's room is looked at: the party comes into it from either side.
const SEEDS: int = 6
## The first ticks of a walk of a step or two into the guardian's room, with room to spare.
const WALKS_IN: int = 200
const FAR_FROM_FALLING: int = 1_000_000_000

## The classes a test put among the data's, taken out after it.
var _made_up: Array[StringName] = []


func after_each() -> void:
	for id: StringName in _made_up:
		_put_content(Content.Kind.HEROES, id, null)
	_made_up.clear()
	super()


# --- R1: every party ----------------------------------------------------------


func test_r1_every_party_of_one_of_each() -> void:
	assert_gt(_checked_parties(Content.hero_class_ids()), 0, "the game's classes make parties")

	var roles: Array = HeroClassDef.Role.values()
	var made_up: Array[StringName] = []
	for i: int in OF_ONE_ROLE:
		made_up.append(_make_class(roles[1] as HeroClassDef.Role))
	made_up.append(_make_class(roles[3] as HeroClassDef.Role))
	assert_eq(Party.of_each_role(made_up), [], "no party while a role has nobody")

	# In no order of roles: the first role's comes last.
	made_up.append(_make_class(roles[2] as HeroClassDef.Role))
	made_up.append(_make_class(roles[0] as HeroClassDef.Role))
	assert_eq(_checked_parties(made_up), OF_ONE_ROLE, "a party for each of the three")


func test_r1_a_fight_is_the_games() -> void:
	var area: AreaDef = Content.area(AreaTravel.first_area())
	var from_left: Dictionary[bool, bool] = {}
	for seed_value: int in range(1, SEEDS + 1):
		var sim: Simulation = winding_simulation(seed_value)
		before_guardian(sim, area.guardian_stage, 0.0, true)
		var met: bool = step_until(
			sim, func() -> bool: return sim.expedition.battle != null, WALKS_IN
		)
		assert_true(met, "setup: the guardian met, seed %d" % seed_value)
		var games: Battle = sim.expedition.battle
		assert_eq(games.tick, 0, "setup: before its first blow, seed %d" % seed_value)
		var fights := GuardianFights.new(area, sim.upgrades, SEEDS)
		var ours: Battle = fights.begin(seed_value, sim.party.heroes)
		assert_eq(_lined_up(ours), _lined_up(games), "who stands where, seed %d" % seed_value)
		from_left[games.heroes[0].x < games.monsters[0].x] = true
	assert_eq(from_left.size(), 2, "setup: rooms come into from the left and from the right")


func test_r1_a_fight_ends_at_the_games_limit() -> void:
	var area: AreaDef = Content.area(AreaTravel.first_area())
	var fights := GuardianFights.new(area, Upgrades.new(), 1)
	var heroes: Array[Hero] = PartyStand.party(Party.STARTING_CLASSES, 1, Upgrades.new())
	var endless: Battle = fights.begin(1, heroes)
	for fighter: Combatant in endless.fighters():
		fighter.max_health = FAR_FROM_FALLING
		fighter.health = FAR_FROM_FALLING
	GuardianFights.play(endless)
	assert_eq(endless.tick, ticks_in(Expedition.BATTLE_LIMIT_SECONDS), "it ends at the limit")
	assert_eq(endless.result(), Battle.Result.ONGOING, "and nobody has won it")


# --- R3: what a hero does -----------------------------------------------------


func test_r3_what_a_shield_took_is_its_makers() -> void:
	var battle: CountedBattle = _still_battle()
	var tank: Combatant = battle.heroes[0]
	var first: Combatant = battle.heroes[1]
	var second: Combatant = battle.heroes[2]
	var foe: Combatant = battle.monsters[0]

	_shield(battle, first, tank, 50)
	_shield(battle, second, tank, 20)
	battle.deal(foe, tank, 30, false, Battle.Via.STRIKE)
	assert_eq(battle.absorbed, {first.id: 30}, "a weaker shield laid over it takes nothing")

	_shield(battle, second, tank, 60)
	battle.deal(foe, tank, 75, false, Battle.Via.STRIKE)
	assert_eq(battle.absorbed, {first.id: 30, second.id: 60}, "a stronger one takes its place")
	assert_eq(battle.taken, {tank.id: 15}, "what got through is what the hero took")

	battle.heal(first, tank, 1000)
	assert_eq(battle.healed, {first.id: 15}, "the health given back, no more than was missing")
	battle.deal(first, foe, 40, false, Battle.Via.STRIKE)
	battle.deal(second, foe, 2, false, Battle.Via.STATUS)
	var expected: Dictionary = {foe.id: 15, first.id: 40, second.id: 2}
	assert_eq(battle.dealt, expected, "a blow is its fighter's, and so is a status's")
	assert_eq(battle.taken, {tank.id: 15, foe.id: 42}, "and the foe took both of theirs")


# --- R4: how a party stands ---------------------------------------------------


func test_r4_a_party_stands_as_the_game_has_it() -> void:
	for area_id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(area_id)
		assert_has(PartyStand.CAMP, area_id, "%s: its Camp's ranks are in the table" % area_id)
		var ranks: Dictionary = PartyStand.CAMP.get(area_id, {})
		for class_id: StringName in Content.hero_class_ids():
			_assert_stands(class_id, area.guardian_level, ranks, PartyStand.camp_at(area_id))
	# Past the talents, and with no Camp.
	for class_id: StringName in Content.hero_class_ids():
		_assert_stands(class_id, Hero.LEVEL_CAP, {}, Upgrades.new())


func test_r4_the_camps_ranks_are_ones_the_player_can_hold() -> void:
	assert_false(PartyStand.CAMP.is_empty(), "there is a table")
	for area_id: StringName in PartyStand.CAMP:
		var ranks: Dictionary = PartyStand.CAMP[area_id]
		var held: Upgrades = PartyStand.camp_at(area_id)
		for id: StringName in ranks:
			var what: String = "%s, %s" % [area_id, id]
			var rank: int = ranks[id]
			assert_eq(held.rank(id), rank, "%s: held at the table's rank" % what)
			var def: UpgradeDef = Content.upgrade(id)
			assert_has(
				[UpgradeDef.Stat.DAMAGE, UpgradeDef.Stat.HEALTH], def.stat, "%s: it fights" % what
			)
			if def.opened_by != &"":
				assert_lt(
					Content.area(def.opened_by).order,
					Content.area(area_id).order,
					"%s: opened by a guardian that fell before" % what
				)


func test_r4_all_four_are_at_one_level() -> void:
	var four: Array[Hero] = PartyStand.party(Party.STARTING_CLASSES, 30, Upgrades.new())
	assert_eq(four.map(func(hero: Hero) -> int: return hero.level), [30, 30, 30, 30])
	assert_eq(four.map(func(hero: Hero) -> int: return hero.id), [1, 2, 3, 4], "each its own id")
	assert_eq(
		four.map(func(hero: Hero) -> StringName: return hero.class_id),
		Party.STARTING_CLASSES as Array,
		"in the order given"
	)


# --- Helpers -------------------------------------------------------------------


## A class of [param role] put among the data's until the test ends; its id.
func _make_class(role: HeroClassDef.Role) -> StringName:
	var id := StringName("test_391_%d" % _made_up.size())
	_made_up.append(id)
	_put_content(Content.Kind.HEROES, id, make_hero_def(role, {"id": id}))
	return id


## Checks the parties of [param classes]: as many as the roles' counts multiplied, no two the same,
## each of one hero for each role in the roles' order. How many there are.
func _checked_parties(classes: Array[StringName]) -> int:
	var parties: Array[Array] = Party.of_each_role(classes)
	var expected: int = 1
	for role: int in HeroClassDef.Role.values():
		expected *= (
			classes
			. filter(func(id: StringName) -> bool: return Content.hero_class(id).role == role)
			. size()
		)
	assert_eq(parties.size(), expected, "as many as can be made of %s" % [classes])
	var seen: Dictionary[String, bool] = {}
	for party: Array in parties:
		seen[str(party)] = true
		assert_eq(
			party.map(func(id: StringName) -> int: return Content.hero_class(id).role),
			HeroClassDef.Role.values(),
			"%s: one of each role, front first" % [party]
		)
		for id: StringName in party:
			assert_has(classes, id, "%s: of the classes given" % [party])
	assert_eq(seen.size(), parties.size(), "each party once")
	return parties.size()


## Each fighter of [param battle] and where it stands.
func _lined_up(battle: Battle) -> Array[Array]:
	var rows: Array[Array] = []
	for c: Combatant in battle.fighters():
		rows.append([c.id, c.def_id, c.level, c.x, c.health, c.max_health, c.damage])
	return rows


## A hero of [param class_id] in the tool at [param level] under [param camp] is the one a game has
## there whose Camp holds [param ranks].
func _assert_stands(class_id: StringName, level: int, ranks: Dictionary, camp: Upgrades) -> void:
	var what: String = "%s at level %d with %s" % [class_id, level, ranks]
	var ours: Hero = PartyStand.hero(1, class_id, level, camp)
	var games: Hero = _as_played(class_id, level, ranks)
	assert_eq(ours.level, level, "%s: its level" % what)
	assert_eq(ours.max_health(), games.max_health(), "%s: its health" % what)
	assert_eq(ours.health, ours.max_health(), "%s: it stands whole" % what)
	assert_eq(ours.talents(), games.talents(), "%s: its talents, in the order taken" % what)
	var power: TrainingDef.Stat = TrainingDef.Stat.POWER
	assert_eq(ours.paragon.rank(power), games.paragon.rank(power), "%s: its Power" % what)
	assert_eq(ours.paragon.points(), 0, "%s: no point left over" % what)
	var fights: Combatant = ours.combatant()
	var plays: Combatant = games.combatant()
	assert_eq(fights.damage, plays.damage, "%s: its damage" % what)
	assert_eq(fights.heal_power, plays.heal_power, "%s: its healing" % what)
	assert_eq(_abilities_of(fights), _abilities_of(plays), "%s: its abilities" % what)


## A hero of [param class_id] as the measured player's game has it at [param level]: risen a level
## at a time, each point spent as it came, the Camp holding [param ranks].
func _as_played(class_id: StringName, level: int, ranks: Dictionary) -> Hero:
	var sim := Simulation.new(1)
	for id: StringName in ranks:
		sim.upgrades.set_rank(id, ranks[id] as int)
	var hero := Hero.new(1, Content.hero_class(class_id))
	hero.upgrades = sim.upgrades
	var alone: Array[Hero] = [hero]
	sim.party.heroes = alone
	for reached: int in range(2, level + 1):
		raise(hero, reached)
		TalentSpender.spend(sim)
		run_ticks(sim, 1)
	return hero


## What a fighter does beyond its strike: each ability and how many effects it has.
func _abilities_of(c: Combatant) -> Array[String]:
	var told: Array[String] = []
	for ability: AbilityDef in c.abilities:
		told.append("%s of %d" % [ability.id, ability.effects.size()])
	return told


## Three heroes and a monster who does nothing, all standing.
func _still_battle() -> CountedBattle:
	var heroes: Array[Combatant] = []
	for id: int in [1, 2, 3]:
		var def: HeroClassDef = make_hero_def(HeroClassDef.Role.values()[0] as HeroClassDef.Role)
		heroes.append(Combatant.from_hero(def, 1, id))
	var foe: MonsterDef = make_monster_def({"max_health": 1000})
	var foes: Array[Combatant] = [Combatant.from_monster(foe, 1, Expedition.FIRST_MONSTER_ID)]
	return CountedBattle.new(heroes, foes, 0.0, 12.0, true, SimRng.new(1))


## [param maker] lays a shield of [param points] on [param bearer].
func _shield(battle: Battle, maker: Combatant, bearer: Combatant, points: int) -> void:
	var effect := AbilityEffect.new()
	effect.does = AbilityEffect.Does.STATUS
	effect.status = AbilityEffect.Status.SHIELDED
	effect.seconds = 10.0
	effect.scale = AbilityEffect.Scale.RECEIVER_MAX_HEALTH
	effect.amount = float(points) / bearer.max_health
	BattleStatuses.apply(battle, maker, bearer, effect, &"")
