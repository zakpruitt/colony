class_name DruidStamp
extends RefCounted
## A small picture that the Druid's looks lay down: rows of letters ([constant INKS]), any other a
## gap, kept as runs of one ink and painted by one of its pixels.

## The letters: black, the ability's dim, its colour as lines are painted in it, its hot and white
## ([member DruidLook.inks]).
const INKS: String = "#moOW"

## Each run as its column and row from the picture's own pixel, its length and its ink.
var _runs: Array[Vector4i] = []


## The picture of [param rows], held by its pixel [param by].
func _init(rows: PackedStringArray, by: Vector2i) -> void:
	for y: int in rows.size():
		var row: String = rows[y]
		var x: int = 0
		while x < row.length():
			var from: int = x
			while x < row.length() and row[x] == row[from]:
				x += 1
			var ink: int = INKS.find(row[from])
			if ink >= 0:
				_runs.append(Vector4i(from - by.x, y - by.y, x - from, ink))


## Paints it on [param canvas] in [param inks], its own pixel at [param at], turned round with
## [param left], as far down as the floor; [param there] of it (0 to 1), the rest left out by the
## world's dither.
func paint(
	canvas: DrawerCanvas,
	inks: PackedColorArray,
	at: Vector2,
	left: bool = false,
	there: float = 1.0
) -> void:
	var place := Vector2i(at.round())
	var floor_at: int = roundi(canvas.floor_row())
	for run: Vector4i in _runs:
		var from := Vector2i(1 - run.x - run.z if left else run.x, run.y) + place
		if from.y >= floor_at:
			return  # its rows go down
		if there >= 1.0:
			canvas.px_rect(Rect2i(from, Vector2i(run.z, 1)), inks[run.w])
			continue
		for x: int in range(from.x, from.x + run.z):
			if HeroCompanion.dither(x, from.y) < there:
				canvas.px_rect(Rect2i(x, from.y, 1, 1), inks[run.w])
