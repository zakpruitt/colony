class_name TripRules
extends RefCounted
## Two rules of a gathering trip's find ([Gathering]) that [Gathering] follows as it collects, and
## that the screen asks so its words say what collecting will give.


## The material a find of salvage gives now: the output of the built workshop first in
## [method Content.workshop_ids]; &"" while none is built.
static func salvaged(works: Works) -> StringName:
	for workshop_id: StringName in Content.workshop_ids():
		if works.level(workshop_id) > 0:
			return Content.workshop(workshop_id).output
	return &""


## What collecting a trip back with [param haul] and find [param find] worth [param amount] gives
## of its area's resource: the haul, and a windfall's extra with it.
static func collected(haul: int, find: StringName, amount: int) -> int:
	var def: FindDef = Content.find(find)
	return haul + (amount if def != null and def.kind == FindDef.Kind.HAUL else 0)
