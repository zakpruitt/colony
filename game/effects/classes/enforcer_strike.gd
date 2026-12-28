class_name EnforcerStrike
extends HeroStrike
## The Enforcer's strike: ice runs out over the floor to the one it strikes, and with a flick of the
## wrists the puck is off along it. It hits, drops back onto the ice and finds its own way home
## under the stick, the ice melting behind it.

## Where the puck lies as the stick is drawn back, from the floor's row under its hero: its two rows
## of pixels stand on the floor.
const LIES: Vector2 = Vector2(12, -2)
## The share of the way out from which it leaves the floor, and how far into the body it goes.
const LEAPS: float = 0.6
const INTO: float = 3.0
## On its way back: the share of it that is a hop off the one it struck, how high that is, and how
## far back it comes down, at the most and as a share of the way.
const HOP: float = 0.35
const HOP_HEIGHT: float = 7.0
const HOP_BACK: float = 22.0
const HOP_SHARE: float = 0.5
## Its track: how many pixels of it are lit behind the puck, one and one not.
const TRACK: int = 12
## The ice: how far before its hero it begins, under what its hero stands on, how far past the
## other's feet it goes, and over how many pixels it thins out there.
const ICE_FROM: float = 10.0
const ICE_PAST: float = 8.0
const ICE_THIN: int = 6
## Behind the puck on its way home, the ice is there for this many pixels more.
const ICE_BEHIND: float = 8.0
## How far apart its glints are, how long each is, and how many pixels they slide in a tick.
const GLINT_EVERY: int = 23
const GLINT: int = 2
const GLINT_PACE: float = 2.0
## The chips that fly as the stick hits and as the puck comes down, and how they fall.
const CHIPS: int = 6
const CHIPS_DOWN: int = 3
const CHIP_FALL: float = 260.0

## The ice, on the floor's top row, in the world's pixels.
var ice := PixelInk.new()

var _ice_canvas: Node2D
## How the ice was laid last: the column it begins in and its row, how long it is and how far its
## glints have slid.
var _laid: Vector4i = Vector4i.ZERO
## Its colours, by how many pixels are left of it: thinner and thinner over the last ICE_THIN.
var _tints: PackedColorArray = []
## Where the puck set off from, and whether it has come down again.
var _left: Vector2 = Vector2.ZERO
var _is_down: bool = false


func _init() -> void:
	_tints.resize(ICE_THIN + 1)
	_most_back = 10.0
	_swing = {
		&"weapon": Vector2(0.59, -0.7), &"lean": Vector2(-0.07, 0.14), &"shift": Vector2(-2.0, 4.0)
	}


func class_id() -> StringName:
	return &"enforcer"


func setup(stage_of: World) -> void:
	super(stage_of)
	_ice_canvas = Node2D.new()  # out of the glow: so wide a line would light the floor under it
	_ice_canvas.name = "Ice"
	_ice_canvas.show_behind_parent = true
	_ice_canvas.visible = false
	_ice_canvas.draw.connect(func() -> void: ice.draw_on(_ice_canvas))
	add_child(_ice_canvas)


func _began() -> void:
	_left = companion_pixel()
	_is_down = false
	_laid.z = -1
	for i: int in _tints.size():
		var thick: float = float(i) / ICE_THIN * EnforcerCompanion.THICK
		_tints[i] = EnforcerCompanion.ice_colour(tone(), thick)


func _threw() -> void:
	_chip(_lies(), CHIPS, way)


func _borrow(sprite: CharacterSprite) -> void:
	sprite.companion.take()


## The pixel that the puck lies on before the stick hits it.
func _lies() -> Vector2:
	return from + Vector2(LIES.x * way, LIES.y)


func _place() -> void:
	var there: Vector2 = near_side(INTO)
	match stage:
		Stage.WINDING:
			at = _left.lerp(_lies(), minf(gone_by(began, leaves) * 2.0, 1.0))
		Stage.OUT:
			at = run_at(_lies(), there, gone_by(leaves, lands), LEAPS)
		Stage.BACK:
			at = _come_back(there, gone_by(lands, home))
	_lay_ice()


