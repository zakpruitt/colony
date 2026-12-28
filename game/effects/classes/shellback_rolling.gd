class_name ShellbackRolling
extends ShellbackLook.Closed
## The way the closed shell of one Rollout rolls: back a little, then through the middle of the
## enemies as each of its blows lands, to the end of the fight between two of them, and home. A
## third blow has it go out once more in bounces, each higher than the last, and fly home in an arc.
##
## It is worked out from the seconds of the blows alone ([method place]), so it is where it should
## be whatever the frames are. Times are game seconds after the use, places pixels.

## How far it rolls back before it goes, and until what share of the way to its first blow.
const WINDS_BACK: float = 8.0
const WOUND: float = 0.45
## It crosses the middle of the enemies no slower than this, in pixels a second, so that the end of
## the fight may have it for a moment; and that middle is no nearer to it than so many pixels.
const PACE: float = 260.0
const LEAST: float = 36.0
## Seconds it takes home from its last blow, and how high it hops over the stones as it rolls.
const HOMEWARD: float = 0.4
const JOLTS: float = 1.5
const JOLTING: float = 13.0
## Going out once more: how high each bounce is; and home, the seconds of the arc and its height.
const BOUNCES: Array[float] = [6.0, 13.0, 21.0]
const FLIES: float = 0.5
const ARC: float = 36.0

## When its blows land.
var blows := PackedFloat32Array()
## Where it sets off, where the middle of the enemies is and where the fight ends.
var start: float = 0.0
var middle: float = 0.0
var end: float = 0.0
## Its hero's place, as that is now.
var home: float = 0.0
## True with Rolling Faster.
var blurred: bool = false


## Its way for blows at [param at], setting off from [param from] through [param through] to
## [param to].
func plan(at: PackedFloat32Array, from: float, through: float, to: float) -> void:
	blows = at
	start = from
	home = from
	var way: float = signf(to - from)
	middle = through if (through - from) * way > LEAST else from + LEAST * way
	end = to if (to - middle) * way > 0.0 else middle


## Where it is [param since] seconds after the use: along the floor (x), and how high over it (y).
func place(since: float) -> Vector2:
	if since < blows[0]:
		var share: float = maxf(since, 0.0) / blows[0]
		var back: float = WINDS_BACK * sin(PI * minf(share / WOUND, 1.0)) * signf(middle - start)
		return Vector2(lerpf(start, middle, share * share) - back, _jolt(since))
	var last: float = blows[mini(1, blows.size() - 1)]
	if since < last:
		var share: float = (since - blows[0]) / (last - blows[0])
		var out: float = minf((1.0 - absf(share * 2.0 - 1.0)) * _hurry(last - blows[0]), 1.0)
		return Vector2(lerpf(middle, end, out), _jolt(since))
	if blows.size() < 3:
		var share: float = DrawerMath.ease_out((since - last) / HOMEWARD)
		return Vector2(lerpf(middle, home, share), _jolt(since))
	if since < blows[2]:
		var turned: float = (since - last) / (blows[2] - last) * 2.0 - 1.0
		return Vector2(lerpf(home, middle, turned * turned), _bounce(since))
	var wall: float = at_wall()
	if since < wall:
		var share: float = (since - blows[2]) / (wall - blows[2])
		return Vector2(lerpf(middle, end, share), _bounce(since))
	var flown: float = minf((since - wall) / FLIES, 1.0)
	return Vector2(lerpf(end, home, flown), ARC * 4.0 * flown * (1.0 - flown))


## When it is home again.
func at_home() -> float:
	return blows[1] + HOMEWARD if blows.size() < 3 else at_wall() + FLIES


## When it comes to the end of the fight the first time; with [param again] the last.
func at_end() -> float:
	var between: float = blows[1] - blows[0]
	return blows[0] + between * 0.5 / _hurry(between)


## When it strikes the end of the fight as it goes out once more.
func at_wall() -> float:
	return blows[2] + maxf(absf(end - middle) / PACE, 0.15)


## The seconds at which it comes down as it goes out once more.
func thuds() -> PackedFloat32Array:
	if blows.size() < 3:
		return []
	var out: float = (blows[1] + blows[2]) * 0.5
	return [(out + blows[2]) * 0.5, blows[2], at_wall()]


## How much faster it goes out and back again within [param seconds] than it had to.
func _hurry(seconds: float) -> float:
	return maxf(PACE * seconds * 0.5 / maxf(absf(end - middle), 1.0), 1.0)


static func _jolt(since: float) -> float:
	return JOLTS * absf(sin(JOLTING * since))


## How high it is on its way out once more: nothing until it sets off.
func _bounce(since: float) -> float:
	var from: float = (blows[1] + blows[2]) * 0.5
	var down: PackedFloat32Array = thuds()
	for i: int in down.size():
		if since < down[i]:
			var share: float = maxf(since - from, 0.0) / (down[i] - from)
			return BOUNCES[i] * 4.0 * share * (1.0 - share)
		from = down[i]
	return 0.0
