extends ColonyTest
## Acceptance tests for specs/229-fitted-to-the-hours/spec.md: R3's rules read from the data and
## R5's old save. R1's flags are in tools/tests/runs/, R6's shape in its test_sim_hours.py; R2, R4
## and R6's tables are the pull request's and docs/balance.md's, from `python tools/dev.py sim`.

const SEED: int = 229
## Fights a guardian is tried in, each on its own stream: at its area's first level, where it wins
## them all, and at the level the area asks for. The Deep Maw wins two in five there, so a dozen
## would leave to luck who wins the most.
const FIGHTS: int = 12
const MANY_FIGHTS: int = 48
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


## The four who start, with the Camp the measured player holds as the guardian falls, in the
## guardian's own room.
func test_r3_each_guardian_is_a_wall_until_its_level() -> void:
	for id: StringName in Content.area_ids():
		var area: AreaDef = Content.area(id)
		var camp: Upgrades = PartyStand.camp_at(id)
		var early := GuardianFights.new(area, camp, FIGHTS)
		var due := GuardianFights.new(area, camp, MANY_FIGHTS)
		var at_base: int = early.at_level(Party.STARTING_CLASSES, area.base_level).wins
		var won: int = due.at_level(Party.STARTING_CLASSES, area.guardian_level).wins
		var told: Array = [
			id, at_base, FIGHTS, area.base_level, won, MANY_FIGHTS, area.guardian_level
		]
		gut.p("%s: %d of %d at level %d, %d of %d at %d" % told)
		assert_eq(at_base, 0, "%s's guardian beats a party at the area's base level" % id)
		assert_gt(won * 2, MANY_FIGHTS, "%s's guardian loses to most parties at its level" % id)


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
