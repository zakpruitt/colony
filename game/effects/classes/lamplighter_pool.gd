class_name LamplighterPool
extends RefCounted
## The light that stands over a lit place on the floor, thinned out in the world's dither: a dome of
## it, in [constant SIZES], and a beam that falls from over a head. All of them are worked out once,
## before any fight ([method work_out]): for each place in the dither that their middle can stand
## at, and at each step of their shimmer.

## How far each dome goes to either side, in pixels; it is one higher than that.
const SIZES: Array[int] = [6, 13, 20, 25, 29]
## The beam: half as wide as it is at the top and on the floor, and its height.
const BEAM_TOP: float = 3.0
const BEAM_FOOT: float = 19.0
const BEAM_TALL: int = 46
## How many steps the shimmer has, and how much weaker the light is where it is weakest.
const SHIMMERS: int = 3
const WEAKER: float = 0.3
## The share of its pixels that are lit on the floor itself, of a dome and of the beam, and of the
## beam at its top.
const DENSE: float = 0.62
const BEAM_DENSE: float = 0.5
const BEAM_THIN: float = 0.16

static var _domes: Array[PixelInk] = []
static var _beams: Array[PixelInk] = []


## Works all of them out, the first time it is called.
static func work_out() -> void:
	if not _beams.is_empty():
		return
	for size: int in SIZES:
		for shimmer: int in SHIMMERS:
			for column: int in 4:
				_domes.append(_dome(size, shimmer, column))
	for shimmer: int in SHIMMERS:
		for column: int in 4:
			_beams.append(_beam(shimmer, column))


## The dome of the [param size]th of [constant SIZES] over column [param x], its foot on the row
## over 0, at step [param shimmer].
static func dome(size: int, x: int, shimmer: int) -> PixelInk:
	return _domes[(size * SHIMMERS + posmod(shimmer, SHIMMERS)) * 4 + posmod(x, 4)]


## The largest of [constant SIZES] that goes no further than [param half] either way, as an index
## into them.
static func size_within(half: float) -> int:
	var found: int = 0
	for index: int in SIZES.size():
		if SIZES[index] <= roundi(half):
			found = index
	return found


## The beam that stands on column [param x], its foot on the row over 0, at step [param shimmer].
static func beam(x: int, shimmer: int) -> PixelInk:
	return _beams[posmod(shimmer, SHIMMERS) * 4 + posmod(x, 4)]


static func _dome(size: int, shimmer: int, column: int) -> PixelInk:
	var ink := PixelInk.new()
	for up: int in size + 1:
		for x: int in range(-size, size + 1):
			var tall: float = (size + 1) * sqrt(1.0 - float(x * x) / (size * size + 1.0))
			var dense: float = (1.0 - up / tall) * DENSE * _strength(x, shimmer)
			if HeroCompanion.dither(column + x, up) < dense:
				ink.put(Vector2(x, -1 - up), Color.WHITE)
	return ink


static func _beam(shimmer: int, column: int) -> PixelInk:
	var ink := PixelInk.new()
	for up: int in BEAM_TALL:
		var share: float = float(up) / (BEAM_TALL - 1)
		var half: int = roundi(lerpf(BEAM_FOOT, BEAM_TOP, share))
		for x: int in range(-half, half + 1):
			var dense: float = lerpf(BEAM_DENSE, BEAM_THIN, share) * _strength(x, shimmer)
			if HeroCompanion.dither(column + x, up) < dense:
				ink.put(Vector2(x, -1 - up), Color.WHITE)
	return ink


## How strong the light is [param x] pixels from the middle at step [param shimmer].
static func _strength(x: int, shimmer: int) -> float:
	return 1.0 - WEAKER * (0.5 + 0.5 * sin(x * 0.25 + TAU * shimmer / SHIMMERS))
