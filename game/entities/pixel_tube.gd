class_name PixelTube
extends RefCounted
## A snake's body in whole pixels: a line of them with a row to each side, which end before the line
## does when it is a tail, and bands that run along it. Its sides are lit as the rim lights a
## figure's edges ([DeepglowRim]).
##
## Its owner paints it once in its colours ([method paint]), lays its line when that moves
## ([method lay]) and says which step the bands are at ([member step]). Every step's colours are
## worked out as it is painted, so a frame hands them over and works out none.

## How far it is from one band to the next, in pixels. Of those the first LIT are in its colour, and
## the next in its dim; the rest is black.
const EVERY: int = 7
const LIT: int = 2
## The pixels round one of its line's, in the order they are drawn, its own last.
const SIDES: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP, Vector2.ZERO]

## How far the bands have run, in pixels, from 0 up to [constant EVERY].
var step: int = 0

## Per side ([constant SIDES]), how many pixels of the line, from the first, have it.
var _lengths: Array[int]
## 1 when the bands run from the line's first pixel to its last, -1 when they run to its first.
var _way: int
## The line's pixels, each a line through its middle from its left edge to its right.
var _lines: PackedVector2Array = []
## Per step of the bands and per side, the colours of its pixels.
var _colours: Array[Array] = []


## A body whose line has at most [param most] pixels, with its bands running [param way] along it.
## Its first [param whole] pixels have a side all round, those up to [param half] one after and
## under them.
func _init(most: int, way: int, whole: int, half: int) -> void:
	_lengths = [whole, half, half, whole, most]
	_way = way


## Paints it in [param tone]'s colours, black between the bands, its sides [param edge] there and
## its upper side [param lit].
func paint(tone: DeepglowTone, edge: Color, lit: Color) -> void:
	var between: Array[Color] = [edge, edge, edge, lit, Deepglow.colour(&"fill")]
	_colours.clear()
	for at_step: int in EVERY:
		var rows: Array[PackedColorArray] = []
		for side: int in SIDES.size():
			var row: PackedColorArray = []
			for index: int in _lengths[side]:
				var band: int = posmod(_way * index - at_step, EVERY)
				if band > LIT:
					row.append(between[side])
				else:
					row.append(tone.colour if band < LIT else tone.dim)
			rows.append(row)
		_colours.append(rows)


## Lays its line through the pixels [param points] are in, one after the other.
func lay(points: PackedVector2Array) -> void:
	var most: int = _lengths[-1]
	var from: Vector2 = points[0].floor()
	_lines.resize(2 * most)
	_lines[0] = Vector2(from.x, from.y + 0.5)
	_lines[1] = Vector2(from.x + 1.0, from.y + 0.5)
	var drawn: int = 1
	for index: int in range(1, points.size()):
		var to: Vector2 = points[index].floor()
		var way: Vector2 = to - from
		var steps: int = int(maxf(absf(way.x), absf(way.y)))
		for i: int in range(1, mini(steps, most - drawn) + 1):
			var at: Vector2 = (from + way * (float(i) / steps)).round()
			_lines[2 * drawn] = Vector2(at.x, at.y + 0.5)
			_lines[2 * drawn + 1] = Vector2(at.x + 1.0, at.y + 0.5)
			drawn += 1
		from = to
	_lines.resize(2 * drawn)


## Draws it on [param canvas]; call it while that draws.
func draw_on(canvas: CanvasItem) -> void:
	if _lines.is_empty() or _colours.is_empty():
		return
	var rows: Array = _colours[step]
	for side: int in SIDES.size():
		var length: int = mini(_lengths[side], _lines.size() / 2)
		var row: PackedColorArray = rows[side]
		canvas.draw_set_transform(SIDES[side])
		canvas.draw_multiline_colors(_lines.slice(0, 2 * length), row.slice(0, length), 1.0)


## The pixels it draws, by their top left corners; those of its line last.
func pixels() -> PackedVector2Array:
	var found: PackedVector2Array = []
	for side: int in SIDES.size():
		for index: int in mini(_lengths[side], _lines.size() / 2):
			found.append(_lines[2 * index].floor() + SIDES[side])
	return found


## The colour at [param pixel] (the one on top), transparent where there is none.
func colour_at(pixel: Vector2i) -> Color:
	for side: int in range(SIDES.size() - 1, -1, -1):
		for index: int in range(mini(_lengths[side], _lines.size() / 2) - 1, -1, -1):
			if Vector2i(_lines[2 * index].floor() + SIDES[side]) == pixel:
				var row: PackedColorArray = _colours[step][side]
				return row[index]
	return Color.TRANSPARENT
