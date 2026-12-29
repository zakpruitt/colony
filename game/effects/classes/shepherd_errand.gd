class_name ShepherdErrand
extends RefCounted
## An errand of the Shepherd's lamb: along the floor from its place to one stop after another, and
## home. Where a stop is may be said anew in every frame ([member Stop.x]): whoever is met there
## walks about, or is somebody else by now. It is there on the beat all the same, whatever has
## become of its way, and sets off no sooner than it has to. Times are the ages of the act that
## sends it.


## One stop on its way.
class Stop:
	extends RefCounted
	## Where the middle of the lamb is to be, and which way it looks there: 0 while nobody is met.
	var x: float = 0.0
	var looks: float = 0.0
	## When it is to be there, and when it goes on.
	var comes: float = 0.0
	var leaves: float = 0.0


## The pace it sets off in time for, in pixels a second, that of its way home, and the one from
## which on it runs rather than trots.
const PACE: float = 75.0
const HOMEWARD: float = 115.0
const RUNS_FROM: float = 95.0
## A way no longer than this is a step, not a run.
const STEP: float = 3.0
## The least seconds the way home takes.
const LEAST: float = 0.12
## How high it jumps where it is met.
const JUMPS: float = 3.0

var stops: Array[Stop] = []
## It sets off no sooner than this: it is given something to carry first.
var earliest: float = 0.0
## Where the middle of the lamb is.
var x: float = 0.0
## Whether it is home again.
var is_home: bool = false

## The stop it is on its way to, or at; as many as there are once it goes home.
var _next: int = 0
## When it set off on the way it is on, INF before it has; how many bounds that way takes and how
## long and high they are; and when it is home.
var _from: float = INF
var _bounds: float = 1.0
var _pace: Vector2 = ShepherdLamb.TROTS
var _home_by: float = INF


## Begins at [param place], where the middle of the lamb is at home.
func _init(place: float) -> void:
	x = place


## Adds a stop at which it is to be from [param comes] to [param leaves].
func stop(comes: float, leaves: float) -> Stop:
	var added := Stop.new()
	added.x = x
	added.comes = comes
	added.leaves = leaves
	stops.append(added)
	return added


## Moves [param lamb] on by [param delta] seconds to [param now]: over the floor its hero has its
## feet on, whose row is [param stands], to its next stop, or to [param place], where its middle is
## when it is home, looking as [param faces] says.
func move(
	lamb: ShepherdLamb, now: float, delta: float, stands: float, place: float, faces: float
) -> void:
	while _next < stops.size() and now >= stops[_next].leaves:
		_next += 1
		_from = INF
	var goes_home: bool = _next >= stops.size()
	var goal: float = place if goes_home else stops[_next].x
	if goes_home and _home_by == INF:
		_home_by = now + maxf(absf(goal - x) / HOMEWARD, LEAST)
	var comes: float = _home_by if goes_home else stops[_next].comes
	var way: float = goal - x
	if _from == INF and (goes_home or now >= maxf(comes - absf(way) / PACE, earliest)):
		_set_off(lamb, now, comes, absf(way))
	var lifted: float = 0.0
	if _from < INF and now < comes:
		x += way * clampf(delta / (comes - now + delta), 0.0, 1.0)
		if absf(way) > 1.0:
			lamb.looks = signf(way)
		var gone: float = (now - _from) / maxf(comes - _from, 0.001)
		if _bounds > 0.0:
			var nose := Vector2(x + lamb.looks * ShepherdLamb.NOSE_AHEAD, stands - 1.0)
			lifted = lamb.bound(nose, gone * _bounds, _pace.y)
	else:
		lamb.stance = ShepherdCompanion.Stance.STANDING
		if now >= comes:
			x = goal
			is_home = goes_home
			if goes_home:
				lamb.looks = faces
			elif stops[_next].looks != 0.0:
				lamb.looks = stops[_next].looks
				var stood: float = (now - comes) / maxf(stops[_next].leaves - comes, 0.001)
				lifted = roundf(JUMPS * sin(PI * clampf(stood, 0.0, 1.0)))
	var up: float = stands + World.FEET_LIFT.y + lamb.nose.y - lifted
	lamb.put(Vector2(x + lamb.looks * ShepherdLamb.NOSE_AHEAD, up))


## It sets off at [param now] on a way of [param long] pixels, to be there at [param comes].
func _set_off(lamb: ShepherdLamb, now: float, comes: float, long: float) -> void:
	_from = now
	var fast: float = long / maxf(comes - now, 0.001)
	_pace = ShepherdLamb.RUNS if fast >= RUNS_FROM else ShepherdLamb.TROTS
	_bounds = maxf(roundf(long / _pace.x), 1.0) if long > STEP else 0.0
	lamb.set_off()
