class_name FxFloorMark
extends FxTelling
## Where a guardian's move will strike one hero: a flat ring of the area's light under its feet,
## filling as the blow nears, with a second ring closing in on it from outside. It follows the
## hero, shows only while the move as it stands would reach it ([MoveReach]), and is wider and
## double under one that more of the move reaches. White at the blow.

## The ring's half width and half depth, for a hero the move reaches and one it reaches whole
## when it does not reach all so.
const ACROSS: float = 11.0
const DOWN: float = 3.0
const HEAVY_ACROSS: float = 14.0
const HEAVY_DOWN: float = 4.0
## How many times its size the closing ring starts at.
const CLOSES_FROM: float = 2.2
const FILL_OPACITY: float = 0.55

var hero_id: int = -1
## How much of the move reaches the hero now ([enum MoveReach.Hold]).
var hold: MoveReach.Hold = MoveReach.Hold.CLEAR

var _world: World
var _source: int = -1
var _ability: AbilityDef
var _light: DeepglowTone


## Marks [param hero] for [param ability], which fighter [param source] lands in
## [param seconds].
func mark(
	world: World, source: int, hero: int, ability: AbilityDef, light: DeepglowTone, seconds: float
) -> void:
	_world = world
	_source = source
	hero_id = hero
	_ability = ability
	_light = light
	lead = seconds
	lie_low()
	_follow()


func _follow() -> bool:
	var sprite: CharacterSprite = _world.character(hero_id)
	if sprite == null:
		return false
	position = sprite.position
	if _ending < 0.0:
		hold = MoveReach.on(_world.simulation.expedition.battle, _source, hero_id, _ability)
	visible = hold != MoveReach.Hold.CLEAR and sprite.visible
	return true


func _draw() -> void:
	_begin_draw()
	var much: float = strength()
	var heavy: bool = hold == MoveReach.Hold.WHOLE
	var across: float = HEAVY_ACROSS if heavy else ACROSS
	var down: float = HEAVY_DOWN if heavy else DOWN
	if is_landing():
		_pool(Vector2.ZERO, across * (2.0 - much), down * (2.0 - much), Color(Color.WHITE, much))
		return
	var fill: Color = _light.dim
	fill.a = FILL_OPACITY if _ending < 0.0 else FILL_OPACITY * much
	var line: Color = _light.colour
	line.a = lerpf(0.35, 1.0, much) if _ending < 0.0 else much
	_pool(Vector2.ZERO, across * much, down * much, fill)
	_ring(Vector2.ZERO, across, down, 2.0 if heavy else 1.0, line)
	if _ending < 0.0:
		var wide: float = lerpf(CLOSES_FROM, 1.0, much)
		_ring(Vector2.ZERO, across * wide, down * wide, 1.0, _light.colour if heavy else _light.dim)
