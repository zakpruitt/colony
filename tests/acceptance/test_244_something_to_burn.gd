extends ColonyTest
## Acceptance tests for specs/244-something-to-burn/spec.md: R4's prices read from the data and
## R5's old save. R1 to R3 and R6 are the tables in the pull request and docs/balance.md, from
## `python tools/dev.py sim`; tools/tests/godot/test_328_the_game_by_the_hour.py holds the
## series' column of resources gathered.

const SEED: int = 244
## The Colony's upgrades whose resource prices this spec sets.
const PRICED: Array[StringName] = [
	&"colony_banner", &"colony_rampart", &"deep_lore", &"foragers", &"provisions"
]
## Each rank's resource price before this spec, from the first rank, as far as R4 holds it: War
## Banner's and Rampart's first 15 ([code]2 * 1.135 ^ r[/code]), Deep Lore's first 8
## ([code]3 * 1.27 ^ r[/code]).
const PRICES_BEFORE: Dictionary[StringName, Array] = {
	&"colony_banner": [2, 2, 3, 3, 3, 4, 4, 5, 6, 6, 7, 8, 9, 10, 12],
	&"colony_rampart": [2, 2, 3, 3, 3, 4, 4, 5, 6, 6, 7, 8, 9, 10, 12],
	&"deep_lore": [3, 4, 5, 6, 8, 10, 13, 16],
}
## A save from before this spec: ranks part way up each priced upgrade, and resources and gold held.
const OLD_RANKS: Dictionary[StringName, int] = {
	&"colony_banner": 37,
	&"colony_rampart": 36,
	&"deep_lore": 19,
	&"foragers": 10,
	&"provisions": 8,
	&"trade_post": 2,
}
const OLD_RESOURCES: Dictionary[StringName, int] = {
	&"embers": 1_024_459,
	&"clay": 674,
	&"old_bones": 3_959,
	&"glowcaps": 12,
}
const OLD_GOLD: int = 2_793_925


func test_r4_no_price_jumps() -> void:
	for id: StringName in PRICED:
		var def: UpgradeDef = Content.upgrade(id)
		assert_not_null(def, "%s is content" % id)
		if def == null:
			continue
		var before: int = def.resource_cost_at(0)
		for rank: int in range(1, def.max_rank):
			var price: int = def.resource_cost_at(rank)
			assert_true(
				price >= before,
				"%s rank %d asks %d, under %d before it" % [id, rank + 1, price, before]
			)
			before = price
	for id: StringName in PRICES_BEFORE:
		var def: UpgradeDef = Content.upgrade(id)
		var old: Array = PRICES_BEFORE[id]
		for rank: int in old.size():
			var was: int = old[rank]
			var cap: int = maxi(was * 2, was + 1)
			var price: int = def.resource_cost_at(rank)
			assert_true(price >= 1, "%s rank %d asks a resource" % [id, rank + 1])
			assert_true(
				price <= cap,
				"%s rank %d asks %d, over %d (it asked %d)" % [id, rank + 1, price, cap, was]
			)


func test_r5_old_saves_load() -> void:
	var data: Dictionary = _through_json(Simulation.new(SEED).to_save())
	assert_eq(SaveChecks.whole(data["version"]), 13, "the save's version is still 13")
	data["gold"] = OLD_GOLD
	var ranks: Dictionary = data["upgrades"]
	for id: StringName in OLD_RANKS:
		ranks[String(id)] = OLD_RANKS[id]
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
	for id: StringName in OLD_RANKS:
		assert_eq(loaded.upgrades.rank(id), OLD_RANKS[id], "%s keeps its rank" % id)
	for id: StringName in OLD_RESOURCES:
		assert_eq(loaded.party.resource(id), OLD_RESOURCES[id], "%s are kept" % id)
	var banner: UpgradeDef = Content.upgrade(&"colony_banner")
	assert_eq(
		loaded.upgrades.resource_cost(&"colony_banner"),
		banner.resource_cost_at(OLD_RANKS[&"colony_banner"]),
		"the next rank asks the new price"
	)
	var saved: Dictionary = _through_json(loaded.to_save())
	var again: Simulation = Simulation.from_save(saved)
	assert_not_null(again, "the new save loads")
	if again != null:
		assert_eq(_through_json(again.to_save()), saved, "and loads unchanged")
