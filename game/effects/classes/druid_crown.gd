class_name DruidCrown
extends RefCounted
## The crown of the Druid's Old Oak: clumps of leaves in two rows, as wide as the party it stands
## behind, each kept under the ceiling over it. They come out from the top of the trunk, those in
## the middle first, and are gone in two steps, the topmost first. They glow as they come and as
## light goes through them, and stand calm between ([method paint]).

## How high over the floor the two rows of clumps are, how much higher the middle of each is than
## its ends, about how far apart the clumps of a row stand, and how far one is off that at most.
const LOWER: float = 38.0
const UPPER: float = 48.0
const ARCHES: float = 3.0
const APART: float = 18.0
const ASTRAY: float = 2.5
## The sizes a clump has, at the ends and in the middle of the lower row and of the upper, and how
## much more light each has on it; how many kinds of each there are, and the size of a bud.
const SIZES: Array[int] = [10, 12, 12, 13]
const LIGHT: Array[float] = [-0.07, -0.07, 0.01, 0.01]
const KINDS: int = 3
const BUD: int = 6
## How much wider than high one is.
const WIDER: float = 1.12
## How fast its light changes from pixel to pixel, across and down, in steps of a noise, and how
## many of those a clump is across each way of its middle.
const PATCHES := Vector2(0.34, 0.42)
const STEPS: int = 6
## Seconds a clump takes to come to its place, those in which it is a bud, and those the outermost
## comes after the middle.
const COMES: float = 0.24
const BUDS: float = 0.07
const SPREADS: float = 0.18
## The seconds light takes from the middle to the ends, those a clump glows with it, and those of
## them in which it is bright and a pixel lower.
const LIGHTS: float = 0.12
const GLOWS: float = 0.2
const BRIGHT: float = 0.1
## The seconds from the topmost clump's going to the lowest's, and those it is half there.
const GOES: float = 0.3
const HALF: float = 0.1

## The clumps by size and kind: whole, and with half their pixels gone; and the bud.
static var _whole: Array[DruidStamp] = []
static var _thin: Array[DruidStamp] = []
static var _bud: DruidStamp

## How high over the floor its leaves begin, over the trunk.
var begins: float = UPPER
## Where each clump is, from the trunk's foot, the size and kind it is of, and how far from the
## middle and from the top of the crown it is (0 to 1).
var _places := PackedVector2Array()
var _which := PackedInt32Array()
var _out := PackedFloat32Array()
var _down := PackedFloat32Array()


## Works out its pictures. Call as a drawer is set up.
static func make_ready() -> void:
	if _bud != null:
		return
	for i: int in SIZES.size():
		for kind: int in KINDS:
			var rows: PackedStringArray = _clump(SIZES[i], SIZES[i] * 10 + i * 100 + kind, LIGHT[i])
			_whole.append(_held(rows))
			_thin.append(_held(_thinned(rows)))
	_bud = _held(_clump(BUD, 7, 0.0))


## A crown that reaches [param half] pixels to each side of its trunk, no clump of it over
## [param ceiling], which gives how high over the floor the room is so far from the trunk.
func _init(half: float, salt: int, ceiling: Callable) -> void:
	var lower: int = maxi(roundi((2.0 * half - 20.0) / APART) + 1, 3)
	_lay_row(lower - 1, half - 20.0, UPPER, 3, salt, ceiling)
	_lay_row(lower, half - 10.0, LOWER, 1, salt + 32, ceiling)
	var highest: float = INF
	var lowest: float = -INF
	for place: Vector2 in _places:
		highest = minf(highest, place.y)
		lowest = maxf(lowest, place.y)
	for i: int in _places.size():
		var place: Vector2 = _places[i]
		_out.append(minf(absf(place.x) / half, 1.0))
		_down.append((place.y - highest) / maxf(lowest - highest, 1.0))
		var size: float = SIZES[_which[i] / KINDS]
		var aside: float = minf(absf(place.x) / (size * WIDER), 1.0)
		begins = minf(begins, -place.y - size * sqrt(1.0 - aside * aside))


## [param count] clumps to [param reach] pixels each way, [param high] over the floor, of size
## [param size] in the middle and the one below it at the ends.
func _lay_row(
	count: int, reach: float, high: float, size: int, salt: int, ceiling: Callable
) -> void:
	for i: int in count:
		var share: float = (2.0 * i / (count - 1) - 1.0) if count > 1 else 0.0
		var big: int = size if absf(share) < 0.99 else size - 1
		var x: float = share * reach + (DruidLook.chance(salt, i + 8) - 0.5) * 2.0 * ASTRAY
		var y: float = high + ARCHES * (1.0 - share * share)
		y += (DruidLook.chance(salt, i + 16) - 0.5) * 2.0 * ASTRAY
		var room: float = ceiling.call(x)
		y = minf(y, room - SIZES[big] - 1.0)
		_places.append(Vector2(x, -y).round())
		_which.append(big * KINDS + int(DruidLook.chance(salt, i) * KINDS))


