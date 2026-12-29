class_name EnforcerWay
extends RefCounted
## The way of a puck through one of the Enforcer's moves: the places it comes to, one after another,
## each at its time, straight from one to the next or in a bow. Times are ages of the act that has
## it, places the world's columns and how many pixels over the ice. The places under the stick go
## with the Enforcer ([member stick]).

## The column of the puck under the stick, as that is now.
var stick: float = 0.0

var _times := PackedFloat32Array()
var _places := PackedVector2Array()
## How high the bow is on the way to each place, and whether that is under the stick.
var _bows := PackedFloat32Array()
var _home: Array[bool] = []


## At [param time] it comes to column [param x], [param up] pixels over the ice, in a bow
## [param bow] pixels high.
func go(time: float, x: float, up: float = 0.0, bow: float = 0.0) -> void:
	_add(time, Vector2(x, up), bow, false)


## At [param time] it is under the stick, come there in a bow [param bow] pixels high.
func come_home(time: float, bow: float = 0.0) -> void:
	_add(time, Vector2.ZERO, bow, true)


## Where it is at [param now]: its column, and how many pixels over the ice.
func place(now: float) -> Vector2:
	var next: int = _next(now)
	if next == 0:
		return _stop(0)
	if next == _times.size():
		return _stop(next - 1)
	var share: float = inverse_lerp(_times[next - 1], _times[next], now)
	var at: Vector2 = _stop(next - 1).lerp(_stop(next), share)
	at.y += 4.0 * _bows[next] * share * (1.0 - share)
	return at


## Whether it lies under the stick at [param now].
func is_home(now: float) -> bool:
	var next: int = _next(now)
	return _home[maxi(next - 1, 0)] and _home[mini(next, _times.size() - 1)]


## When it first goes by column [param x] from [param now] on; INF if it doesn't.
func passes(x: float, now: float) -> float:
	for i: int in range(maxi(_next(now), 1), _times.size()):
		var from: float = _stop(i - 1).x
		var to: float = _stop(i).x
		if from != to and (x - from) * (x - to) <= 0.0:
			var when: float = lerpf(_times[i - 1], _times[i], inverse_lerp(from, to, x))
			if when >= now:
				return when
	return INF


## When it comes to its last place.
func ends() -> float:
	return _times[-1]


## It goes no further than to the place it is on its way to at [param now].
func cut(now: float) -> void:
	var kept: int = _next(now) + 1
	if kept < _times.size():
		_times.resize(kept)
		_places.resize(kept)
		_bows.resize(kept)
		_home.resize(kept)


func _add(time: float, to: Vector2, bow: float, home: bool) -> void:
	_times.append(time)
	_places.append(to)
	_bows.append(bow)
	_home.append(home)


## The place in the list of the one it comes to next at [param now]; past the last once it is there.
func _next(now: float) -> int:
	for i: int in _times.size():
		if now < _times[i]:
			return i
	return _times.size()


func _stop(index: int) -> Vector2:
	return Vector2(stick, 0.0) if _home[index] else _places[index]
