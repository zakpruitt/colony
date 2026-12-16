class_name MasteryBar
extends Control
## A thin bar on an area's row of the Map: how far the party's mastery of the area has come
## toward its next rank, the filled part in the area's light over an [code]edge[/code] track. It
## is drawn again only when its filled pixels change ([method show_filled]).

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


## A bar [param width] UI pixels wide, filled in [param light] (a UI colour's name).
func _init(width: int, light: StringName) -> void:
	name = "MasteryBar"
	wide = width
	_light = light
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


func _paint(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, colour)
	drawn_rects.append(rect)
