class_name GloopFigure
extends PetFigure
## Gloop, a little slime: it hops as it goes, settles and wobbles where it stands, squats by the
## fire, and leaps as it throws its glob.

## Seconds of one hop, and how high it goes, in pixels.
const HOP_SECONDS: float = 0.36
const HOP_HEIGHT: float = 4.0
## How high it leaps as it helps, in pixels.
const LEAP_HEIGHT: float = 9.0
## Its habit: it settles for SETTLE_SECONDS, then wobbles a pixel each way every WOBBLE_STEP.
const HABIT_SECONDS: float = 1.2
const SETTLE_SECONDS: float = 0.35
const WOBBLE_STEP: float = 0.12


func _habit_length() -> float:
	return HABIT_SECONDS


func _pose() -> void:
	var helping: float = _helping()
	if helping >= 0.0:
		var leap: float = sin(helping * PI) * LEAP_HEIGHT
		_show(&"stretch" if leap > 2.0 else &"squash", Vector2(0.0, -leap))
	elif sitting:
		_show(&"squash", Vector2.ZERO)
	elif _going():
		var share: float = fmod(_time(), HOP_SECONDS) / HOP_SECONDS
		var hop: float = sin(share * PI) * HOP_HEIGHT
		var part: StringName = &"rest"
		if hop > 1.5:
			part = &"stretch"
		elif share < 0.12 or share > 0.88:
			part = &"squash"
		_show(part, Vector2(0.0, -hop))
	else:
		var habit: float = _resting_in()
		if habit < 0.0:
			_show(&"rest", Vector2.ZERO)
		elif habit < SETTLE_SECONDS:
			_show(&"squash", Vector2.ZERO)
		else:
			var step: int = floori((habit - SETTLE_SECONDS) / WOBBLE_STEP)
			_show(&"rest", Vector2(float(step % 2 * 2 - 1), 0.0))
