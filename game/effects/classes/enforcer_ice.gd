class_name EnforcerIce
extends Node2D
## Ice of the Enforcer's on the floor's top row: from one pixel on, one way, as long as it is laid.
## It is whole but for its last pixels, which thin out in the world's dither, and glints slide along
## it. Its strike runs its puck along one, and its abilities have one of their own. It is out of the
## glow: so wide a line would light the floor under it.

## Over how many pixels it thins out at its far end.
const THIN: int = 6
## How far apart its glints are, how long each is, and how many pixels they slide in a tick.
const GLINT_EVERY: int = 23
const GLINT: int = 2
const GLINT_PACE: float = 2.0
## How a chip of it falls.
const CHIP_FALL: float = 260.0

## How many pixels of it there are.
var long: int = 0

var _ink := PixelInk.new()
## What it was laid for last: the column it begins in, its row, how far its glints have slid, and
## which way it goes.
var _laid: Vector4i = Vector4i.ZERO
## Its colours, by how many pixels are left of it, and its glints'.
var _tints: PackedColorArray = []
var _hot: Color


## [param painter] is called as it is to be drawn, for whoever does more then than [method paint].
func _init(painter: Callable = Callable()) -> void:
	name = "Ice"
	show_behind_parent = true
	visible = false
	_tints.resize(THIN + 1)
	draw.connect(painter if painter.is_valid() else paint)


## It is laid in the colours of a hero that wears [param worn] from now on.
func dye(worn: DeepglowTone) -> void:
	long = -1
	_hot = worn.hot
	for i: int in _tints.size():
		_tints[i] = EnforcerCompanion.ice_colour(worn, float(i) / THIN * EnforcerCompanion.THICK)


## It lies from pixel [param from] on to the right, for [param way] 1, or to the left, for -1,
## [param length] pixels long, its glints where they are at tick [param now].
func lay(from: Vector2, way: float, length: int, now: float) -> void:
	visible = true
	var slid: int = posmod(roundi(now * GLINT_PACE), GLINT_EVERY)
	var laid := Vector4i(roundi(from.x), roundi(from.y), slid, int(way))
	if laid == _laid and length == long:
		return
	_laid = laid
	long = length
	_ink.clear()
	queue_redraw()
	var solid: int = maxi(long - THIN, 0)
	if solid > 0:
		_lay_run(0, solid, _tints[THIN])
	for i: int in range(solid, long):
		var thick: float = float(long - i) / THIN * EnforcerCompanion.THICK
		if HeroCompanion.dither(_laid.x + _laid.w * i, 0) <= 1.5 * thick:
			_lay_run(i, 1, _tints[long - i])
	for along: int in range(slid, solid - GLINT, GLINT_EVERY):
		_lay_run(along, GLINT, _hot)


func paint() -> void:
	_ink.draw_on(self)


## Its pixels ([method PixelInk.pixels]).
func pixels() -> PackedVector2Array:
	return _ink.pixels()


## [param count] chips of it fly from [param spot] on [param canvas], [param along] the way of what
## struck it there: 1 right, -1 left, 0 for both.
static func chip(
	canvas: DrawerCanvas, spot: Vector2, count: int, along: float, worn: DeepglowTone
) -> void:
	var rng: RandomNumberGenerator = canvas.rng()
	for i: int in count:
		var flung := Vector2(along * rng.randf_range(30.0, 100.0), rng.randf_range(-95.0, -25.0))
		flung.x += rng.randf_range(-25.0, 25.0)
		var lit: Color = worn.hot if i % 2 == 0 else worn.colour
		canvas.spark(spot, flung, lit, rng.randf_range(0.35, 0.7), CHIP_FALL)


## Lays [param length] pixels in [param colour], from the one [param first] on.
func _lay_run(first: int, length: int, colour: Color) -> void:
	var one: int = _laid.x + _laid.w * first
	var other: int = _laid.x + _laid.w * (first + length - 1)
	_ink.run(Vector2(mini(one, other), _laid.y), absi(other - one) + 1, colour)
