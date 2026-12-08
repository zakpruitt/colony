class_name SideProp
extends Sprite2D
## A side path's gate or cache as [SideProps] shows it, handed out by [method SideProps.gate_at]
## and [method SideProps.cache_at]: the sprite itself, and the answers to where it stands and
## what it shows. A place with none is answered by one of two props the side props keep out of the
## tree, a gate and a cache, which say so: no sprite, no draught, nothing glinting, and the spot
## [method SideProps.gate_spot_in] or [method SideProps.cache_spot_in] works out for its place.

## This sprite, or null for a prop of a place with none.
var sprite: Sprite2D

## Its side path, as Vector2i(stage, place in the level's side paths): set as it is made, and for
## a prop of a place with none by [SideProps] as it is asked.
var _key: Vector2i = SideProps.NONE
## True for a cache, false for a gate.
var _is_cache: bool = false
## Its owner, whose simulation, glints, full caches and opened gate it reads.
var _sides: SideProps


func _init(sides: SideProps, key: Vector2i, cache: bool, shown: bool) -> void:
	_sides = sides
	_key = key
	_is_cache = cache
	sprite = self if shown else null


## Where it stands, in world pixels: a gate on the floor of the room its path leaves, a cache at
## the middle of its room's floor.
func spot() -> Vector2:
	var labyrinth: Labyrinth = _sides._simulation.labyrinth
	if _is_cache:
		return SideProps.cache_spot_in(labyrinth, _key.x, _key.y)
	return SideProps.gate_spot_in(labyrinth, _key.x, _key.y)


## True if it stands open. A cache is open while empty; a gate while its cache is empty, or once
## the party on its path has opened it.
func is_open() -> bool:
	var run: Expedition = _sides._simulation.expedition
	if not SidePathRules.is_full(run, _key.x, _key.y):
		return true
	if _is_cache or run.depth != _key.x or run.side_path != _key.y:
		return false
	var path: SidePath = _sides._simulation.labyrinth.level(_key.x).side_paths[_key.y]
	return _sides._passed == _key or run.x > path.gate_at + SideProps.PAST


## The sparkle part glinting on a cache now, or [code]&""[/code] ([method PropGlints.part]); a
## gate has none.
func glint_part() -> StringName:
	return _sides._glints.part(_key) if _is_cache else &""


## True when it is a full cache out of the party's light, so it carries a glint.
func is_glinting() -> bool:
	var full: Sprite2D = _sides._full.get(_key, null)
	return _is_cache and _sides._glints.in_the_dark(full)


## True while it breathes motes: a closed [constant SideProps.DRAUGHTY] gate.
func has_draught() -> bool:
	if sprite == null or _is_cache:
		return false
	var id: StringName = get_meta(&"sheet", &"")
	return id == SideProps.DRAUGHTY and SideProps.part_of(self) == SideProps.CLOSED
