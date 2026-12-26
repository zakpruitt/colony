class_name TickMarks
extends RefCounted
## Fighters marked once a tick: what several of an ability's effects landing on one of them at
## once set off is shown once.

## The fighters kept a tick, at most: one past them is marked each time.
const MOST: int = 16

## The fighters marked in tick [member _tick], the first [member _count] of them.
var _ids := PackedInt32Array()
var _count: int = 0
var _tick: int = -1


func _init() -> void:
	_ids.resize(MOST)


## Marks fighter [param id] in tick [param tick]; false when it already was.
func mark(id: int, tick: int) -> bool:
	if tick != _tick:
		_tick = tick
		_count = 0
	for i: int in _count:
		if _ids[i] == id:
			return false
	if _count < MOST:
		_ids[_count] = id
		_count += 1
	return true


## The fighters marked in tick [param tick], in the order they were. For tests.
func marked(tick: int) -> PackedInt32Array:
	return _ids.slice(0, _count) if tick == _tick else PackedInt32Array()
