class_name GatherPlayer
extends RefCounted
## The --gather player of a run of run_sim.gd: where it went to gather, and what for.

## How many times the party went to gather.
var trips: int = 0
## What the party is gathering for, a Colony upgrade's id or a waiting class's; empty when it
## is not.
var _for: StringName = &""
## The area it left to gather, to go back to; empty once it is back.
var _home: StringName = &""
## The area the party was last sent to gather in.
var _at: StringName = &""


## Sends [param sim]'s party to gather, or back, as a waiting recruit or the cheapest next
## Colony rank asks.
func look(sim: Simulation) -> void:
	var run: Expedition = sim.expedition
	var need: Array[StringName] = _need(sim)
	if _for != &"":
		if need.is_empty() or need[0] != _for:
			sim.set_destination(_home, maxi(run.travel.progress_of(_home).x, 1))
			_for = &""
			return
		var still: StringName = area_of(sim, need[1])
		if still != &"" and still != _at:
			_at = still
			sim.set_destination(still, maxi(run.travel.progress_of(still).x, 1))
		return
	if _home != &"" and run.place == _home and run.state != Expedition.State.JOURNEYING:
		_home = &""
	if need.is_empty():
		return
	var area: StringName = area_of(sim, need[1])
	if area == &"" or area == run.area:
		return
	# An area the party has never stood in is one it moves on to, not one it comes back from.
	if run.travel.progress_of(area).y == 0:
		return
	_for = need[0]
	if _home == &"":
		_home = run.area
	trips += 1
	_at = area
	sim.set_destination(area, maxi(run.travel.progress_of(area).x, 1))


## What the party holds the gold for but is short of a resource for, and that resource: a
## class waiting at camp first, then the cheapest next Colony rank; empty for nothing.
static func _need(sim: Simulation) -> Array[StringName]:
	for class_id: StringName in sim.roster.waiting_at_camp():
		var lacks: Vector2i = sim.roster.lacks(class_id)
		if lacks.x == 0 and lacks.y > 0:
			return [class_id, Content.hero_class(class_id).recruit_resource]
	var next: StringName = next_colony_rank(sim)
	if next == &"" or sim.upgrades.cost(next) > sim.party.gold:
		return []
	if sim.upgrades.has_resource_for(next, sim.party):
		return []
	return [next, shortest(sim, next)]


## The open Colony upgrade whose next rank costs the least gold; empty when every one is at
## its highest rank or shut.
static func next_colony_rank(sim: Simulation) -> StringName:
	var best: StringName = &""
	var best_cost: int = -1
	for id: StringName in Content.upgrade_ids():
		var def: UpgradeDef = Content.upgrade(id)
		var price: int = sim.upgrades.cost(id)
		if def.shelf != UpgradeDef.Shelf.COLONY or price < 0 or not sim.upgrades.is_open(id):
			continue
		if best_cost < 0 or price < best_cost:
			best = id
			best_cost = price
	return best


## The resource the next rank of [param id] asks the most more of than the party holds.
static func shortest(sim: Simulation, id: StringName) -> StringName:
	var needed: int = sim.upgrades.resource_cost(id)
	var def: UpgradeDef = Content.upgrade(id)
	var most: StringName = &""
	var most_short: int = 0
	for resource: StringName in Content.resource_ids():
		if not def.every_resource and resource != def.resource:
			continue
		var short: int = needed - sim.party.resource(resource)
		if short > most_short:
			most = resource
			most_short = short
	return most


## The open area whose resource is [param resource]; empty for none.
static func area_of(sim: Simulation, resource: StringName) -> StringName:
	for id: StringName in Content.area_ids():
		if Content.area(id).resource == resource and sim.expedition.travel.is_open(id):
			return id
	return &""
