class_name Upgrades
extends RefCounted
## The party's upgrades, the Camp's and the Colony's: the rank bought of each [UpgradeDef], and
## the multipliers they give. Ranks of one upgrade add up: rank r gives
## [code]1 + r * per_rank[/code]. An upgrade [member UpgradeDef.opened_by] an area's guardian can
## be bought once that guardian has been beaten ([method is_open]).

## How many of another resource pay for each one of a rank's resource the party is short of, with
## no rank of an upgrade that raises [code]SWAP[/code] ([method swap_rate]).
const SWAP_RATE: int = 4
## The fewest of another resource a swap ever takes for one.
const LOWEST_SWAP_RATE: int = 2
## The real hours of time away played back with no rank of an upgrade raising [code]AWAY[/code].
const AWAY_HOURS: float = 8.0
## The stats whose upgrades are hashed in a part of their own ([method hash_parts]).
const _HASHED_APART: Array[UpgradeDef.Stat] = [
	UpgradeDef.Stat.BENCH_XP, UpgradeDef.Stat.FORAGE, UpgradeDef.Stat.AWAY
]

## The share more XP the camp's rank gives every hero ([CampRank]), set by the [Simulation]: a
## factor of its own, so what the XP upgrades and a draught say they give stays true.
var standing: float = 0.0

var _ranks: Dictionary[StringName, int] = {}
## Each stat's multiplier, by [enum UpgradeDef.Stat], kept from its first request until a rank
## changes.
var _multipliers: Dictionary[int, float] = {}
## What a draught adds to a stat's factor ([method set_boon]), by [enum UpgradeDef.Stat]; a stat
## with none is no entry.
var _boons: Dictionary[int, float] = {}
## Each stat's [method ranks_factor], kept from its first request until a rank changes.
var _factors: Dictionary[int, float] = {}
## The areas whose guardian has been beaten, as the expedition's [AreaTravel] keeps them: handed
## over by it ([method see_beaten]), so a guardian beaten, or a save loaded, opens what it opens
## at once. Empty until then: only the upgrades opened by no guardian are open.
var _beaten: Dictionary[StringName, bool] = {}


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
	if def == null or not _opened(def):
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
	if def.every_resource:
		return _payment_of_each(needed, party)
	var own: int = mini(party.resource(def.resource), needed)
	if own > 0:
		paid[def.resource] = own
	var owed: int = (needed - own) * swap_rate()
	while owed > 0:
		var most: StringName = _most_spare(def.resource, party, paid)
		var taken: int = mini(party.resource(most) - 1, owed)
		paid[most] = taken
		owed -= taken
	return paid


## [param needed] of each resource from [param party], already known to be covered: what it holds
## of each up to [param needed], then what it is short of all told, [method swap_rate] for one,
## from what is spare of the others after their own price and their last one, the most spare
## first (the earliest in [method Content.resource_ids] on a tie).
func _payment_of_each(needed: int, party: Party) -> Dictionary[StringName, int]:
	var paid: Dictionary[StringName, int] = {}
	var owed: int = 0
	for id: StringName in Content.resource_ids():
		var own: int = mini(party.resource(id), needed)
		if own > 0:
			paid[id] = own
		owed += needed - own
	owed *= swap_rate()
	var swapped: Dictionary[StringName, bool] = {}
	while owed > 0:
		var most: StringName = &""
		var most_spare: int = 0
		for id: StringName in Content.resource_ids():
			var spare: int = party.resource(id) - needed - 1
			if not swapped.has(id) and spare > most_spare:
				most = id
				most_spare = spare
		if most == &"":
			break
		var taken: int = mini(most_spare, owed)
		swapped[most] = true
		paid[most] = paid.get(most, 0) + taken
		owed -= taken
	return paid


## True when [param party] holds the resource the next rank of [param id] costs, or can cover what
## it is short of with a swap (true for a rank of gold alone), whatever its gold; false while the
## upgrade is not open.
func has_resource_for(id: StringName, party: Party) -> bool:
	var def: UpgradeDef = Content.upgrade(id)
	return def != null and _opened(def) and _covered(def, resource_cost(id), party)


## True when [param party] holds [param needed] of [param def]'s resource (of each resource, for
## one of [member UpgradeDef.every_resource]), or what it can spare of the others pays
## [method swap_rate] for each it is short of. What is spare of a resource is all but its last one,
## and, when every resource is priced, all but its own price and its last one.
func _covered(def: UpgradeDef, needed: int, party: Party) -> bool:
	var short: int = 0
	var spare: int = 0
	if def.every_resource:
		for id: StringName in Content.resource_ids():
			var held: int = party.resource(id)
			short += maxi(needed - held, 0)
			spare += maxi(held - needed - 1, 0)
		return spare >= short * swap_rate()
	short = needed - party.resource(def.resource)
	if short <= 0:
		return true
	for other: StringName in Content.resource_ids():
		if other != def.resource:
			spare += maxi(party.resource(other) - 1, 0)
	return spare >= short * swap_rate()


