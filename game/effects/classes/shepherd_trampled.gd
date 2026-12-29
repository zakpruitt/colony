class_name ShepherdTrampled
extends RefCounted
## An enemy that the flock runs over ([ShepherdWholeFlock]): it is thrown up at each blow,
## turned over now this way, now that, and is down on its back once the lamb has tripped it up. A
## guardian is too heavy for either: it shudders, and staggers. Times are the ages of the act that
## shows it.

## Thrown up: for how long, and how much of that is over as the blow lands, for it to be seen then;
## how high and how far over, in radians; and how far a heavy one shudders.
const THROWN: float = 0.28
const AT_ONCE: float = 0.03
const HIGH: float = 9.0
const OVER: float = 0.5
const SHUDDERS: float = 1.5
const SHAKES: float = 75.0
## Tripped up: the seconds it takes to go down and to get up again, how far over it is then, and
## how far a heavy one.
const FALLS: float = 0.16
const RISES: float = 0.22
const DOWN: float = 1.4
const STAGGERS: float = 0.12
## What is no lighter than this is heavy ([method ShepherdLook.lightness]).
const HEAVY: float = 0.15

var id: int
## How far its body reaches either side of its feet.
var wide: float = 0.0
## From when to when it is down.
var down: Vector2 = Vector2(INF, INF)

var _look: ShepherdLook
var _light: float
## When it was thrown up last, and which way it turned over then.
var _thrown: float = INF
var _turns: float = 1.0


## Fighter [param who], as [param look] shows it.
func _init(look: ShepherdLook, who: int) -> void:
	id = who
	_look = look
	var sprite: CharacterSprite = look.drawer.world().character(who)
	if sprite != null:
		wide = SpriteBounds.half_width(sprite)
	_light = look.lightness(who)


## A blow throws it up at [param at].
func throw_up(at: float) -> void:
	_thrown = at - AT_ONCE
	_turns = -_turns


## It can stand up again from [param at] on.
func wakes(at: float) -> void:
	down.y = minf(down.y, maxf(at, down.x + FALLS))


## Whether it goes down when it is tripped up, and has been.
func falls() -> bool:
	return down.x < INF and _light > HEAVY


## Whether nothing shows on it at [param now] any more.
func is_up(now: float) -> bool:
	return (down.x == INF or now >= down.y + RISES) and (_thrown == INF or now >= _thrown + THROWN)


## Holds its figure as it is for [param act] in this frame.
func hold(act: ClassDrawer.Act) -> void:
	var now: float = act.age
	var is_heavy: bool = _light <= HEAVY
	var up: float = ShepherdLook.there_and_back((now - _thrown) / THROWN)
	var lies: float = 0.0
	if now >= down.x:
		lies = minf(minf((now - down.x) / FALLS, (down.y + RISES - now) / RISES), 1.0)
	if up <= 0.0 and lies <= 0.0:
		return
	var by := Vector2(0.0, -HIGH * up * _light)
	var turned: float = OVER * _turns * up * _light
	if is_heavy:
		by.x = signf(sin(now * SHAKES)) * SHUDDERS * minf(up * 2.0, 1.0)
	if lies > 0.0:
		turned = lerpf(turned, STAGGERS if is_heavy else DOWN, smoothstep(0.0, 1.0, lies))
	_look.tip_back(act, id, turned, Vector2.ONE, by.round())
