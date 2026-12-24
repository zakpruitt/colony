class_name QuestPlaces
extends RefCounted
## Where a quest stands in its room, as the simulation walks to it and the view draws its prop:
## toward the far side of the floor the way the stage's course runs through the room, or, where
## the course leaves or joins that floor by a ladder and never comes near there, along the part
## of the floor it does cross. Plain functions of the stage.

## How far across its floor, or along the course over it, a quest stands.
const ACROSS: float = 2.0 / 3.0
## A room whose floor is narrower than this many tiles keeps its quest at the middle; a quest
## stands at least WALL_TILES from either wall of a wider one.
const NARROW_TILES: int = 6
const WALL_TILES: int = 2
## The most tiles of floor between the prop and the nearest point of the course.
const NEAR: float = 1.0


## The point of [param level]'s course a party gathers at for a quest in chamber
## [param chamber_index], as a distance along it.
static func distance(level: LabyrinthLevel, chamber_index: int) -> float:
	var line: StageCourse = level.course
	var across: float = _across_floor(level, chamber_index)
	var near: float = line.distance_in(chamber_index, across)
	if absf(line.point_at(near).x - across) <= NEAR:
		return near
	var stretch: Vector2 = line.stretch_of(chamber_index)
	return lerpf(stretch.x, stretch.y, ACROSS)


## The world column a quest's prop stands at in chamber [param chamber_index] of [param level]:
## within [constant NEAR] of [method distance]'s.
static func column(level: LabyrinthLevel, chamber_index: int) -> float:
	var across: float = _across_floor(level, chamber_index)
	var met: float = level.course.point_at(distance(level, chamber_index)).x
	return across if absf(met - across) <= NEAR else met


## The column [constant ACROSS] of the way over the chamber's whole floor.
static func _across_floor(level: LabyrinthLevel, chamber_index: int) -> float:
	var rect: Rect2i = level.chambers[chamber_index].rect
	var middle: float = (rect.position.x + rect.end.x) / 2.0
	if rect.size.x < NARROW_TILES:
		return floorf(middle)
	var over: float = rect.size.x * ACROSS
	if level.course.heading_at(level.course.distance_in(chamber_index, middle)) < 0:
		over = rect.size.x - over
	return rect.position.x + clampf(over, WALL_TILES, rect.size.x - WALL_TILES)
