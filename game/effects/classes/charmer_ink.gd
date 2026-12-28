class_name CharmerInk
extends PixelInk
## Pixels that a look of the Charmer's paints in one stroke, upright runs as well as level ones. A
## [DrawerCanvas] notes them like whatever else is put on it ([member DrawerCanvas.recorded]).


## Puts [param length] pixels in [param colour] in a column, the first one's top left corner at
## [param at], over those before them.
func column(at: Vector2, length: int, colour: Color) -> void:
	if _runs == _colours.size():
		_lines.resize(2 * _runs + 2)
		_colours.resize(_runs + 1)
	_lines[2 * _runs] = Vector2(at.x + 0.5, at.y)
	_lines[2 * _runs + 1] = Vector2(at.x + 0.5, at.y + length)
	_colours[_runs] = colour
	_runs += 1


## Draws them on [param canvas]; call it while that draws.
func draw_on(canvas: CanvasItem) -> void:
	super(canvas)
	var on := canvas as DrawerCanvas
	if on == null or not on.recording:
		return
	for index: int in _runs:
		var from := Vector2i(_lines[2 * index].floor())
		var to: Vector2 = _lines[2 * index + 1]
		var way := Vector2i.RIGHT if to.y == _lines[2 * index].y else Vector2i.DOWN
		for step: int in int(_lines[2 * index].distance_to(to)):
			on.recorded[from + way * step] = _colours[index]
