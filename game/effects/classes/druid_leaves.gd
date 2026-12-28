class_name DruidLeaves
extends RefCounted
## A flurry of leaves or petals that are all let go at one place: each a short shape that slows in
## the air, turns over and over as it sinks, and lies on the floor for what is left of its time. It
## is worked out from how long ago they were let go, so a flurry holds nothing but its measures.

## How soon the air has stopped one, a second; how often one drifts to and fro, in radians a second,
## and how far; and how often it turns over.
const DRAG: float = 4.0
const SWAYS: float = 5.0
const DRIFTS: float = 2.0
const TURNS: float = 9.0

## Each shape as it lies flat, on its way over and on its edge, a leaf's and a petal's: runs of
## pixels, as column, row and size.
const LEAF: Array[Array] = [
	[Rect2i(-1, 0, 3, 1)],
	[Rect2i(0, 0, 1, 1), Rect2i(1, -1, 1, 1)],
	[Rect2i(0, -1, 1, 2)],
]
const PETAL: Array[Array] = [
	[Rect2i(-2, 0, 4, 1), Rect2i(-1, -1, 3, 1)],
	[Rect2i(-1, 0, 2, 2), Rect2i(0, -1, 2, 2)],
	[Rect2i(0, -2, 2, 4)],
]

var _shape: Array[Array]
var _count: int
var _wide: float
var _high: float
var _life: float
var _sinks: float


## [param count] of [param shape], thrown at most [param wide] pixels to each side and [param high]
## up, that sink [param sinks] pixels a second, for at most [param life] seconds.
func _init(
	shape: Array[Array], count: int, wide: float, high: float, life: float, sinks: float = 18.0
) -> void:
	_shape = shape
	_count = count
	_wide = wide
	_high = high
	_life = life
	_sinks = sinks


## Paints them on [param canvas] in [param inks] ([member DruidLook.inks]), [param since] seconds
## after they were let go at [param from]; [param salt] is what sets one flurry off from another.
func paint(
	canvas: DrawerCanvas, inks: PackedColorArray, from: Vector2, since: float, salt: int
) -> void:
	if since <= 0.0 or since >= _life:
		return
	var floor_at: float = canvas.floor_row() - 1.0
	var gone: float = 1.0 - exp(-DRAG * since)
	for i: int in _count:
		if since >= _life * (0.6 + 0.4 * DruidLook.chance(salt, i + 64)):
			continue
		var aside: float = (i + 0.2 + 0.6 * DruidLook.chance(salt, i)) / _count * 2.0 - 1.0
		var up: float = (0.3 + 0.7 * DruidLook.chance(salt, i + 128)) * (1.0 - 0.5 * absf(aside))
		var way := Vector2(aside * _wide, -_high * up)
		var at: Vector2 = from + way * gone + Vector2(0.0, _sinks * since)
		at.x += sin(since * SWAYS + i) * DRIFTS * gone
		var turn: int = int(since * TURNS + i * 1.3) % 4 if at.y < floor_at else 0
		at.y = minf(at.y, floor_at)
		var ink: Color = inks[3 if turn == 0 else 2 if i % 3 > 0 else 1]
		var place := Vector2i(at.round())
		for run: Rect2i in _shape[2 if turn == 2 else turn % 2]:
			var x: int = 1 - run.end.x if turn == 3 else run.position.x
			canvas.px_rect(Rect2i(place + Vector2i(x, run.position.y), run.size), ink)
