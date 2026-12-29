class_name ShepherdStrike
extends HeroStrike
## The Shepherd's strike: the lamb takes a run at it. It draws back a little with its head down,
## runs past its hero and along the floor kicking up dust, and butts the one its hero strikes,
## leaping at one that floats. It drops back onto its feet, turns round and trots home. When the one
## it runs at falls first, it stops short, and trots home from there.

## How far it draws back before it runs, and how far down its head is then and as it runs.
const DRAWS_BACK: float = 2.0
const NODS: int = 2
## How fast it sets off, as a share of the pace it would run at throughout, and the share of the
## way from which it leaps.
const SETS_OFF: float = 0.4
const LEAPS: float = 0.62
## How far into the body its nose goes, and how high over the floor at one that stands on it.
const INTO: float = 2.0
const BUTTS_AT: float = 2.0
## As it has struck: how far it springs back and how high, and the ticks it takes, one more for
## every so many pixels it falls; at the most this share of its way back.
const SPRINGS_BACK: float = 6.0
const SPRING_HEIGHT: float = 3.0
const RESTS: float = 1.8
const FALLS: float = 20.0
const MOST_REST: float = 0.4
## The way home from which it turns round; from closer by it backs up.
const TURNS_FROM: float = 10.0

var lamb := ShepherdLamb.new()
## How far down its head is.
var nods: int = 0

## Where its nose was in its place as the strike began, and how many bounds it runs in.
var _left: Vector2 = Vector2.ZERO
var _bounds: float = 1.0


func _init() -> void:
	_least_out = 6.0
	_most_back = 11.0
	_swing = {
		&"arm": Vector2(-0.14, 0.52), &"lean": Vector2(-0.04, 0.07), &"shift": Vector2(-0.5, 1.0)
	}


func class_id() -> StringName:
	return &"shepherd"


func setup(stage_of: World) -> void:
	super(stage_of)
	lamb.stand_by(self, _draw_lamb)


func _began() -> void:
	lamb.leave(hero, _world.character(hero))
	_left = _companion_at()
	_bounds = maxf(roundf(absf(_strikes_at().x - _left.x) / ShepherdLamb.RUNS.x), 1.0)


func _is_out() -> bool:
	return true


func _borrow(sprite: CharacterSprite) -> void:
	sprite.companion.take()


func _place() -> void:
	var stands: float = from.y + World.FEET_LIFT.y + lamb.nose.y
	var sets_off := Vector2(_left.x - way * DRAWS_BACK, stands)
	lamb.looks = way
	nods = NODS
	match stage:
		Stage.WINDING:
			var drawn: float = gone_by(began, leaves)
			at = (late if late.is_finite() else _left).lerp(sets_off, drawn)
			nods = roundi(NODS * drawn)
			lamb.stance = ShepherdCompanion.Stance.STANDING
		Stage.OUT:
			var gone: float = gone_by(leaves, lands)
			gone *= lerpf(SETS_OFF, 1.0, gone)
			at = run_at(sets_off, there, gone, LEAPS)
			_bound(gone * _bounds, ShepherdLamb.RUNS.y, ShepherdLamb.DUST)
		Stage.BACK:
			_come_back(stands)
	lamb.put(at, nods)


## Where its nose strikes: low on one that stands, and the middle of one that floats.
func _strikes_at() -> Vector2:
	var side: Vector2 = _near_side(INTO)
	if hover_of(target) == 0.0:
		side.y = foot.y + World.FEET_LIFT.y + lamb.nose.y - BUTTS_AT
	return side


## Puts it on its way back, its nose at row [param stands] when it is on its feet: it springs back
## from the one it struck, or comes down where it is with nobody struck; then it turns round and
## trots home.
func _come_back(stands: float) -> void:
	var springs: float = 0.0 if turned else 1.0
	var down := Vector2(there.x - way * SPRINGS_BACK * springs, stands)
	var rests: float = RESTS + absf(stands - there.y) / FALLS
	rests = lands + minf(rests, (home - lands) * MOST_REST)
	if now < rests:
		var sunk: float = gone_by(lands, rests)
		at = Vector2(lerpf(there.x, down.x, sunk), lerpf(there.y, down.y, sunk * sunk))
		at.y -= sin(sunk * PI) * SPRING_HEIGHT * springs
		lamb.stance = ShepherdCompanion.Stance.GATHERED
		lamb.set_off()
		return
	var stood: Vector2 = _companion_at()
	var long: float = stood.x - down.x
	if absf(long) > TURNS_FROM:
		lamb.looks = signf(long)
	nods = 0
	# It turns about its middle: that is what goes from the one place to the other.
	var gone: float = gone_by(rests, home)
	at = down.lerp(stood, gone)
	at.x += ShepherdLamb.NOSE_AHEAD * (lamb.looks - lerpf(way, _faces(), gone))
	var bounds: float = maxf(roundf(absf(long) / ShepherdLamb.TROTS.x), 1.0)
	_bound(gone * bounds, ShepherdLamb.TROTS.y)


## Lifts it as it is [param gone] bounds into its run, each [param height] high.
func _bound(gone: float, height: float, first: int = ShepherdLamb.DUST_BOUND) -> void:
	at.y -= lamb.bound(Vector2(at.x, from.y - 1.0), gone, height, first)


func _draw_lamb() -> void:
	lamb.paint()


func _end() -> void:
	super()
	lamb.visible = false
