class_name FxTelling
extends FxMove
## A piece of a move's wind-up: it grows over [member lead] seconds, [method strength] going from 0
## to 1 as the blow falls. It ends with [method land] (a white blink) or [method lose] (it fades
## from where it had got to), and by itself, as lost, when the blow is [constant LATE] overdue.

const LAND_SECONDS: float = 0.1
const LOSE_SECONDS: float = 0.2
const LATE: float = 0.4

## Seconds the wind-up lasts from here.
var lead: float = 1.0

var _landing: bool = false
## Seconds from its landing or loss on, below 0 until then; and the strength it fades from.
var _ending: float = -1.0
var _held: float = 0.0


func advance(delta: float) -> bool:
	age += delta
	if _ending >= 0.0:
		_ending += delta
		if _ending >= (LAND_SECONDS if _landing else LOSE_SECONDS):
			return false
	elif age > lead + LATE:
		lose()
	if not _follow():
		return false
	queue_redraw()
	return true


## The blow has fallen.
func land() -> void:
	_end(true)


## The wind-up came to nothing.
func lose() -> void:
	_end(false)


## True in the blink after the blow.
func is_landing() -> bool:
	return _ending >= 0.0 and _landing


## True while it fades with no blow.
func is_lost() -> bool:
	return _ending >= 0.0 and not _landing


## How strongly it shows, 0 to 1: the share of the wind-up gone by, or what is left of it as it
## ends.
func strength() -> float:
	if _ending < 0.0:
		return clampf(age / maxf(lead, 0.001), 0.0, 1.0)
	return _held * (1.0 - _ending / (LAND_SECONDS if _landing else LOSE_SECONDS))


## Puts it where it belongs this frame; false once there is nothing left to show it on.
func _follow() -> bool:
	return true


func _end(landing: bool) -> void:
	if _ending >= 0.0:
		return
	_held = 1.0 if landing else strength()
	_landing = landing
	_ending = 0.0
