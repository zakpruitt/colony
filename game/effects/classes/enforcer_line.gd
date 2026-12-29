class_name EnforcerLine
extends RefCounted
## Those that the Enforcer takes into the boards. Their fighters are at the wall as the shoulder
## comes; here is where each is drawn until it has got there as well: ahead of the shoulder over the
## ice, and against the glass, narrow and tall, one on top of the other, until it slides down and
## stands before it. One too heavy for that goes as far as the glass, and shudders.
##
## Times are ages of the act that has it. Places are pixels the way the push goes, from the world's
## column 0: a column times [member way].


## One of them.
class One:
	extends RefCounted
	var id: int = -1
	## Where it stood as the shoulder came, where the glass stops it, and where it stands once it is
	## down again.
	var from: float = 0.0
	var seat: float = 0.0
	var stands: float = 0.0
	## Half the width it takes up, and how tall it is.
	var half: float = 0.0
	var tall: float = 0.0
	var heavy: bool = false
	## When it comes off the glass, and when it is nobody's but its own.
	var comes_off: float = INF
	var is_free: float = INF


## How one small enough is drawn against the glass: its share of its width and of its height, how
## far over the ice, and how far it reaches at the most.
const FLAT := Vector2(0.42, 1.5)
const UP: float = 12.0
const REACHES: float = 36.0
const WIDEST: float = 9.0
## Seconds it takes to be flat, to slide down, and to get back to where its fighter is.
const FLATTENS: float = 0.04
const SLIDES: float = 0.4
const GETS_BACK: float = 0.3
## How far apart they stand before the glass, as far as the fight will have them.
const APART: float = Battle.MIN_SPACING * World.TILE
## It takes them this far at least: those already at the glass come off it as far first.
const LEAST: float = 34.0
## How sharply it picks up speed: with those it can throw, and with one it can't.
const PICKS_UP: float = 1.3
const PICKS_UP_HEAVY: float = 2.1
## How far one that is pushed leans over and is lifted, and how much a heavy one shudders.
const LEANS: float = 0.2
const LIFTS: float = 3.0
const SHUDDER: float = 3.0
const SHUDDERS_FOR: float = 0.45

## The way they go: 1 to the right, -1 to the left.
var way: float = 1.0
## The nearest first.
var ones: Array[One] = []
## When the glass stops them.
var stops: float = 0.0


## Another of them, nearer or further than the others: it stands at column [param x], [param half]
## as wide each way as [param tall] it is high; what it holds out to a side takes up no room.
func take(id: int, x: float, half: float, tall: float, heavy: bool) -> void:
	var one := One.new()
	one.id = id
	one.from = x * way
	one.half = half if heavy else minf(half, WIDEST)
	one.tall = tall
	one.heavy = heavy
	var nearer: int = 0
	while nearer < ones.size() and ones[nearer].from < one.from:
		nearer += 1
	ones.insert(nearer, one)


## They all have a place at the glass now, whose near face is in column [param glass]: the furthest
## at the face, and each of the others before it.
func seat_at(glass: float) -> void:
	var face: float = glass * way
	for i: int in range(ones.size() - 1, -1, -1):
		var one: One = ones[i]
		var half: float = _half_at_glass(one)
		one.seat = face - half
		face -= 2.0 * half
	face = glass * way
	for i: int in range(ones.size() - 1, -1, -1):
		ones[i].stands = face - ones[i].half - (ones.size() - 1 - i) * APART


## The one of fighter [param id], or null.
func one_of(id: int) -> One:
	for one: One in ones:
		if one.id == id:
			return one
	return null


## Whether any of them is too heavy to be thrown.
func is_heavy() -> bool:
	for one: One in ones:
		if one.heavy:
			return true
	return false


## Where the near side of them is at [param now], for a shoulder to be against it.
func near_side(now: float) -> float:
	var first: One = ones[0]
	var half: float = first.half
	if now >= stops:
		half = _half_at_glass(first)
	return _front(now) - half - _rebound(now)


## Where [param one] is drawn at [param now], while it is not its own again.
func place(one: One, now: float) -> float:
	if now < stops:
		var gone: float = _gone(now)
		var waits: float = lerpf(one.from, minf(one.from, one.seat), gone)
		var pushed: float = _front(now) + one.seat - ones[0].seat
		return maxf(waits, pushed) - (0.0 if one.heavy else _rebound(now))
	var shudders: float = 0.0
	if one.heavy:
		var left: float = maxf(1.0 - (now - stops) / SHUDDERS_FOR, 0.0)
		shudders = SHUDDER * left * absf(sin((now - stops) * 40.0))
	return lerpf(one.stands, one.seat, flat(one, now)) - shudders


## How flat [param one] is against the glass at [param now], 0 to 1.
func flat(one: One, now: float) -> float:
	if now < stops or one.heavy:
		return 0.0
	if now < one.comes_off:
		return minf((now - stops) / FLATTENS, 1.0)
	return 1.0 - smoothstep(0.0, 1.0, (now - one.comes_off) / SLIDES)


## The share of its width and height that [param one] is drawn at, [param flatness] flat.
static func share_of(one: One, flatness: float) -> Vector2:
	var tall: float = clampf((REACHES - UP) / maxf(one.tall, 1.0), 1.0, FLAT.y)
	return Vector2.ONE.lerp(Vector2(FLAT.x, tall), flatness)


## How far over the ice [param one] is at [param now].
func height(one: One, now: float) -> float:
	if one.heavy:
		return 0.0
	if now >= stops:
		var tall: float = one.tall * share_of(one, 1.0).y
		return clampf(REACHES - tall, 1.0, UP) * flat(one, now)
	return LIFTS * _shoved(one, now)


## How far over backwards [param one] leans at [param now], in radians.
func lean(one: One, now: float) -> float:
	return 0.0 if one.heavy else LEANS * _shoved(one, now)


## Whether [param one] is drawn away from its fighter's place at [param now].
func has(one: One, now: float) -> bool:
	return now < one.is_free + GETS_BACK


## How much of the way back to its fighter's place [param one] has yet to go at [param now], from 1.
func is_held(one: One, now: float) -> float:
	return 1.0 - smoothstep(0.0, 1.0, (now - one.is_free) / GETS_BACK)


## When all of them are their own again.
func ends() -> float:
	var last: float = 0.0
	for one: One in ones:
		last = maxf(last, one.is_free + GETS_BACK)
	return last


## 1 in the middle of the push for one that the shoulder has come to, 0 at its ends and for others.
func _shoved(one: One, now: float) -> float:
	if now >= stops or _front(now) + one.seat - ones[0].seat < one.from:
		return 0.0
	return EnforcerLook.there_and_back(now / stops)


func _gone(now: float) -> float:
	var share: float = clampf(now / stops, 0.0, 1.0)
	return pow(share, PICKS_UP_HEAVY if is_heavy() else PICKS_UP)


## Where the nearest is on its way.
func _front(now: float) -> float:
	return lerpf(ones[0].from, ones[0].seat, _gone(now))


## How far off the glass they have come at [param now], where they had too little way to go.
func _rebound(now: float) -> float:
	var short: float = maxf(LEAST - maxf(ones[0].seat - ones[0].from, 0.0), 0.0)
	return short * EnforcerLook.there_and_back(now / stops)


static func _half_at_glass(one: One) -> float:
	return one.half if one.heavy else maxf(one.half * FLAT.x, 2.0)
