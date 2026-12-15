class_name Upgrades
extends RefCounted
## The party's camp upgrades: the rank bought of each [UpgradeDef], and the
## multipliers they give. Ranks of one upgrade add up: rank r gives
## [code]1 + r * per_rank[/code].

## How many of another resource pay for each one of a rank's resource the party is short of.
const SWAP_RATE: int = 4

var _ranks: Dictionary[StringName, int] = {}
## Each stat's multiplier, by [enum UpgradeDef.Stat], kept from its first request until a rank
## changes.
var _multipliers: Dictionary[int, float] = {}


## The rank bought of upgrade [param id]; 0 if none or unknown.
func rank(id: StringName) -> int:
	return _ranks.get(id, 0)


## The price of the next rank of [param id]; -1 at the maximum or unknown.
func cost(id: StringName) -> int:
	var def: UpgradeDef = Content.upgrade(id)
	if def == null:
		return -1
	return def.cost_at(rank(id))


## The resource the next rank of [param id] costs beside its gold: 0 when it costs gold
## alone, -1 at the maximum or unknown.
func resource_cost(id: StringName) -> int:
	var def: UpgradeDef = Content.upgrade(id)
	if def == null:
		return -1
	return def.resource_cost_at(rank(id))


## True when [param party] can pay both prices of the next rank of [param id]: its gold, and its
## resource or, for what it is short of, [constant SWAP_RATE] of other resources each.
func can_pay(id: StringName, party: Party) -> bool:
	# Asked of every upgrade each tick the shop or auto-buy looks, so the definition is found once
	# and nothing is built.
	var def: UpgradeDef = Content.upgrade(id)
	if def == null:
		return false
	var held: int = rank(id)
	var price: int = def.cost_at(held)
	if price < 0 or price > party.gold:
		return false
	return _covered(def, def.resource_cost_at(held), party)


## What buying the next rank of [param id] would take from [param party] beside its gold,
## resource id to count: the named resource first, then the swap; empty when it cannot be covered
## or costs none.
func payment(id: StringName, party: Party) -> Dictionary[StringName, int]:
	var paid: Dictionary[StringName, int] = {}
	var def: UpgradeDef = Content.upgrade(id)
	if def == null:
		return paid
	var needed: int = def.resource_cost_at(rank(id))
	if needed <= 0 or not _covered(def, needed, party):
		return paid
	var own: int = mini(party.resource(def.resource), needed)
	if own > 0:
		paid[def.resource] = own
	var owed: int = (needed - own) * SWAP_RATE
	while owed > 0:
		var most: StringName = _most_spare(def.resource, party, paid)
		var taken: int = mini(party.resource(most) - 1, owed)
		paid[most] = taken
		owed -= taken
	return paid


## True when [param party] holds the resource the next rank of [param id] costs, or can cover what
## it is short of with a swap (true for a rank of gold alone), whatever its gold.
func has_resource_for(id: StringName, party: Party) -> bool:
	var def: UpgradeDef = Content.upgrade(id)
	return def != null and _covered(def, resource_cost(id), party)


## True when [param party] holds [param needed] of [param def]'s resource, or what other resources
## it can spare, each but its last one, pays [constant SWAP_RATE] for each it is short of.
func _covered(def: UpgradeDef, needed: int, party: Party) -> bool:
	var short: int = needed - party.resource(def.resource)
	if short <= 0:
		return true
	var spare: int = 0
	for other: StringName in Content.resource_ids():
		if other != def.resource:
			spare += maxi(party.resource(other) - 1, 0)
	return spare >= short * SWAP_RATE


## The resource other than [param named] that [param party] holds most of and has not yet been
## taken from in [param paid] (the earliest in [method Content.resource_ids] on a tie).
func _most_spare(named: StringName, party: Party, paid: Dictionary[StringName, int]) -> StringName:
	var most: StringName = &""
	for other: StringName in Content.resource_ids():
		if other == named or paid.has(other):
			continue
		if most == &"" or party.resource(other) > party.resource(most):
			most = other
	return most


## The factor every upgrade of [param stat] gives together; 1.0 with no ranks.
func multiplier(stat: UpgradeDef.Stat) -> float:
	if not _multipliers.has(stat):
		_multipliers[stat] = _summed(stat)
	return _multipliers[stat]


## The sum behind [method multiplier], in the order the ranks were set.
func _summed(stat: UpgradeDef.Stat) -> float:
	var bonus: float = 0.0
	for id: StringName in _ranks:
		var def: UpgradeDef = Content.upgrade(id)
		if def != null and def.stat == stat:
			bonus += _ranks[id] * def.per_rank
	return 1.0 + bonus


## Sets the rank of [param id] directly (loading a save, tests). Unknown ids are ignored;
## the rank is clamped to 0 .. the maximum.
func set_rank(id: StringName, new_rank: int) -> void:
	var def: UpgradeDef = Content.upgrade(id)
	if def == null:
		return
	var clamped: int = clampi(new_rank, 0, def.max_rank)
	_multipliers.clear()
	if clamped == 0:
		_ranks.erase(id)
	else:
		_ranks[id] = clamped


## The id of the cheapest next rank, in gold, that [param party] can pay both prices of,
## earlier in the shop on a tie; &"" when none.
func cheapest_affordable(party: Party) -> StringName:
	var best: StringName = &""
	var best_cost: int = -1
	for id: StringName in Content.upgrade_ids():
		if not can_pay(id, party):
			continue
		var price: int = cost(id)
		if best_cost < 0 or price < best_cost:
			best = id
			best_cost = price
	return best


## True when any upgrade has a rank above 0.
func any() -> bool:
	return not _ranks.is_empty()


## The ranks as plain values, in shop order, for the state hash.
func hash_parts() -> Array:
	var parts: Array = []
	for id: StringName in Content.upgrade_ids():
		parts.append(rank(id))
	return parts