## Where the puck is with [param gone] of its way back from [param there] behind it.
func _come_back(there: Vector2, gone: float) -> Vector2:
	var stick: Vector2 = companion_pixel()
	var hop: float = minf(HOP_BACK, absf(there.x - stick.x) * HOP_SHARE)
	var lands_at := Vector2(there.x - way * hop, from.y + LIES.y)
	if gone >= HOP:
		if not _is_down:
			_is_down = true
			_chip(lands_at, CHIPS_DOWN, 0.0)
		return lands_at.lerp(stick, inverse_lerp(HOP, 1.0, gone))
	var hopped: float = gone / HOP
	return there.lerp(lands_at, hopped) - Vector2(0.0, sin(hopped * PI) * HOP_HEIGHT)


## Chips of ice fly from [param spot], [param along] the way the puck goes.
func _chip(spot: Vector2, count: int, along: float) -> void:
	for i: int in count:
		var flung := Vector2(along * _rng.randf_range(30.0, 100.0), _rng.randf_range(-95.0, -25.0))
		flung.x += _rng.randf_range(-25.0, 25.0)
		var lit: Color = tone().hot if i % 2 == 0 else tone().colour
		spark(spot, flung, lit, _rng.randf_range(0.35, 0.7), CHIP_FALL)


## Lays the ice from its hero as far as it has run out, or as the puck, on its way home, has left
## of it.
func _lay_ice() -> void:
	var begins: float = from.x + way * ICE_FROM
	var whole: float = maxf((foot.x - begins) * way + ICE_PAST, 0.0)
	var long: int = roundi(whole * gone_by(began, leaves))
	if stage == Stage.BACK and _is_down:
		long = roundi(minf(whole, maxf((at.x - begins) * way, 0.0) + ICE_BEHIND))
	var slid: int = posmod(roundi(now * GLINT_PACE), GLINT_EVERY)
	_ice_canvas.visible = true
	var laid := Vector4i(_ice_column(0), roundi(from.y), long, slid)
	if laid == _laid:
		return
	_laid = laid
	ice.clear()
	_ice_canvas.queue_redraw()
	var solid: int = maxi(long - ICE_THIN, 0)
	if solid > 0:
		_run_ice(0, solid, _tints[ICE_THIN])
	for i: int in range(solid, long):
		var thick: float = float(long - i) / ICE_THIN * EnforcerCompanion.THICK
		if HeroCompanion.dither(_ice_column(i), 0) <= 1.5 * thick:
			_run_ice(i, 1, _tints[long - i])
	for along: int in range(slid, solid - GLINT, GLINT_EVERY):
		_run_ice(along, GLINT, tone().hot)


## The world's column of the ice's pixel [param along], counted from its hero.
func _ice_column(along: int) -> int:
	return roundi(from.x + way * (ICE_FROM + along))


## Lays [param length] pixels of ice in [param colour] on the floor's top row, from the one
## [param first] on.
func _run_ice(first: int, length: int, colour: Color) -> void:
	var one: int = _ice_column(first)
	var other: int = _ice_column(first + length - 1)
	ice.run(Vector2(mini(one, other), from.y), absi(other - one) + 1, colour)


func _end() -> void:
	super()
	_ice_canvas.visible = false


func _draw_strike() -> void:
	var worn: DeepglowTone = tone()
	var middle := Vector2i(at.round())
	if stage != Stage.WINDING:
		_draw_track(worn)
	px_rect(Rect2i(middle.x - 1, middle.y, 3, 1), worn.hot)
	px_rect(Rect2i(middle.x - 1, middle.y + 1, 3, 1), Color(worn.colour * 0.5, 1.0))


## The puck's track behind it: one pixel lit and one not, the nearest the brightest.
func _draw_track(worn: DeepglowTone) -> void:
	var behind: float = -way if stage == Stage.OUT else way
	var first: float = from.x + LIES.x * way if stage == Stage.OUT else near_side(INTO).x
	for i: int in range(2, TRACK + 2, 2):
		var x: float = at.x + behind * i
		if (x - first) * behind > 0.0:
			return
		var lit: Color = worn.hot if i <= 4 else (worn.colour if i <= 8 else worn.dim)
		px(Vector2(x, at.y), lit)
