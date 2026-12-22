class_name WorkPicture
extends Control
## A still level or stage from the scene's sheet. Its dark foundation needs the light
## of the horizon behind it, and every look on the same sheet shares a ground line.

## Drawn over the picture, in order, each on the same ground: a figure's other parts.
var over: Array[Texture2D] = []

var _texture: Texture2D
var _extent: Vector2


func _init(texture: Texture2D, zoom: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texture = texture
	_extent = texture.get_size() * zoom
	custom_minimum_size = _extent
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visible = false


func _draw() -> void:
	var night: Color = UiColours.colour(UiColours.FILL)
	var sky: Color = UiColours.colour(UiColours.EDGE)
	for band: int in 6:
		var top: float = floorf(band * size.y / 6)
		var bottom: float = floorf((band + 1) * size.y / 6)
		draw_rect(Rect2(0, top, size.x, bottom - top), night.lerp(sky, band / 5.0))
	var place := Rect2(((size - _extent) / 2).floor(), _extent)
	draw_texture_rect(_texture, place, false)
	for part: Texture2D in over:
		draw_texture_rect(part, place, false)
