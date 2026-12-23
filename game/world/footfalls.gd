class_name Footfalls
extends RefCounted
## Tells the [World] when a hero's foot comes down: once every [constant STRIDE] pixels it walks
## along a floor. A hero on a ladder, standing still or put somewhere at once makes none.

const STRIDE: float = 11.0
## Pixels a hero can walk in one frame; further, it was put there.
const PUT: float = 24.0

var _last: Dictionary[int, Vector2] = {}
var _walked: Dictionary[int, float] = {}


## Hero [param id]'s feet are at [param at] this frame, [param walking] or not: true when a foot
## comes down.
func falls(id: int, at: Vector2, walking: bool) -> bool:
	var from: Vector2 = _last.get(id, at)
	_last[id] = at
	var level: bool = absf(at.y - from.y) < 0.01
	var gone: float = absf(at.x - from.x)
	if not walking or not level or gone > PUT:
		_walked[id] = 0.0
		return false
	var walked: float = _walked.get(id, 0.0) + gone
	var down: bool = walked >= STRIDE
	_walked[id] = fmod(walked, STRIDE) if down else walked
	return down
