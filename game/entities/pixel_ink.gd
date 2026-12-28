class_name PixelInk
extends RefCounted
## Single pixels that a script draws, kept in the order they were put and drawn in one stroke: what a
## companion ([HeroCompanion]) lays beside its hero. Its owner lays it anew only when something in it
## changes, and has its canvas drawn again then.

## Each pixel as a line through its middle, from its left edge to its right.
var _lines: PackedVector2Array = []
var _colours: PackedColorArray = []


## Takes every pixel out.
func clear() -> void:
	_lines.clear()
	_colours.clear()


## Puts a pixel in [param colour] whose top left corner is [param at], over those before it.
func put(at: Vector2, colour: Color) -> void:
	_lines.append(Vector2(at.x, at.y + 0.5))
	_lines.append(Vector2(at.x + 1.0, at.y + 0.5))
	_colours.append(colour)


## Draws them on [param canvas]; call it while that draws.
func draw_on(canvas: CanvasItem) -> void:
	if not _colours.is_empty():
		canvas.draw_multiline_colors(_lines, _colours, 1.0)


## The pixels, by their top left corners, in the order they were put.
func pixels() -> PackedVector2Array:
	var found: PackedVector2Array = []
	for index: int in _colours.size():
		found.append(Vector2(_lines[2 * index].x, _lines[2 * index].y - 0.5))
	return found


## The colour at [param pixel] (the one on top), transparent where there is none.
func colour_at(pixel: Vector2i) -> Color:
	for index: int in range(_colours.size() - 1, -1, -1):
		if Vector2i(_lines[2 * index].floor()) == pixel:
			return _colours[index]
	return Color.TRANSPARENT
