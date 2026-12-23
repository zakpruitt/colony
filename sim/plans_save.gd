class_name PlansSave
extends RefCounted
## What the player asked for that waits for its moment, in the save, kept apart from [Simulation]
## as [TripSave] is.
##
## [code]plans[/code] is [code]{"swaps", "area", "stage"}[/code], each part left out when nothing
## of it waits, and the whole left out with none. [code]swaps[/code] lists the swaps waiting for a
## rest ([method Roster.waiting]) in order, each as the two classes, the one coming first (ids are
## not saved, and the colony holds one hero of a class). [code]area[/code] and [code]stage[/code]
## are a destination the party has not left for ([member AreaTravel.pending_area]).

const PLANS: String = "plans"


## The plans of [param sim] as plain values, written into [param data]; nothing with none.
static func write(sim: Simulation, data: Dictionary) -> void:
	var plans: Dictionary = {}
	var swaps: Array = []
	for asked: Vector2i in sim.roster.waiting():
		var coming: Hero = sim.party.hero(asked.x)
		var leaving: Hero = sim.party.hero(asked.y)
		if coming != null and leaving != null:
			swaps.append([String(coming.class_id), String(leaving.class_id)])
	if not swaps.is_empty():
		plans["swaps"] = swaps
	var travel: AreaTravel = sim.expedition.travel
	if travel.pending_area != &"":
		plans["area"] = String(travel.pending_area)
		plans["stage"] = travel.pending_stage
	if not plans.is_empty():
		data[PLANS] = plans


## Asks [param sim] again for the plans of [param data], already checked: call after its heroes, its
## areas and its trips are read. A swap that can no longer be asked for is dropped, as a new one is.
static func read(sim: Simulation, data: Dictionary) -> void:
	if not data.has(PLANS):
		return
	var plans: Dictionary = data[PLANS]
	var ids: Dictionary[StringName, int] = {}
	for hero: Hero in sim.party.roster():
		ids[hero.class_id] = hero.id
	for pair: Variant in plans.get("swaps", []) as Array:
		var classes: Array = pair
		var coming: int = ids.get(StringName(classes[0] as String), -1)
		var leaving: int = ids.get(StringName(classes[1] as String), -1)
		sim.roster.swap(coming, leaving)
	if plans.has("area"):
		var area: String = plans["area"]
		sim.expedition.travel.ask(StringName(area), SaveChecks.whole(plans["stage"]))


## Adds a problem for each thing wrong with the plans of [param data], naming the field. A save
## without them has none.
static func check(problems: PackedStringArray, data: Dictionary) -> void:
	if not data.has(PLANS):
		return
	if not (data[PLANS] is Dictionary):
		problems.append("plans: not a dictionary of plans")
		return
	var plans: Dictionary = data[PLANS]
	var swaps: Variant = plans.get("swaps", [])
	if swaps is Array:
		var list: Array = swaps
		for i: int in list.size():
			if not _is_swap(list[i]):
				problems.append("plans.swaps[%d]: not two hero classes" % i)
	else:
		problems.append("plans.swaps: not a list of swaps")
	if not plans.has("area"):
		return
	var area: Variant = plans["area"]
	if typeof(area) != TYPE_STRING or Content.area(StringName(area as String)) == null:
		problems.append("plans.area: unknown area '%s'" % str(area))
	SaveChecks.check_whole(problems, plans, "stage", 1, "plans.")


## True for a pair of known hero classes.
static func _is_swap(value: Variant) -> bool:
	if not (value is Array) or (value as Array).size() != 2:
		return false
	for id: Variant in value as Array:
		if typeof(id) != TYPE_STRING or Content.hero_class(StringName(id as String)) == null:
			return false
	return true
