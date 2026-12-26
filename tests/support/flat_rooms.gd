class_name FlatRooms
extends RefCounted
## The rooms of a flat stage, whose course's distances are its world columns, found by the course.


## The room of [param level] over world column [param column], or null in a tunnel.
static func at(level: LabyrinthLevel, column: float) -> LabyrinthChamber:
	var index: int = level.course.chamber_at(column)
	return level.chambers[index] if index >= 0 else null


## The room the shaft down of [param level] leaves from, a guardian's on its stages.
static func way_on(level: LabyrinthLevel) -> LabyrinthChamber:
	return at(level, level.shaft_down.position.x)
