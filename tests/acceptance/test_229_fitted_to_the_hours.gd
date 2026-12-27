extends ColonyTest
## Acceptance tests for specs/229-fitted-to-the-hours/spec.md: R3's rules read from the data and
## R5's old save. R1's flags are in tools/tests/runs/, R6's shape in its test_sim_hours.py; R2, R4
## and R6's tables are the pull request's and docs/balance.md's, from `python tools/dev.py sim`.

const SEED: int = 229
## Fights a guardian is tried in, each on its own stream.
const FIGHTS: int = 12
const FLOOR_LEFT: float = 0.0
const FLOOR_RIGHT: float = 17.0
const COMBATANT_ID: int = 100
## The ranks the fitted run of seed 1 held as each area's guardian first fell, by area: the
## party a guardian is balanced for.
const RANKS_AT_FALL: Dictionary[StringName, Dictionary] = {
	&"mossy_hollow":
	{
		&"sharp_blades": 6,
		&"stout_armor": 5,
		&"field_medicine": 5,
		&"quick_march": 5,
		&"fat_purse": 5,
	},
	&"claypits":
	{
		&"sharp_blades": 17,
		&"stout_armor": 17,
		&"field_medicine": 10,
		&"quick_march": 10,
		&"fat_purse": 17,
		&"colony_banner": 4,
	},
	&"old_crypt":
	{
		&"sharp_blades": 20,
		&"stout_armor": 20,
		&"field_medicine": 10,
		&"quick_march": 10,
		&"fat_purse": 20,
		&"colony_banner": 10,
		&"colony_rampart": 10,
		&"foragers": 3,
		&"drill_yard": 1,
	},
	&"ember_deep":
	{
		&"sharp_blades": 25,
		&"stout_armor": 25,
		&"field_medicine": 10,
		&"quick_march": 10,
		&"fat_purse": 24,
		&"colony_banner": 19,
		&"colony_rampart": 19,
		&"trade_post": 1,
		&"deep_lore": 8,
		&"foragers": 7,
		&"drill_yard": 3,
		&"provisions": 3,
	},
}
## The levels R5's save was made at, and the XP the curve before this spec asked for each:
## 20 (n - 1) + 3 (n - 1)^2 n^2 / 10.
const OLD_LEVEL: int = 60
const OLD_XP: int = 3_760_660
## Every upgrade's highest rank before this spec: a save from before may hold any of them.
const OLD_MAX_RANKS: Dictionary[StringName, int] = {
	&"sharp_blades": 30,
	&"stout_armor": 30,
	&"field_medicine": 10,
	&"quick_march": 10,
	&"fat_purse": 30,
	&"colony_banner": 50,
	&"colony_rampart": 50,
	&"trade_post": 2,
	&"deep_lore": 25,
	&"foragers": 10,
	&"drill_yard": 5,
	&"provisions": 8,
}
const OLD_GOLD: int = 12_345_678
const OLD_RESOURCES: Dictionary[StringName, int] = {
	&"embers": 1_024_459,
	&"clay": 674,
	&"old_bones": 3_959,
	&"glowcaps": 12,
}

# --- Helpers -------------------------------------------------------------------


## How many of [constant FIGHTS] fights a party of the four starting classes at [param level],
## every talent and paragon point spent as `dev.py sim --spend-talents` spends them, with
## [param ranks] of the upgrades, wins in time against [param area]'s guardian at its stage.
func _wins(area: AreaDef, level: int, ranks: Dictionary) -> int:
	var sim := Simulation.new(SEED)
	for key: Variant in ranks:
		var id: StringName = key
		var rank: int = ranks[key]
		sim.upgrades.set_rank(id, rank)
	for hero: Hero in sim.party.heroes:
		raise(hero, level)
		_spend_talents(hero)
		hero.paragon.spend(TrainingDef.Stat.POWER, hero.paragon.points())
	var def: MonsterDef = Content.monster(area.guardian)
	var at: int = area.base_level + area.guardian_stage - 1
	var limit: int = Combatant.seconds_to_ticks(Expedition.BATTLE_LIMIT_SECONDS)
	var won: int = 0
	for fight_seed: int in range(1, FIGHTS + 1):
		var heroes: Array[Combatant] = []
		for hero: Hero in sim.party.heroes:
			heroes.append(hero.combatant())
		var boss: Array[Combatant] = [Combatant.from_monster(def, at, COMBATANT_ID)]
		boss[0].x = (FLOOR_LEFT + FLOOR_RIGHT) / 2.0
		var fight := Battle.new(
			heroes, boss, FLOOR_LEFT, FLOOR_RIGHT, true, SimRng.new(fight_seed).fork("battle")
		)
		while fight.result() == Battle.Result.ONGOING and fight.tick < limit:
			fight.step()
			fight.drain_events()
		if fight.result() == Battle.Result.HEROES_WON:
			won += 1
	return won


