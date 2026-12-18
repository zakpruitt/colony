class_name MasteryBar
extends Control
## Progress toward an area rank or a complete pet collection. Only a change in
## filled pixels redraws the bar.

## The bar's height in UI pixels.
const HIGH: int = 2

## The pixels filled, from 0 to [member wide].
var filled: int = 0
## The bar's width in UI pixels: what [member filled] is out of.
var wide: int = 0
## What the last draw painted, in the bar's pixels, and how many times it has been drawn.
var drawn_rects: Array[Rect2] = []
var draws: int = 0

## The name of the area's light among the UI's colours, kept where the bar is made.
var _light: StringName
var _segments: int


## A bar [param width] UI pixels wide, filled in [param light] (a UI colour's name).
func _init(width: int, light: StringName, segments: int = 1) -> void:
	name = "MasteryBar"
	wide = width
	_light = light
	_segments = segments
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(width, HIGH)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN


## The pixels [param fraction] (0 to 1) of the way to the next rank fills.
func pixels_of(fraction: float) -> int:
	return clampi(floori(wide * fraction), 0, wide)


## Fills [param pixels] of the bar, drawing it again only if that changed.
func show_filled(pixels: int) -> void:
	if filled == pixels:
		return
	filled = pixels
	queue_redraw()


func _draw() -> void:
	draws += 1
	drawn_rects.clear()
	_paint(Rect2(0, 0, wide, HIGH), UiColours.colour(UiColours.EDGE))
	_paint(Rect2(0, 0, filled, HIGH), UiColours.colour(_light))
	for i: int in range(1, _segments):
		_paint(Rect2(wide * i / _segments - 1, 0, 2, HIGH), UiColours.colour(UiColours.FILL))


func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	drawn_rects.append(rect)
