class_name SpriteSeat
extends RefCounted
## How far a [CharacterSprite] sits, and how far its rig has moved its body from where it
## stands. The sprite moves both on as it advances and poses; everything else reads them here.

## How far each part of a sitting character turns, in radians (positive turns forward, toward its
## facing): it bows its head and lays its weapon down toward the floor behind it.
const LAID_DOWN: Dictionary[StringName, float] = {&"head": 0.25, &"arm": -0.2, &"weapon": -1.6}
## The hero classes that hold on to theirs as they stand, and how they sit: laid down, a scythe or a
## stick that ends in a blade props its hero up off the floor.
const HOLDS_ON: Array[StringName] = [&"reaper", &"enforcer"]
const HELD: Dictionary[StringName, float] = {&"head": 0.25}

## How far into the sitting pose it is, 0 standing to 1 sat, moving toward
## [member CharacterSprite.sitting] over SIT_TIME. The sprite reads it as it poses.
var sit: float = 0.0
## The shift the last pose gave the body, in the Mirror's pixels. The sprite writes it.
var posed: Vector2 = Vector2.ZERO

## 1 facing right, -1 left. The sprite writes it.
var facing: int = 1

var _sprite: CharacterSprite
## Poses the sprite for its clocks as they stand.
var _pose: Callable


## Seats [param sprite], whose poses [param pose] makes; before it, nothing is asked of the seat
## but [member sit], [member posed] and [member facing].
func setup(sprite: CharacterSprite, pose: Callable) -> void:
	_sprite = sprite
	_pose = pose


## How far into the sitting pose it is, 0 standing to 1 sat.
func shown() -> float:
	return sit


## How far each part turns once it sits, in radians.
func turns() -> Dictionary[StringName, float]:
	return HELD if _sprite.look.hero_class in HOLDS_ON else LAID_DOWN


## Puts the pose where [member CharacterSprite.sitting] says at once, with no easing: a picture
## caught up.
func snap() -> void:
	var settled: float = 1.0 if _sprite.sitting and not _sprite.is_dead() else 0.0
	if settled != sit:
		sit = settled
		_pose.call()


## Eases toward where [member CharacterSprite.sitting] says by [param delta] seconds.
func advance(delta: float) -> void:
	var settled: float = 1.0 if _sprite.sitting and not _sprite.is_dead() else 0.0
	sit = move_toward(sit, settled, delta / CharacterSprite.SIT_TIME)


## How far the rig moves the body from the sprite's place this frame (lunge, knockback, hop,
## sit), in the sprite's parent's whole pixels.
func rig_shift() -> Vector2:
	return Vector2(roundf(posed.x * facing), roundf(posed.y)) * _sprite.scale
