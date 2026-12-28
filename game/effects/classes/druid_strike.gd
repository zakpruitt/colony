extends HeroStrike
## The Druid's strike: it swings its log over its head through a green arc and down on the one it
## strikes; from further off the arc flies on to them, or goes out where it is when they fall first.
## A hurt friend gets it on the head the same way: the friend is squashed for a moment, and leaves
## fly.

const ARM: StringName = &"arm"
const SHOULDER := Vector2(18, 16)
## The arc about the shoulder: how far off it is, inside and outside, and from where to where it is
## swept, in degrees.
const RADII: Vector2 = Vector2(21, 24)
const SWEEP: Vector2 = Vector2(-70, 100)
## The ticks its head takes to come down, and its tail to follow; the share of the sweep its tail
## has done while it flies on to somebody further off.
const DOWN: float = 1.5
const FADES: float = 2.5
const FLYING_TAIL: float = 0.4
## The figure's swing begins this many ticks before the arc is down.
const EARLY: float = 0.75
## On a friend: how far over the head's middle the arc comes down, how much wider and lower the
## friend is, how many times it springs back, and in how many ticks.
const ON_HEAD: float = 4.0
const SQUASHED: Vector2 = Vector2(0.18, -0.22)
const SPRINGS: float = 1.5
const SPRINGS_FOR: float = 8.0
## The leaves that fly from the friend's head: how many, how fast at the most, to the sides and up,
## how they fall and how many seconds they last.
const LEAVES: int = 8
const LEAF_SPEED: Vector2 = Vector2(30, 38)
const LEAF_FALL: float = 46.0
const LEAF_LIFE: float = 1.1

## How far the arc has flown from where its hero swung it, once it is down, and the share of its
## sweep that brings it down: less on the head of a friend close by.
var _flies: Vector2 = Vector2.ZERO
var _comes_down: float = 1.0
## Where the middle of the arc is, and the shares of the sweep it is lit from and to.
var _middle: Vector2 = Vector2.ZERO
var _lit: Vector2 = Vector2.ZERO
## Where its hero's feet were as the arc came down: it stays there when they walk on.
var _stood: Vector2 = Vector2.ZERO
## Whether the one it strikes is a friend, and one whose figure no look has.
var _mends: bool = false
var _squashes: bool = false


func _init() -> void:
	_know_arc(RADII, SWEEP)
	_least_out = DOWN
	_most_back = FADES
	_swing = {
		&"arm": Vector2(-2.09, 1.12), &"lean": Vector2(-0.12, 0.16), &"shift": Vector2(-2.5, 5.0)
	}


func class_id() -> StringName:
	return &"druid"


func _began() -> void:
	_stood = from
	_mends = _world.simulation.party.hero(target) != null
	_most_back = SPRINGS_FOR if _mends else FADES


func _falls_on() -> float:
	return minf(leaves + DOWN, lands) - EARLY


func advance(delta: float, tick: float) -> void:
	super(delta, tick)
	var friend: CharacterSprite = _world.character(target) if _mends else null
	_squashes = friend != null and not friend.loans.is_lent()


func _borrow(_sprite: CharacterSprite) -> void:
	if _squashes and stage == Stage.BACK and not turned:
		var gone: float = gone_by(lands, lands + SPRINGS_FOR)
		var pressed: float = sin(gone * TAU * SPRINGS) * (1.0 - gone)
		_world.character(target).loans.squeeze(Vector2.ONE + SQUASHED * pressed)


func _place() -> void:
	if turned:
		return  # it goes out where it is
	if now < lands:
		_stood = from
	var shoulder: Vector2 = on_figure(ARM, SHOULDER) + _stood - from
	var strikes: Vector2 = head_of(target) + Vector2(0, ON_HEAD) if _mends else mark
	_comes_down = 1.0
	if _mends:
		var over: float = rad_to_deg(
			asin(clampf((strikes.x - shoulder.x) * way / RADII.y, 0.0, 1.0))
		)
		if over < 90.0:
			_comes_down = inverse_lerp(SWEEP.x, SWEEP.y, over)
	_flies = strikes - shoulder - _arm_at(_comes_down)
	if _flies.x * way < 0.0:
		_flies.x = 0.0  # close by: the arc comes down on it, and past it
	_middle = shoulder + _flies * gone_by(leaves, lands)
	_lit = Vector2(_tail(), _head())
	at = _middle + _arm_at(_lit.y)


## Where from the shoulder the log's end is with [param share] of the sweep behind it.
func _arm_at(share: float) -> Vector2:
	var angle: float = deg_to_rad(lerpf(SWEEP.x, SWEEP.y, share))
	return Vector2(sin(angle) * way, -cos(angle)) * RADII.y


func _struck(event: SimEvent) -> void:
	if event.kind != SimEvent.Kind.HEALED:
		return
	var top: Vector2 = head_of(target)
	for i: int in LEAVES:
		var flung := Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, -0.4)) * LEAF_SPEED
		var lit: Color = tone().hot if i % 3 == 0 else tone().colour
		spark(top, flung, lit, _rng.randf_range(0.6, 1.0) * LEAF_LIFE, LEAF_FALL)


## How much of its sweep the arc's head has done, and its tail.
func _head() -> float:
	return DrawerMath.ease_out(gone_by(leaves, minf(leaves + DOWN, lands))) * _comes_down


func _tail() -> float:
	if now < lands:
		return FLYING_TAIL * gone_by(leaves + DOWN, lands)
	var left: float = FLYING_TAIL if lands - leaves > DOWN else 0.0
	return lerpf(left, _comes_down, gone_by(lands, lands + FADES))


func _draw_strike() -> void:
	if stage == Stage.WINDING:
		return
	var tail: float = lerpf(_lit.x, _lit.y, gone_by(lands, home)) if turned else _lit.x
	_smear(_middle, RADII, SWEEP, tail, _lit.y)