## Tells the upgrades where the areas whose guardian has been beaten are kept, by area id
## ([member AreaTravel.guardians_beaten]): read as it is, so nothing need tell them again.
func see_beaten(beaten: Dictionary[StringName, bool]) -> void:
	_beaten = beaten


## True when upgrade [param id] can be bought: it waits for no guardian, or its guardian has been
## beaten. False for an unknown id.
func is_open(id: StringName) -> bool:
	var def: UpgradeDef = Content.upgrade(id)
	return def != null and _opened(def)


func _opened(def: UpgradeDef) -> bool:
	return def.opened_by == &"" or _beaten.has(def.opened_by)


## How many of another resource pay for one a rank is short of: [constant SWAP_RATE], less what
## every rank of an upgrade raising [code]SWAP[/code] takes off, never below
## [constant LOWEST_SWAP_RATE].
func swap_rate() -> int:
	return rate_with(multiplier(UpgradeDef.Stat.SWAP) - 1.0)


## The swap's rate with [param taken_off] taken off [constant SWAP_RATE] by ranks of upgrades
## raising [code]SWAP[/code], rounded, never below [constant LOWEST_SWAP_RATE].
static func rate_with(taken_off: float) -> int:
	return maxi(SWAP_RATE - roundi(taken_off), LOWEST_SWAP_RATE)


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


## The XP a reward of [param base] gives each hero, with the XP upgrades' ranks and the camp's.
func xp_of(base: int) -> int:
	return roundi(base * multiplier(UpgradeDef.Stat.XP) * (1.0 + standing))


## The share of the XP each hero going down is given (after the XP upgrades) that each benched
## hero is given too: what every rank of an upgrade raising [code]BENCH_XP[/code] adds, 0 with none.
func bench_share() -> float:
	return multiplier(UpgradeDef.Stat.BENCH_XP) - 1.0


## How much more of every resource the party is given with [param benched] heroes on the bench:
## what every rank of an upgrade raising [code]FORAGE[/code] adds, for each benched hero; 0 with
## nobody benched.
func forage_bonus(benched: int) -> float:
	return (multiplier(UpgradeDef.Stat.FORAGE) - 1.0) * benched


## The real hours of time away played back: [constant AWAY_HOURS], and what every rank of an
## upgrade raising [code]AWAY[/code] adds.
func away_hours() -> float:
	return AWAY_HOURS + multiplier(UpgradeDef.Stat.AWAY) - 1.0


## The factor every upgrade of [param stat] gives together, times [code]1 + amount[/code] of a
## draught raising it ([method set_boon]); 1.0 with no ranks and no draught.
func multiplier(stat: UpgradeDef.Stat) -> float:
	if not _multipliers.has(stat):
		var factor: float = ranks_factor(stat)
		# Only with a boon, so a factor without one is the very float it is without draughts.
		if _boons.has(stat):
			factor *= 1.0 + _boons[stat]
		_multipliers[stat] = factor
	return _multipliers[stat]


## The factor the ranks of every upgrade of [param stat] give together, with no draught's boon;
## 1.0 with no ranks.
func ranks_factor(stat: UpgradeDef.Stat) -> float:
	if not _factors.has(stat):
		_factors[stat] = _summed(stat)
	return _factors[stat]


## Sets what a draught adds to [param stat]'s factor: multiplier(stat) is the ranks' sum times
## 1 + amount. 0 clears it.
func set_boon(stat: UpgradeDef.Stat, amount: float) -> void:
	if amount == 0.0:
		_boons.erase(stat)
	else:
		_boons[stat] = amount
	_multipliers.clear()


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
	_factors.clear()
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


## The ranks as plain values, in shop order, for the state hash: the Camp's, then the Colony's
## only once one has a rank, so a run that buys none hashes as it did; the bench's and the time
## away's ([constant _HASHED_APART]) in a part of their own, only once one of them has a rank, so a
## run that buys none of them hashes as one made before them.
func hash_parts() -> Array:
	var parts: Array = []
	var colony: Array = []
	var apart: Array = []
	var any_colony: bool = false
	var any_apart: bool = false
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		if def.shelf == UpgradeDef.Shelf.CAMP:
			parts.append(rank(id))
		elif _HASHED_APART.has(def.stat):
			apart.append(rank(id))
			any_apart = any_apart or rank(id) > 0
		else:
			colony.append(rank(id))
			any_colony = any_colony or rank(id) > 0
	if any_colony:
		parts.append(["colony", colony])
	if any_apart:
		parts.append(["bench", apart])
	return parts
