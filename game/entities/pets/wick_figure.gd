class_name WickFigure
extends PetFigure
## Wick, a lost grave-light: it floats a few pixels over the floor and bobs, its flame leaning the
## way it goes; at rest the flame leans and dims now and then; by the fire it sinks low; and it
## flares as it sends its mote.

## How far it floats over its feet, in pixels, bobbing BOB either way BOB_RATE radians a second.
const FLOAT: float = 4.0
const BOB: float = 1.0
const BOB_RATE: float = 2.2
## How far it floats while it sits by the fire.
const SIT_FLOAT: float = 1.0
## How much higher it flares as it helps.
const FLARE: float = 3.0
## Its habit: the flame leans until LEAN_UNTIL seconds in, then dims until DIM_UNTIL.
const HABIT_SECONDS: float = 1.4
const LEAN_UNTIL: float = 0.5
const DIM_UNTIL: float = 1.1


func _habit_length() -> float:
	return HABIT_SECONDS


func _pose() -> void:
	var up: float = FLOAT + roundf(sin(_time() * BOB_RATE) * BOB)
	if sitting:
		up = SIT_FLOAT
	var helping: float = _helping()
	var habit: float = _resting_in()
	if helping >= 0.0:
		_show(&"flame", Vector2(0.0, -(up + sin(helping * PI) * FLARE)))
	elif _going() or (habit >= 0.0 and habit < LEAN_UNTIL):
		_show(&"lean", Vector2(0.0, -up))
	elif habit >= 0.0 and habit < DIM_UNTIL:
		_show(&"dim", Vector2(0.0, -up))
	else:
		_show(&"flame", Vector2(0.0, -up))
