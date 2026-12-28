class_name PixelInk
extends RefCounted
## Pixels that a script draws, kept in the order they were put and drawn in one stroke: what a
## companion ([HeroCompanion]) lays beside its hero. Its owner lays it anew only when something in
## it changes, and has its canvas drawn again then. Its lists keep their room as it is emptied, so
## laying it anew makes none.

## Each run of pixels as a line through their middles, from its left edge to its right.
var _lines: PackedVector2Array = []
var _colours: PackedColorArray = []
## How many runs are in it: the lists hold more until they are drawn, when fewer were laid.
var _runs: int = 0


## Takes every pixel out.
func clear() -> void:
	_runs = 0


## Puts a pixel in [param colour] whose top left corner is [param at], over those before it.
func put(at: Vector2, colour: Color) -> void:
	run(at, 1, colour)


## Puts [param length] pixels in [param colour] in a row, the first one's top left corner at
## [param at], over those before them.
func run(at: Vector2, length: int, colour: Color) -> void:
	if _runs == _colours.size():
		_lines.resize(2 * _runs + 2)
		_colours.resize(_runs + 1)
	_lines[2 * _runs] = Vector2(at.x, at.y + 0.5)
	_lines[2 * _runs + 1] = Vector2(at.x + length, at.y + 0.5)
	_colours[_runs] = colour
	_runs += 1


## Draws them on [param canvas]; call it while that draws.
func draw_on(canvas: CanvasItem) -> void:
	if _runs > 0:
		_trim()
		canvas.draw_multiline_colors(_lines, _colours, 1.0)


## Draws them all in [param colour] on [param canvas], whatever they were put in.
func draw_in(canvas: CanvasItem, colour: Color) -> void:
	if _runs > 0:
		_trim()
		canvas.draw_multiline(_lines, colour, 1.0)


## The pixels, by their top left corners, in the order they were put.
func pixels() -> PackedVector2Array:
	var found: PackedVector2Array = []
	for index: int in _runs:
		for x: int in int(_lines[2 * index + 1].x - _lines[2 * index].x):
			found.append(Vector2(_lines[2 * index].x + x, _lines[2 * index].y - 0.5))
	return found


## The colour at [param pixel] (the one on top), transparent where there is none.
func colour_at(pixel: Vector2i) -> Color:
	for index: int in range(_runs - 1, -1, -1):
		var from := Vector2i(_lines[2 * index].floor())
		if pixel.y == from.y and pixel.x >= from.x and pixel.x < int(_lines[2 * index + 1].x):
			return _colours[index]
	return Color.TRANSPARENT


## Cuts the lists to what was laid: a stroke is drawn of all that is in them.
func _trim() -> void:
	if _colours.size() > _runs:
		_lines.resize(2 * _runs)
		_colours.resize(_runs)
