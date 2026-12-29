class_name ShepherdWool
extends RefCounted
## A ball of wool round somebody: scalloped at its edge, black and full of curls inside. Each size
## it has as it grows and wears thin is a [ShepherdStamp] about its middle, worked out once for the
## game ([method make_ready]). Static functions only.

## Half the width and half the height of each size of the two coats, as they come: it grows, swells
## past its size and settles; then two that have been worn thinner.
const PLAIN: PackedVector2Array = [
	Vector2(6, 5),
	Vector2(10, 9),
	Vector2(14.5, 13),
	Vector2(13, 11.5),
	Vector2(12, 11),
	Vector2(11, 10)
]
const THICK: PackedVector2Array = [
	Vector2(8, 7),
	Vector2(14, 12),
	Vector2(20, 18),
	Vector2(18.5, 16.5),
	Vector2(17, 15.5),
	Vector2(16, 14.5)
]
## Which of them it is once grown, and the seconds until each before that is the next.
const GROWN: int = 3
const GROWS: PackedFloat32Array = [0.05, 0.1, 0.19]
## What is left of either when it takes no blows any more: one with holes in its edge and nothing in
## it.
const WORN_OUT: Vector2 = Vector2(11, 10)
## The edge: how far out it is as a share of the size, how much further its scallops go, how many
## there are, and how thick a line it is painted in.
const EDGE: float = 0.9
const SCALLOPS_OUT: float = 0.13
const SCALLOPS: float = 5.0
const LINE: float = 1.35
## The holes: how many, and the share of each of the way round to the next.
const HOLES: float = 9.0
const HOLE: float = 0.42
## The rows and the columns from one curl to the next.
const CURL_ROWS: int = 4
const CURL_COLUMNS: int = 6

static var _plain: Array[ShepherdStamp] = []
static var _thick: Array[ShepherdStamp] = []
static var _worn_out: ShepherdStamp


## Works out every size, a few milliseconds the first time this is asked. The drawer asks as it is
## made, so that no fight waits for it.
static func make_ready() -> void:
	if _worn_out != null:
		return
	for half: Vector2 in PLAIN:
		_plain.append(_made(half, false))
	for half: Vector2 in THICK:
		_thick.append(_made(half, false))
	_worn_out = _made(WORN_OUT, true)


## Which size wool has [param since] seconds after it began to grow, with [param left] of what it
## was to take still to come (0 to 1).
static func size_at(since: float, left: float) -> int:
	for step: int in GROWN:
		if since < GROWS[step]:
			return step
	if left > 0.66:
		return GROWN
	return GROWN + 1 if left > 0.33 else GROWN + 2


## Half the width and the height of size [param step] of the plain coat or the [param thick] one.
static func half_of(step: int, thick: bool) -> Vector2:
	return THICK[step] if thick else PLAIN[step]


## The picture of size [param step] of the plain coat or the [param thick] one.
static func ball(step: int, thick: bool) -> ShepherdStamp:
	return _thick[step] if thick else _plain[step]


## The picture of what is left of it when it takes no blows any more.
static func worn_out() -> ShepherdStamp:
	return _worn_out


static func _made(half: Vector2, holed: bool) -> ShepherdStamp:
	var most := Vector2i((half * (EDGE + SCALLOPS_OUT)).ceil())
	var width: int = most.x * 2 + 1
	var cells := PackedByteArray()
	cells.resize(width * (most.y * 2 + 1))
	for y: int in range(-most.y, most.y + 1):
		for x: int in range(-most.x, most.x + 1):
			var out: float = Vector2(x / half.x, y / half.y).length()
			if out > EDGE + SCALLOPS_OUT:
				continue
			var angle: float = atan2(y / half.y, x / half.x)
			var edge: float = EDGE + SCALLOPS_OUT * absf(sin(SCALLOPS * angle + 0.4))
			if out > edge:
				continue
			var on_edge: bool = out > edge - LINE / half.x
			var named: String = "#"
			if on_edge:
				named = "o"
			elif _curls(x, y):
				named = "m"
			if holed:
				var gone: bool = fposmod(angle / TAU * HOLES, 1.0) < HOLE
				if gone or not (on_edge or named == "m"):
					continue
			cells[(y + most.y) * width + x + most.x] = ShepherdStamp.PAINTS.find(named) + 1
	return ShepherdStamp.new(width, cells, most)


## Whether pixel ([param x], [param y]) from its middle is one of a curl: small arcs in rows, each
## row half a curl aside from the one over it.
static func _curls(x: int, y: int) -> bool:
	var row: int = floori(float(y) / CURL_ROWS)
	var aside: int = CURL_COLUMNS / 2 if posmod(row, 2) == 1 else 0
	var column: int = posmod(x + aside, CURL_COLUMNS)
	match posmod(y, CURL_ROWS):
		1:
			return column > 0 and column < 4
		2:
			return column == 0 or column == 4
	return false
