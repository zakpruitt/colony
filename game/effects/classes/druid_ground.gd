class_name DruidGround
extends RefCounted
## The ground that what the Druid plants and calls stands on, in the world's pixels: how high the
## room is over a spot of its floor, and whether that is earth.

var _drawer: DruidDrawer


func _init(by: DruidDrawer) -> void:
	_drawer = by


## How many pixels the room is high over a spot of its floor, [param aside] pixels beside
## [param foot].
func room_over(aside: float, foot: Vector2) -> float:
	var stage: World = _drawer.world()
	var at := Vector2(foot.x + aside, foot.y)
	var view: LabyrinthView = stage.labyrinth_view
	return foot.y - view.ceiling_over(view.to_local(stage.to_global(at)))


## True if the floor under [param place], a spot on it, is earth, and not a shaft that a ladder
## goes down.
func has_earth(place: Vector2) -> bool:
	var stage: World = _drawer.world()
	var view: LabyrinthView = stage.labyrinth_view
	var under: Vector2 = view.to_local(stage.to_global(place + Vector2(0.0, World.TILE / 2.0)))
	return not view.is_open(Vector2i((under / World.TILE).floor()))
