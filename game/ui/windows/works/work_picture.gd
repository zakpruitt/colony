class_name WorkPicture
extends Control
## A still level or stage from the scene's sheet, under the camp's dusk and in its own light
## ([CampLight]): a pool behind it, and its edges lit. Every look on the same sheet shares a ground
## line.

## The dusk behind it, from the top down.
const DUSK: Array[StringName] = [
	&"fill", &"old_crypt_1", &"old_crypt_2", &"old_crypt_3", &"old_crypt_4"
]
## How much stronger its light is than in the camp, where many lights meet.
const CLOSER: float = 1.5

## Drawn over the picture, in order, each on the same ground: a figure's other parts.
var over: Array[Texture2D] = []

var _texture: Texture2D
var _extent: Vector2
var _zoom: int
var _light: CampLight.Light
var _pool: Texture2D
var _rim: ShaderMaterial


func _init(texture: Texture2D, zoom: int, light: CampLight.Light = null) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_texture = texture
	_zoom = zoom
	_light = light
	_extent = texture.get_size() * zoom
	custom_minimum_size = _extent
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	visible = false
	_rim = CampLight.still_rim(zoom)
	material = _rim
	if light != null:
		_pool = CampLight.pool_of(light, light.strength * CLOSER)


func _draw() -> void:
	for band: int in DUSK.size():
		var top: float = floorf(band * size.y / DUSK.size())
		var bottom: float = floorf((band + 1) * size.y / DUSK.size())
		draw_rect(Rect2(0, top, size.x, bottom - top), UiColours.colour(DUSK[band]))
	var place := Rect2(((size - _extent) / 2).floor(), _extent)
	if _light != null:
		var foot: Vector2 = _texture.get_size() * Vector2(0.5, 1.0) - Vector2(0, 1)
		var heart: Vector2 = (foot + _light.about).floor()
		CampLight.shine(_rim, _light, place.position / _zoom + heart)
		var wide: Vector2 = _pool.get_size() * _zoom
		draw_texture_rect(_pool, Rect2(place.position + heart * _zoom - wide / 2.0, wide), false)
	draw_texture_rect(_texture, place, false)
	for part: Texture2D in over:
		draw_texture_rect(part, place, false)