# --- R3 ------------------------------------------------------------------------


func test_r3_every_rank_costs_more_than_the_one_before() -> void:
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		for rank: int in range(1, def.max_rank):
			assert_gt(def.cost_at(rank), def.cost_at(rank - 1), "%s's rank %d's gold" % [id, rank])
			assert_gte(
				def.resource_cost_at(rank),
				def.resource_cost_at(rank - 1),
				"%s's rank %d's resource" % [id, rank]
			)
		var last: int = def.max_rank - 1
		var from: int = def.resource_from_rank
		if last > from:
			assert_gt(
				def.resource_cost_at(last),
				def.resource_cost_at(from),
				"%s's resource price grows over its ranks" % id
			)


func test_r3_each_share_in_words_is_its_own() -> void:
	var percent := RegEx.create_from_string("(\\d+)%")
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		var found: RegExMatch = percent.search(def.description)
		if found == null:
			continue
		assert_eq(
			int(found.get_string(1)),
			roundi(def.per_rank * 100.0),
			"%s's words give its own share a rank" % id
		)


func test_r3_each_guardian_is_a_wall_until_its_level() -> void:
	for id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(id)
		var ranks: Dictionary = RANKS_AT_FALL[id]
		var at_base: int = _wins(area, area.base_level, ranks)
		var at_guardian: int = _wins(area, area.guardian_level, ranks)
		gut.p(
			(
				"%s: %d of %d at level %d, %d at %d"
				% [id, at_base, FIGHTS, area.base_level, at_guardian, area.guardian_level]
			)
		)
		assert_eq(at_base, 0, "%s's guardian beats a party at the area's base level" % id)
		assert_gt(at_guardian * 2, FIGHTS, "%s's guardian loses to most parties at its level" % id)


# --- R5 ------------------------------------------------------------------------


func test_r5_old_saves_load_and_keep_their_ranks_and_levels() -> void:
	var data: Dictionary = _through_json(Simulation.new(SEED).to_save())
	assert_eq(SaveChecks.whole(data["version"]), Simulation.SAVE_VERSION, "the version")
	data["gold"] = OLD_GOLD
	var heroes: Array = data["heroes"]
	heroes[0]["level"] = OLD_LEVEL
	heroes[0]["xp"] = OLD_XP
	var ranks: Dictionary = data["upgrades"]
	for id: StringName in OLD_MAX_RANKS:
		ranks[String(id)] = OLD_MAX_RANKS[id]
	var held: Dictionary = {}
	for id: StringName in OLD_RESOURCES:
		held[String(id)] = OLD_RESOURCES[id]
	data["resources"] = held
	var areas: Array[String] = []
	for id: StringName in Content.area_ids():
		areas.append(String(id))
	data["guardians_beaten"] = areas
	data["open_areas"] = areas
	assert_eq(Simulation.save_problems(data), PackedStringArray(), "nothing refuses it")
	var loaded: Simulation = Simulation.from_save(data)
	assert_not_null(loaded, "it loads")
	if loaded == null:
		return
	assert_eq(loaded.party.gold, OLD_GOLD, "its gold")
	var hero: Hero = loaded.party.heroes[0]
	assert_eq(hero.level, OLD_LEVEL, "the hero keeps its level")
	assert_lt(OLD_XP, Hero.xp_for_level(OLD_LEVEL), "the level asks more XP than it did")
	assert_eq(hero.xp, Hero.xp_for_level(OLD_LEVEL), "and starts it again")
	for id: StringName in OLD_MAX_RANKS:
		assert_eq(loaded.upgrades.rank(id), OLD_MAX_RANKS[id], "%s keeps its rank" % id)
	for id: StringName in OLD_RESOURCES:
		assert_eq(loaded.party.resource(id), OLD_RESOURCES[id], "%s are kept" % id)
	var saved: Dictionary = _through_json(loaded.to_save())
	var again: Simulation = Simulation.from_save(saved)
	assert_not_null(again, "the new save loads")
	if again != null:
		assert_eq(_through_json(again.to_save()), saved, "and loads unchanged")
