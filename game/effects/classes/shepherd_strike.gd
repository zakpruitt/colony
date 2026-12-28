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
## How long a bound is as it runs, in pixels, and as it trots home, and how high each is.
const BOUND: float = 22.0
const BOUND_HEIGHT: float = 4.0
const TROT: float = 13.0
const TROT_HEIGHT: float = 2.0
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
## How far its nose is ahead of the middle of it, about which it turns round, and the way home from
## which it does; from closer by it backs up.
const NOSE_AHEAD: float = 4.0
const TURNS_FROM: float = 10.0
## The dust: the flecks as it sets off and as it begins each bound after; from how far behind its
## nose, and how they fly and fall.
const DUST: int = 6
const DUST_BOUND: int = 4
const HIND: float = 7.0
const DUST_AWAY: Vector2 = Vector2(6.0, 34.0)
const DUST_UP: Vector2 = Vector2(18.0, 54.0)
const DUST_LIFE: Vector2 = Vector2(0.3, 0.6)
const DUST_FALL: float = 120.0

## The lamb, on a canvas of its own in its hero's material, and how far down its head is.
var lamb: Node2D
var nods: int = 0

var _stance: ShepherdCompanion.Stance = ShepherdCompanion.Stance.STANDING
## How it holds its legs and its head in the picture its canvas has: that is drawn anew when they
## change, and moves with it until then.
var _drawn: Vector2i = Vector2i.ZERO
## Where its nose was in its place as the strike began, and where it is from its hero's feet.
var _left: Vector2 = Vector2.ZERO
var _nose: Vector2 = Vector2.ZERO
## How many bounds it runs in, and how many of those of the way it is on it has begun.
var _bounds: float = 1.0
var _begun: int = 0
## 1 when it looks right, -1 left.
var _looks: float = 1.0
## The colours of the ground it kicks up, by the area's id.
var _grounds: Dictionary[StringName, PackedColorArray] = {}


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
	lamb = Node2D.new()
	lamb.name = "Lamb"
	lamb.show_behind_parent = true
	lamb.visibility_layer = visibility_layer
	lamb.visible = false
	lamb.draw.connect(_draw_lamb)
	add_child(lamb)
	for area: StringName in Content.area_ids():
		var ground: PackedColorArray = []
		for named: StringName in AmbienceAir.TABLE[ZoneLook.of(area, 1).band][AmbienceAir.GROUND]:
			ground.append(Deepglow.colour(named))
		_grounds[area] = ground


func _began() -> void:
	var sprite: CharacterSprite = _world.character(hero)
	lamb.material = sprite.look.figure
	_nose = (sprite.companion as ShepherdCompanion).nose()
	_left = _companion_at()
	_bounds = maxf(roundf(absf(_strikes_at().x - _left.x) / BOUND), 1.0)
	_begun = 0
	_drawn.x = -1


func _is_out() -> bool:
	return true


func _borrow(sprite: CharacterSprite) -> void:
	sprite.companion.take()


func _place() -> void:
	var stands: float = from.y + World.FEET_LIFT.y + _nose.y
	var sets_off := Vector2(_left.x - way * DRAWS_BACK, stands)
	_looks = way
	nods = NODS
	match stage:
		Stage.WINDING:
			var drawn: float = gone_by(began, leaves)
			at = (late if late.is_finite() else _left).lerp(sets_off, drawn)
			nods = roundi(NODS * drawn)
			_stance = ShepherdCompanion.Stance.STANDING
		Stage.OUT:
			var gone: float = gone_by(leaves, lands)
			gone *= lerpf(SETS_OFF, 1.0, gone)
			at = run_at(sets_off, there, gone, LEAPS)
			_bound(gone * _bounds, BOUND_HEIGHT)
		Stage.BACK:
			_come_back(stands)
	lamb.visible = true
	lamb.position = (at - Vector2(_looks * _nose.x, _nose.y)).round()
	lamb.scale.x = _looks
	var held := Vector2i(_stance, nods)
	if held != _drawn:
		_drawn = held
		lamb.queue_redraw()


## Where its nose strikes: low on one that stands, and the middle of one that floats.
func _strikes_at() -> Vector2:
	var side: Vector2 = _near_side(INTO)
	if hover_of(target) == 0.0:
		side.y = foot.y + World.FEET_LIFT.y + _nose.y - BUTTS_AT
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
		_stance = ShepherdCompanion.Stance.GATHERED
		_begun = 0
		return
	var stood: Vector2 = _companion_at()
	var long: float = stood.x - down.x
	if absf(long) > TURNS_FROM:
		_looks = signf(long)
	nods = 0
	# It turns about its middle: that is what goes from the one place to the other.
	var gone: float = gone_by(rests, home)
	at = down.lerp(stood, gone)
	at.x += NOSE_AHEAD * (_looks - lerpf(way, _faces(), gone))
	_bound(gone * maxf(roundf(absf(long) / TROT), 1.0), TROT_HEIGHT)


## Lifts it as it is [param gone] bounds into its run, each [param height] high, and has it kick up
## dust as it begins one.
func _bound(gone: float, height: float) -> void:
	var lifted: float = roundf(height * sin(PI * fposmod(gone, 1.0)))
	at.y -= lifted
	_stance = ShepherdCompanion.Stance.GATHERED
	if lifted >= ceilf(height * 0.5):
		_stance = ShepherdCompanion.Stance.STRETCHED
	if gone >= _begun:
		_kick(DUST if _begun == 0 and stage == Stage.OUT else DUST_BOUND)
		_begun = floori(gone) + 1


## Kicks up [param count] flecks of the ground behind it, one in two of them two pixels wide.
func _kick(count: int) -> void:
	var ground: PackedColorArray = _grounds[_world.labyrinth_view.area]
	for i: int in count:
		var away: float = _rng.randf_range(DUST_AWAY.x, DUST_AWAY.y)
		var flung := Vector2(-_looks * away, -_rng.randf_range(DUST_UP.x, DUST_UP.y))
		var tint: Color = ground[i % ground.size()]
		var spot := Vector2(at.x - _looks * HIND, from.y - 1.0)
		var life: float = _rng.randf_range(DUST_LIFE.x, DUST_LIFE.y)
		for wide: int in 1 + i % 2:
			spark(spot + Vector2(wide, 0.0), flung, tint, life, DUST_FALL)


func _draw_lamb() -> void:
	var sprite: CharacterSprite = _world.character(hero)
	if sprite != null and sprite.companion != null:
		(sprite.companion as ShepherdCompanion).draw_on(lamb, _stance, Vector2.ZERO, nods)


func _end() -> void:
	super()
	lamb.visible = false
