class_name EnforcerStrike
extends HeroStrike
## The Enforcer's strike: ice runs out over the floor to the one it strikes, and with a flick of the
## wrists the puck is off along it. It hits, drops back onto the ice and finds its own way home
## under the stick, the ice melting behind it. When the one it is meant for falls first, it slides
## home from where it is.

## The share of the way out from which it leaves the floor, and how far into the body it goes.
const LEAPS: float = 0.6
const INTO: float = 3.0
## On its way back: the share of it that is a hop off the one it struck, how high that is, and how
## far back it comes down, at the most and as a share of the way.
const HOP: float = 0.35
const HOP_HEIGHT: float = 7.0
const HOP_BACK: float = 22.0
const HOP_SHARE: float = 0.5
## The ice: how far before its hero it begins, under what its hero stands on, and how far past the
## other's feet it goes.
const ICE_FROM: float = 10.0
const ICE_PAST: float = 8.0
## Behind the puck on its way home, the ice is there for this many pixels more.
const ICE_BEHIND: float = 8.0
## The chips that fly as the stick hits and as the puck comes down.
const CHIPS: int = 6
const CHIPS_DOWN: int = 3

var ice := EnforcerIce.new(_draw_ice)

## Where the puck was as the strike began, and whether it is down on the ice again.
var _left: Vector2 = Vector2.ZERO
var _is_down: bool = false
## How much ice there was as the strike began, or as it lost its point.
var _iced: float = 0.0


func _init() -> void:
	_most_back = 10.0
	_swing = {
		&"weapon": Vector2(0.59, -0.7), &"lean": Vector2(-0.07, 0.14), &"shift": Vector2(-2.0, 4.0)
	}


func class_id() -> StringName:
	return &"enforcer"


func setup(stage_of: World) -> void:
	super(stage_of)
	add_child(ice)


func _began() -> void:
	_left = late if late.is_finite() else _companion_pixel()
	_is_down = false
	_iced = 0.0
	if late.is_finite() and (late.x - from.x) * way > 0.0:
		_iced = ice.long  # it lies this way still
	ice.dye(tone())


func _threw() -> void:
	EnforcerIce.chip(self, _lies(), CHIPS, way, tone())


func _lost() -> void:
	_iced = ice.long


func _is_out() -> bool:
	return true


func _strikes_at() -> Vector2:
	return _near_side(INTO)


func _borrow(sprite: CharacterSprite) -> void:
	sprite.companion.take()


## The pixel that the puck lies on before the stick hits it.
func _lies() -> Vector2:
	return from + Vector2(EnforcerPuck.LIES.x * way, EnforcerPuck.LIES.y)


func _place() -> void:
	match stage:
		Stage.WINDING:
			var drawn: float = gone_by(began, leaves)
			at = _left.lerp(_lies(), drawn if late.is_finite() else minf(drawn * 2.0, 1.0))
		Stage.OUT:
			at = run_at(_lies(), there, gone_by(leaves, lands), LEAPS)
		Stage.BACK:
			at = _come_back(gone_by(lands, home))
	_lay_ice()


## Where the puck is with [param gone] of its way back behind it: it hops off the one it struck, or
## drops from where it is, and slides on.
func _come_back(gone: float) -> Vector2:
	var stick: Vector2 = _companion_pixel()
	var floor_at: float = from.y + EnforcerPuck.LIES.y
	var hop: float = minf(HOP_BACK, absf(there.x - stick.x) * HOP_SHARE)
	var lands_at := Vector2(move_toward(there.x, stick.x, hop), floor_at)
	if gone >= HOP:
		if not _is_down:
			_is_down = true
			if not turned or there.y < floor_at:
				EnforcerIce.chip(self, lands_at, CHIPS_DOWN, 0.0, tone())
		return lands_at.lerp(stick, inverse_lerp(HOP, 1.0, gone))
	var hopped: float = gone / HOP
	var high: float = 0.0 if turned else HOP_HEIGHT
	return there.lerp(lands_at, hopped) - Vector2(0.0, sin(hopped * PI) * high)


## How long the ice is from its hero on: as far as it has run out, or as the puck, on its way home,
## has left of it. What there was as the strike began or lost its point melts back to the puck.
func _ice_long() -> int:
	var begins: float = from.x + way * ICE_FROM
	var whole: float = maxf((foot.x - begins) * way + ICE_PAST, 0.0)
	var behind: float = maxf((at.x - begins) * way, 0.0) + ICE_BEHIND
	if turned:
		return roundi(lerpf(_iced, behind, gone_by(lands, home)))
	if stage == Stage.BACK and _is_down:
		return roundi(minf(whole, behind))
	var run: float = gone_by(began, leaves)
	return roundi(maxf(whole * run, lerpf(_iced, behind, run) if _iced > 0.0 else 0.0))


## Lays the ice as long as it is by now.
func _lay_ice() -> void:
	ice.lay(Vector2(from.x + way * ICE_FROM, from.y), way, _ice_long(), now)


func _draw_ice() -> void:
	ice.paint()


func _end() -> void:
	super()
	ice.visible = false


func _draw_strike() -> void:
	var worn: DeepglowTone = tone()
	if stage != Stage.WINDING:
		var first: float = _lies().x if stage == Stage.OUT else there.x
		EnforcerPuck.paint_track(self, at, first, worn)
	EnforcerPuck.paint(self, at, worn)
