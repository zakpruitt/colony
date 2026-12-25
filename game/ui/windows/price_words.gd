class_name PriceWords
extends RefCounted
## What an upgrade's tooltip says of its next rank's price against what the party holds: the
## trade a swap would make for what is short, and what is still missing, every number whole.


## Short of resources a swap covers: [code]Trades 30 clay for 5 glowcaps, 5 old bones and 5
## embers.[/code] and any gold missing after it. Else what is missing: [code]Needs 2 more clay and
## 1,000 more gold.[/code]; "" for a party that holds it all.
static func told(id: StringName, upgrades: Upgrades, party: Party) -> String:
	var gold: int = maxi(upgrades.cost(id) - party.gold, 0)
	var short: Dictionary[StringName, int] = short_of(id, upgrades, party)
	if short.is_empty() or not upgrades.has_resource_for(id, party):
		return needs(short, gold)
	var said: String = trades(traded(id, upgrades, party), short)
	return said if gold == 0 else "%s %s" % [said, needs({}, gold)]


## How many of each resource [param party] is short of for the next rank of [param id], in the
## purse's order, without those it holds enough of.
static func short_of(
	id: StringName, upgrades: Upgrades, party: Party
) -> Dictionary[StringName, int]:
	var short: Dictionary[StringName, int] = {}
	var def: UpgradeDef = Content.upgrade(id)
	var asked: int = upgrades.resource_cost(id)
	for resource: StringName in Content.resource_ids():
		if PricePart.asks(def, resource) and party.resource(resource) < asked:
			short[resource] = asked - party.resource(resource)
	return short


## What the swap takes for the next rank of [param id] over the price itself, by resource.
static func traded(id: StringName, upgrades: Upgrades, party: Party) -> Dictionary[StringName, int]:
	var over: Dictionary[StringName, int] = {}
	var def: UpgradeDef = Content.upgrade(id)
	var asked: int = upgrades.resource_cost(id)
	var paid: Dictionary[StringName, int] = upgrades.payment(id, party)
	for resource: StringName in Content.resource_ids():
		var more: int = paid.get(resource, 0) - (asked if PricePart.asks(def, resource) else 0)
		if more > 0:
			over[resource] = more
	return over


static func trades(given: Dictionary[StringName, int], got: Dictionary[StringName, int]) -> String:
	return "Trades %s for %s." % [_listed(_amounts(given)), _listed(_amounts(got))]


## What is missing: the resources of [param short], then [param gold]; "" for nothing.
static func needs(short: Dictionary[StringName, int], gold: int) -> String:
	var parts: PackedStringArray = _amounts(short, "%s more %s")
	if gold > 0:
		parts.append("%s more gold" % UiFormat.group_thousands(gold))
	return "" if parts.is_empty() else "Needs %s." % _listed(parts)


static func _amounts(
	counts: Dictionary[StringName, int], form: String = "%s %s"
) -> PackedStringArray:
	var said: PackedStringArray = []
	for id: StringName in counts:
		var count: int = counts[id]
		said.append(form % [UiFormat.group_thousands(count), ResourceIcon.named(id, count)])
	return said


## [param parts] as a list in words: "a", "a and b", "a, b and c".
static func _listed(parts: PackedStringArray) -> String:
	if parts.size() <= 1:
		return "".join(parts)
	return "%s and %s" % [", ".join(parts.slice(0, parts.size() - 1)), parts[parts.size() - 1]]
