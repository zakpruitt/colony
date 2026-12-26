extends ColonyTest
## Acceptance tests for specs/244-something-to-burn/spec.md: R4's prices read from the data. R5,
## that an older save keeps its ranks and resources, is test_229's R5. R1 to R3 and R6 are the
## tables in the pull request and docs/balance.md, from `python tools/dev.py sim`;
## tools/tests/runs/test_sim_hours.py holds the series' column of resources gathered.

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
