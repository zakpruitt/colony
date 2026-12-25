class_name FxMove
extends FxNode
## A piece of a guardian's move on screen ([GuardianLook]): what a wind-up shows, a landing or
## what it leaves on a hero. It paints whole pixels, works out in its [code]_init[/code] or as it
## is placed whatever has a shape of its own, and moves from its age, so a frame makes nothing.
## One that lies on the floor or stands behind a figure is drawn at [constant World.SPILT_Z]: over
## the darkness, under every fighter.

## With it on, every draw notes the rectangles it paints, in world pixels, and their colours in
## [member strokes] and [member stroke_colours]: for tests.
static var recording: bool = false

var strokes: Array[Rect2] = []
var stroke_colours: PackedColorArray = []
var age: float = 0.0


## Draws it under every fighter from now on.
func lie_low() -> void:
	z_index = World.SPILT_Z
	z_as_relative = false


## What it is part of has ended: true if it now plays an end of its own, false to be taken away.
func cut_short() -> bool:
	return false


## Paints [param size] pixels from [param at] (from its own place, rounded) in [param colour].
func _block(at: Vector2, size: Vector2, colour: Color) -> void:
	var rect := Rect2(at.round(), size)
	draw_rect(rect, colour)
	if recording:
		strokes.append(Rect2(rect.position + position, size))
		stroke_colours.append(colour)


## Paints the outline of an ellipse on the floor round [param middle], [param across] and
## [param down] pixels to its edge and [param thick] pixels wide, row by row.
func _ring(middle: Vector2, across: float, down: float, thick: float, colour: Color) -> void:
	var rows: int = roundi(down)
	for y: int in range(-rows, rows + 1):
		var half: float = _half(across, down, absf(y))
		var next: float = _half(across, down, absf(y) + 1.0) if absi(y) < rows else 0.0
		var wide: float = minf(maxf(half - next, thick), half)
		if half < 1.0 or wide >= half:
			_block(middle + Vector2(-half, y), Vector2(maxf(half * 2.0, 1.0), 1.0), colour)
			continue
		_block(middle + Vector2(-half, y), Vector2(wide, 1.0), colour)
		_block(middle + Vector2(half - wide, y), Vector2(wide, 1.0), colour)


## Fills an ellipse on the floor round [param middle].
func _pool(middle: Vector2, across: float, down: float, colour: Color) -> void:
	var rows: int = roundi(down)
	for y: int in range(-rows, rows + 1):
		var half: float = _half(across, down, absf(y))
		if half >= 0.5:
			_block(middle + Vector2(-half, y), Vector2(half * 2.0, 1.0), colour)


## Forgets what the last draw noted: every [method CanvasItem._draw] here begins with it.
func _begin_draw() -> void:
	if recording:
		strokes.clear()
		stroke_colours.clear()


static func _half(across: float, down: float, y: float) -> float:
	var share: float = y / maxf(down + 0.5, 0.5)
	return roundf(across * sqrt(maxf(1.0 - share * share, 0.0)))
