class_name ShepherdErrand
extends RefCounted
## An errand that a look of the Shepherd's sends the lamb on ([method lent]): along the floor from
## its place to one stop after another, and home. Where a stop is may be said anew in every frame
## ([member Stop.x]): whoever is met there walks about, or is somebody else by now. It is there on
## the beat all the same, whatever has become of its way, and sets off no sooner than it has to.
## Times are the ages of the act that sends it.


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


## An errand for the lamb of [param act]'s Shepherd, which the act has with the figure from now on
## ([member ClassDrawer.figures]), its dust in the tone of [param look]; null without a lamb.
static func lent(look: ShepherdLook, act: ClassDrawer.Act) -> ShepherdErrand:
	look.drawer.figures.take(act)
	var sprite: CharacterSprite = look.drawer.figures.of(act)
	if sprite == null or sprite.companion == null:
		return null
	var lamb: ShepherdLamb = look.drawer.lamb
	lamb.leave(act.source, sprite)
	lamb.dust = [look.lines.dim, look.lines.colour, look.lines.dim]
	return ShepherdErrand.new(_home_of(sprite))


## Where the middle of the lamb of [param sprite] is when it is in its place.
static func _home_of(sprite: CharacterSprite) -> float:
	return sprite.companion.place().x - ShepherdLamb.NOSE_AHEAD * sprite.seat.facing


## Adds a stop at which it is to be from [param comes] to [param leaves].
func stop(comes: float, leaves: float) -> Stop:
	var added := Stop.new()
	added.x = x
	added.comes = comes
	added.leaves = leaves
	stops.append(added)
	return added


## Moves the lamb that [param act] has from [param drawer] on by [param delta] seconds. False when
## it is home, or the act has it no longer: then it is in its place again.
func go_on(drawer: ShepherdDrawer, act: ClassDrawer.Act, delta: float) -> bool:
	var sprite: CharacterSprite = drawer.figures.of(act)
	if is_home or sprite == null or sprite.companion == null:
		return false
	sprite.companion.take()
	_move(drawer.lamb, act.age, delta, sprite)
	return true


## Moves [param lamb] on by [param delta] seconds to [param now], over the floor its hero, drawn by
## [param sprite], has its feet on: to its next stop, or home.
func _move(lamb: ShepherdLamb, now: float, delta: float, sprite: CharacterSprite) -> void:
	var stands: float = sprite.position.y
	while _next < stops.size() and now >= stops[_next].leaves:
		_next += 1
		_from = INF
	var goes_home: bool = _next >= stops.size()
	var goal: float = _home_of(sprite) if goes_home else stops[_next].x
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
				lamb.looks = sprite.seat.facing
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
