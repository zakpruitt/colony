class_name TripDef
extends ContentDef
## A gathering trip: how long a benched hero is away in an open area ([Gathering]), and what a
## level 50 hero brings back of the area's resource from the whole of it. One .tres file per trip
## under res://data/trips.

@export var id: StringName
@export var display_name: String
@export var order: int  # its place among the trips, lowest first
## How long the trip lasts, in game minutes.
@export var game_minutes: int
## What a level 50 hero brings back from the whole trip; [method Gathering.haul_for] scales it by
## level.
@export var haul: int
## The chance, 0 to 1, that the trip turns up a find ([FindDef]) when it runs its whole length.
@export var find_chance: float = 0.0


## What Content finds this definition by: its id.
func key() -> StringName:
	return id


## The trip's length in ticks.
func ticks() -> int:
	return game_minutes * 60 * Simulation.TICKS_PER_SECOND


## One line per problem; empty when the trip is usable.
func validate() -> PackedStringArray:
	var problems: PackedStringArray = DefChecks.naming_problems(id, display_name)
	if game_minutes <= 0:
		problems.append("game_minutes %d is not above 0: a trip takes time" % game_minutes)
	if haul <= 0:
		problems.append("haul %d is not above 0: a trip brings something back" % haul)
	if find_chance < 0.0 or find_chance > 1.0:
		problems.append("find_chance %s is not from 0 to 1" % find_chance)
	return problems