## Paints on [param canvas] for [param look] the clumps of it that glow now, or with [param calm]
## those that do not, its trunk's foot at [param foot], [param since] seconds after it sprouted,
## [param lit] after light last came into it, and [param gone] after it began to go.
func paint(
	look: DruidLook,
	canvas: DrawerCanvas,
	foot: Vector2,
	since: float,
	lit: float,
	gone: float,
	calm: bool
) -> void:
	for i: int in _places.size():
		var came: float = since - _out[i] * SPREADS
		var goes: float = gone - _down[i] * GOES
		var shone: float = lit - _out[i] * LIGHTS
		var glows: bool = came < COMES or (shone >= 0.0 and shone < GLOWS)
		if came < 0.0 or goes >= HALF or glows == calm:
			continue
		var share: float = DruidLook.back_out(came / COMES)
		var place: Vector2 = _places[i]
		var at := Vector2(place.x * share, place.y * (0.85 + 0.15 * share))
		var bright: bool = shone >= 0.0 and shone < BRIGHT
		at.y += 1.0 if bright else 0.0
		var stamp: DruidStamp = _whole[_which[i]]
		if came < BUDS:
			stamp = _bud
		elif goes >= 0.0:
			stamp = _thin[_which[i]]
		var worn: PackedColorArray = look.calm if calm else look.inks
		stamp.paint(canvas, look.bright if bright else worn, foot + at)


## Paints it as the shade of another crown on [param canvas] for [param look]: thin and dark, about
## [param foot]. It reaches out from the trunk at [param trunk] as [param share] goes from 0 to 1,
## and is gone from [param gone] 0 on, the topmost first.
func paint_shade(
	look: DruidLook, canvas: DrawerCanvas, foot: Vector2, share: float, gone: float, trunk: float
) -> void:
	var near: float = INF
	var far: float = 0.0
	for place: Vector2 in _places:
		var off: float = absf(foot.x + place.x - trunk)
		near = minf(near, off)
		far = maxf(far, off)
	var reach: float = lerpf(near, far, share)
	for i: int in _places.size():
		var at: Vector2 = foot + _places[i]
		if absf(at.x - trunk) > reach or gone >= _down[i] * GOES:
			continue
		at.x += posmod(int(at.x + at.y), 2)  # two whose gaps don't meet would be black together
		_thin[_which[i]].paint(canvas, look.shade, at)


## The picture of [param rows], held by its middle.
static func _held(rows: PackedStringArray) -> DruidStamp:
	return DruidStamp.new(rows, Vector2i(rows[0].length(), rows.size()) / 2)


## [param rows] with every other pixel gone, the middle one among them.
static func _thinned(rows: PackedStringArray) -> PackedStringArray:
	var thin := PackedStringArray()
	var middle: int = (rows[0].length() + rows.size()) / 2
	for y: int in rows.size():
		var row: String = rows[y]
		for x: int in range(posmod(y - middle + 1, 2), row.length(), 2):
			row[x] = "."
		thin.append(row)
	return thin


## A clump of leaves [param size] pixels high each way of its middle: dark inside, with patches of
## light, more of them for more [param light], a ragged edge and black round it.
static func _clump(size: int, salt: int, light: float) -> PackedStringArray:
	var half := Vector2i(ceili(size * WIDER) + 1, size + 1)
	var rows := PackedStringArray()
	for y: int in range(-half.y, half.y + 1):
		var down: float = float(y) / size
		var noise: PackedFloat32Array = _noise_along(y * PATCHES.y, salt)
		var row: String = ""
		for x: int in range(-half.x, half.x + 1):
			var off: float = Vector2(x / (size * WIDER), down).length()
			if off > 1.0:
				row += "#" if off <= 1.0 + 1.2 / size else "."
				continue
			var at: float = x * PATCHES.x + STEPS
			var step: int = int(at)
			var patch: float = lerpf(noise[step], noise[step + 1], smoothstep(0.0, 1.0, at - step))
			row += _leaf_at(off, down, patch, light)
		rows.append(row)
	return rows


## The ink [param off] (0 to 1) of the way from the middle of a clump to its edge and [param down]
## of the way to its lowest, where the noise is [param patch].
static func _leaf_at(off: float, down: float, patch: float, light: float) -> String:
	if off > 0.88 and patch < 0.4:
		return "#"
	# Lit from above: its upper edge and the patches there are the brightest.
	patch += light - 0.12 * down
	if patch > 0.86:
		return "O"
	if patch > 0.7 or (off > 0.87 and down < -0.2):
		return "o"
	return "m" if patch > 0.56 or off > 0.87 else "#"


## A share from 0 to 1 that changes smoothly over the plane, [param down] steps from its middle:
## what it is at each whole step across, from [constant STEPS] before the middle on.
static func _noise_along(down: float, salt: int) -> PackedFloat32Array:
	var row: int = salt * 1009 + floori(down)
	var into: float = smoothstep(0.0, 1.0, down - floorf(down))
	var noise := PackedFloat32Array()
	for x: int in range(-STEPS, STEPS + 1):
		noise.append(lerpf(DruidLook.chance(row, x), DruidLook.chance(row + 1, x), into))
	return noise
