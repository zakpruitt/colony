class_name MonsterBits
extends RefCounted
## A monster's bits: single pixels it sheds ([enum MonsterMoves.Bit]), at most
## [constant MonsterMoves.MOST_BITS], a new one ending the oldest. Each lives in its sprite's
## parent's pixels, so goo stuck to the floor stays as the monster moves on, and moves by the
## game's seconds. Kept in packed arrays made once.

## Pixels a second a second each kind falls by (a mote rises at the speed it is given).
const GRAVITY: PackedFloat32Array = [260.0, 0.0, 140.0, 260.0]
## How much of its fall a shard keeps as it bounces, and under what speed it lies still.
const BOUNCE: float = 0.3
const STILL: float = 14.0
## The share of its life after which a bit blinks out, every other twentieth of a second.
const BLINK_FROM: float = 0.85
const BLINK_EVERY: float = 0.05

var _kind: PackedInt32Array = []
var _at: PackedVector2Array = []
var _velocity: PackedVector2Array = []
var _age: PackedFloat32Array = []
var _life: PackedFloat32Array = []
## The row each one's floor is, in the same pixels; and 1 once it has stuck there.
var _floor: PackedFloat32Array = []
var _stuck: PackedByteArray = []


## How many there are.
func count() -> int:
	return _kind.size()


## Bit [param index]'s kind, one of [enum MonsterMoves.Bit].
func kind(index: int) -> int:
	return _kind[index]


## Where bit [param index] is, in its sprite's parent's pixels.
func place(index: int) -> Vector2:
	return _at[index]


## True once bit [param index] lies still on its floor.
func stuck(index: int) -> bool:
	return _stuck[index] == 1


## Adds one of [param bit] at [param at] moving at [param velocity] for [param life] seconds, over
## a floor at row [param floor_y].
func add(
	bit: MonsterMoves.Bit, at: Vector2, velocity: Vector2, life: float, floor_y: float
) -> void:
	if count() >= MonsterMoves.MOST_BITS:
		_drop(0)
	_kind.append(bit)
	_at.append(at)
	_velocity.append(velocity)
	_age.append(0.0)
	_life.append(maxf(life, 0.01))
	_floor.append(floor_y)
	_stuck.append(0)


## Moves every bit on by [param seconds] of the game; those whose life is over go.
func step(seconds: float) -> void:
	for index: int in range(count() - 1, -1, -1):
		_age[index] += seconds
		if _age[index] >= _life[index]:
			_drop(index)
			continue
		if _stuck[index] == 1:
			continue
		var velocity: Vector2 = _velocity[index]
		velocity.y += GRAVITY[_kind[index]] * seconds
		var at: Vector2 = _at[index] + velocity * seconds
		if at.y >= _floor[index] and velocity.y > 0.0:
			at.y = _floor[index]
			if _kind[index] == MonsterMoves.Bit.GOO:
				_stuck[index] = 1
			elif _kind[index] == MonsterMoves.Bit.SHARD:
				velocity = Vector2(velocity.x * 0.7, -velocity.y * BOUNCE)
				if absf(velocity.y) < STILL:
					_stuck[index] = 1
		_velocity[index] = velocity
		_at[index] = at


## Ends them all.
func clear() -> void:
	_kind.clear()
	_at.clear()
	_velocity.clear()
	_age.clear()
	_life.clear()
	_floor.clear()
	_stuck.clear()


## The colour bit [param index] shows now in [param light] over [param cave] (the area's cave
## colours), or transparent while it blinks out. Never faded: its colour steps down instead.
func colour(index: int, light: DeepglowTone, cave: PackedColorArray, fill: Color) -> Color:
	var share: float = _age[index] / _life[index]
	if share > BLINK_FROM and posmod(floori(_age[index] / BLINK_EVERY), 2) == 1:
		return Color.TRANSPARENT
	var found: Color = fill
	match _kind[index]:
		MonsterMoves.Bit.GOO:
			found = light.colour if share < 0.4 else (light.dim if share < 0.65 else cave[1])
		MonsterMoves.Bit.MOTE:
			found = light.hot if share < 0.3 else light.colour
		MonsterMoves.Bit.SPARK:
			found = light.hot if share < 0.25 else (light.colour if share < 0.7 else light.dim)
	return found


## True while bit [param index] is a 2x2 chip (a shard in the first half of its life).
func big(index: int) -> bool:
	return _kind[index] == MonsterMoves.Bit.SHARD and _age[index] < _life[index] * 0.5


func _drop(index: int) -> void:
	_kind.remove_at(index)
	_at.remove_at(index)
	_velocity.remove_at(index)
	_age.remove_at(index)
	_life.remove_at(index)
	_floor.remove_at(index)
	_stuck.remove_at(index)
