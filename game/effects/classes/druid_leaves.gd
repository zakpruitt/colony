class_name DruidLeaves
extends RefCounted
## A flurry of leaves, petals or chips of bark that are all let go at one place: each slows in the
## air, turns over and over as it sinks, and lies on the floor for what is left of its time. It is
## worked out from how long ago they were let go, so a flurry holds nothing but its measures.

## How soon the air has stopped one, a second; how often one drifts to and fro, in radians a second,
## and how far; and how often it turns over.
const DRAG: float = 4.0
const SWAYS: float = 5.0
const DRIFTS: float = 2.0
const TURNS: float = 9.0
## Each kind as it lies flat, on its way over and on its edge, held by its middle.
const LEAF: Array[Array] = [["OOO"], [".O", "o."], ["o", "o"]]
const PETAL: Array[Array] = [[".OOO", "oOOo"], [".OO", "oOo", "oo."], ["oO", "oO", "oO", "oo"]]
const CHIP: Array[Array] = [
	[".oooo.", "omOmmo", ".#mm#."],
	["..oo", ".omo", "omm#", "#m#."],
	["oo", "mo", "mO", "mo", "#m"],
]

var _poses: Array[DruidStamp] = []
var _count: int
var _wide: float
var _high: float
var _life: float
var _sinks: float


## [param count] of [param kind], thrown at most [param wide] pixels to each side and [param high]
## up, that sink [param sinks] pixels a second, for at most [param life] seconds.
func _init(
	kind: Array[Array], count: int, wide: float, high: float, life: float, sinks: float = 18.0
) -> void:
	for pose: Array in kind:
		var rows := PackedStringArray(pose)
		_poses.append(DruidStamp.new(rows, Vector2i(rows[0].length() / 2, rows.size() - 1)))
	_count = count
	_wide = wide
	_high = high
	_life = life
	_sinks = sinks


## Paints them on [param canvas] in [param inks] ([member DruidLook.inks]), [param since] seconds
## after they were let go at [param from], all to one [param side] if that is given; [param salt] is
## what sets one flurry off from another. Of all there are only [param there], from 1 down to 0, are
## left, for what goes before its time.
func paint(
	canvas: DrawerCanvas,
	inks: PackedColorArray,
	from: Vector2,
	since: float,
	salt: int,
	side: int = 0,
	there: float = 1.0
) -> void:
	if since <= 0.0 or since >= _life:
		return
	var floor_at: float = canvas.floor_row() - 1.0
	var gone: float = 1.0 - exp(-DRAG * since)
	for i: int in _count:
		var lasts: float = DruidLook.chance(salt, i + 64)
		if since >= _life * (0.6 + 0.4 * lasts) or lasts >= there:
			continue
		var aside: float = (i + 0.2 + 0.6 * DruidLook.chance(salt, i)) / _count * 2.0 - 1.0
		if side != 0:
			aside = (0.6 + 0.4 * aside) * side
		var up: float = (0.3 + 0.7 * DruidLook.chance(salt, i + 128)) * (1.0 - 0.5 * absf(aside))
		var way := Vector2(aside * _wide, -_high * up)
		var at: Vector2 = from + way * gone + Vector2(0.0, _sinks * since)
		at.x += sin(since * SWAYS + i) * DRIFTS * gone
		var turn: int = int(since * TURNS + i * 1.3) % 4 if at.y < floor_at else 0
		at.y = minf(at.y, floor_at)
		_poses[2 if turn == 2 else turn % 2].paint(canvas, inks, at, turn == 3)
