class_name SideProp
extends Sprite2D
## A side path's gate or cache as [SideProps] shows it, handed out by [method SideProps.gate_at]
## and [method SideProps.cache_at]: the sprite itself, and the answers to where it stands and
## what it shows. A place with none is answered by one prop the side props share, kept out of
## the tree, which says so: no sprite, no draught, nothing glinting, and the spot
## [method SideProps.gate_spot_in] or [method SideProps.cache_spot_in] works out for its place.

## This sprite, or null for the shared prop of a place with none.
var sprite: Sprite2D
## Its side path, as Vector2i(stage, place in the level's side paths).
var key: Vector2i = SideProps.NONE
## True for a cache, false for a gate.
var is_cache: bool = false

var _simulation: Simulation
var _sides: SideProps
var _glints: PropGlints
## The full caches, shared with [SideProps]: those that may glint.
var _full: Dictionary[Vector2i, Sprite2D]


func _init(
	simulation: Simulation,
	sides: SideProps,
	glints: PropGlints,
	full: Dictionary[Vector2i, Sprite2D],
	shown: bool
) -> void:
	_simulation = simulation
	_sides = sides
	_glints = glints
	_full = full
	sprite = self if shown else null


## Where it stands, in world pixels: a gate on the floor of the room its path leaves, a cache at
## the middle of its room's floor.
func spot() -> Vector2:
	if is_cache:
		return SideProps.cache_spot_in(_simulation.labyrinth, key.x, key.y)
	return SideProps.gate_spot_in(_simulation.labyrinth, key.x, key.y)


## True if it stands open. A cache is open while empty; a gate while its cache is empty, or once
## the party on its path has opened it.
func is_open() -> bool:
	var run: Expedition = _simulation.expedition
	if not SidePathRules.is_full(run, key.x, key.y):
		return true
	if is_cache or run.depth != key.x or run.side_path != key.y:
		return false
	var path: SidePath = _simulation.labyrinth.level(key.x).side_paths[key.y]
	return _sides.passed == key or run.x > path.gate_at + SideProps.PAST


## The sparkle part glinting on a cache now, or [code]&""[/code] ([method PropGlints.part]); a
## gate has none.
func glint_part() -> StringName:
	return _glints.part(key) if is_cache else &""


## True when it is a full cache out of the party's light, so it carries a glint.
func is_glinting() -> bool:
	var full: Sprite2D = _full.get(key, null)
	return is_cache and _glints.in_the_dark(full)


## True while it breathes motes: a closed [constant SideProps.DRAUGHTY] gate.
func has_draught() -> bool:
	if sprite == null or is_cache:
		return false
	var id: StringName = get_meta(&"sheet", &"")
	return id == SideProps.DRAUGHTY and SideProps.part_of(self) == SideProps.CLOSED
