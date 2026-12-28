class_name ClockmakerDial
extends RefCounted
## A clock face, painted on a canvas as runs of whole pixels: a rim, its twelve marks and two hands.
## It opens round from twelve and goes by its rim breaking into shorter and shorter pieces. The runs
## of a rim are worked out once for each size.

## The rim breaks into this many pieces as it goes.
const PIECES: int = 24
## How much of the rim beside the long hand's tip is lit hot, as a share of the round.
const GLINT: float = 0.045
## The hands' lengths as shares of the rim's size, and the pixels at the long one's tip in white.
const SHORT: float = 0.5
const LONG: float = 0.78
const TIP: float = 2.0
## Under this size a face has only its four long marks, a pixel each.
const SMALL: int = 9

## The runs of a rim, by its size: each its first pixel from the middle (x, y) and its length, and
## the share of the round from twelve its middle is at.
static var _runs: Dictionary[int, PackedVector3Array] = {}
static var _shares: Dictionary[int, PackedFloat32Array] = {}


## The way [param turns] of the round from twelve points, up being less.
static func way(turns: float) -> Vector2:
	return Vector2.UP.rotated(turns * TAU)


## Paints a face on [param on] about [param middle], [param size] pixels from there to its rim, in
## [param worn]'s colours: [param open] of the round is there (0 to 1), its long hand at
## [param long] of the round and its short one at [param short], and [param gone] of it has gone.
## Nothing is painted on row [param under] or below it.
static func paint(
	on: DrawerCanvas,
	middle: Vector2,
	size: int,
	worn: DeepglowTone,
	long: float,
	short: float,
	open: float = 1.0,
	gone: float = 0.0,
	under: float = INF
) -> void:
	if size < 2 or open <= 0.0 or gone >= 1.0:
		return
	var at := Vector2(middle.round())
	var lit: float = long if open >= 1.0 else open
	rim(on, at, size, worn.colour, open, gone, under, lit, worn.hot)
	_marks(on, at, size, worn, open, gone, under)
	if open < 1.0:
		return
	hand(on, at, size * SHORT * (1.0 - gone), short, worn.hot, under)
	var tip: float = size * LONG * (1.0 - gone)
	hand(on, at, tip, long, worn.hot, under)
	var end: Vector2 = at + way(long) * tip
	if end.y < under:
		on.px_line(at + way(long) * maxf(tip - TIP, 0.0), end, Color.WHITE)
	on.px(at, Color.WHITE)


## A hand from [param at], [param length] pixels long, at [param turns] of the round, none of it on
## row [param under] or below it.
static func hand(
	on: DrawerCanvas, at: Vector2, length: float, turns: float, colour: Color, under: float = INF
) -> void:
	var end: Vector2 = at + way(turns) * length
	if end.y >= under and end.y > at.y:
		end = at.lerp(end, clampf((under - 1.0 - at.y) / (end.y - at.y), 0.0, 1.0))
	on.line(at, end, colour)


## A rim alone, in [param colour]; the rest as [method paint] has it. Where [param lit] of the round
## is, it is [param hot].
static func rim(
	on: DrawerCanvas,
	middle: Vector2,
	size: int,
	colour: Color,
	open: float = 1.0,
	gone: float = 0.0,
	under: float = INF,
	lit: float = NAN,
	hot: Color = Color.WHITE
) -> void:
	if not _runs.has(size):
		_work_out(size)
	var at := Vector2i(middle.round())
	var runs: PackedVector3Array = _runs[size]
	var shares: PackedFloat32Array = _shares[size]
	for i: int in runs.size():
		var run: Vector3 = runs[i]
		var share: float = shares[i]
		if share > open or at.y + run.y >= under or fposmod(share * PIECES, 1.0) < gone:
			continue
		var bright: bool = absf(wrapf(share - lit, -0.5, 0.5)) < GLINT
		on.px_rect(
			Rect2i(at.x + int(run.x), at.y + int(run.y), int(run.z), 1), hot if bright else colour
		)


static func _marks(
	on: DrawerCanvas,
	at: Vector2,
	size: int,
	worn: DeepglowTone,
	open: float,
	gone: float,
	under: float
) -> void:
	var quarters: bool = size < SMALL
	for i: int in range(0, 12, 3 if quarters else 1):
		var share: float = i / 12.0
		if share > open or (i % 3 != 0 and gone > 0.0):
			continue
		var out: Vector2 = way(share)
		var from: Vector2 = (at + out * (size - 2)).round()
		if from.y >= under:
			continue
		if i % 3 == 0 and not quarters:
			on.line(from, (at + out * (size - 4)).round(), worn.hot)
		else:
			on.px(from, worn.hot if i % 3 == 0 else worn.colour)


static func _work_out(size: int) -> void:
	var runs := PackedVector3Array()
	var shares := PackedFloat32Array()
	for y: int in range(-size, size + 1):
		var outer: int = floori(sqrt((size + 0.5) * (size + 0.5) - y * y))
		var inside: float = (size - 0.5) * (size - 0.5) - y * y
		var inner: int = mini(ceili(sqrt(inside)), outer) if inside > 0.0 else 0
		for side: int in [1, -1]:
			var near: int = inner if side > 0 else maxi(inner, 1)
			if near > outer:
				continue
			runs.append(Vector3(near if side > 0 else -outer, y, outer - near + 1))
			shares.append(fposmod(atan2(side * (near + outer) / 2.0, -y) / TAU, 1.0))
	_runs[size] = runs
	_shares[size] = shares
