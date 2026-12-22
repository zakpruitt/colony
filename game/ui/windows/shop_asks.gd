class_name ShopAsks
extends RefCounted
## The purchases the player asked the Camp for that have not been heard yet: each upgrade, and
## the tick it was asked on. A purchase heard is the player's when it was asked for, and
## auto-buy's when it was not.

var _ids: Array[StringName] = []
var _ticks: Array[int] = []


func add(upgrade: StringName, tick: int) -> void:
	_ids.append(upgrade)
	_ticks.append(tick)


## True when the purchase of [param upgrade] heard at [param tick] is one the player asked for (an
## ask the simulation applied on the tick after it was made); that ask is then forgotten.
func take(upgrade: StringName, tick: int) -> bool:
	forget(tick - 1)
	for i: int in _ids.size():
		if _ids[i] == upgrade and _ticks[i] + 1 == tick:
			_ids.remove_at(i)
			_ticks.remove_at(i)
			return true
	return false


## Forgets every ask made before tick [param before]: the simulation has applied it, bought or not.
func forget(before: int) -> void:
	while not _ticks.is_empty() and _ticks[0] < before:
		_ids.remove_at(0)
		_ticks.remove_at(0)
