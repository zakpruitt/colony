class_name WorldView
extends CanvasLayer
## Where the world's 640x360 picture is shown in the window, and how it is enlarged. At a whole
## scale each of its pixels is a square of screen pixels, read unfiltered; at any other it is shown
## through [code]world_view.gdshader[/code], which keeps every pixel flat and mixes only the screen
## pixels an edge crosses.
##
## The layer's own transform places the picture, never the control's: the window snaps a control
## to whole window units, which are not whole screen pixels at a part scale.

const FILTER: Shader = preload("res://game/world_view.gdshader")
## The filter's setting: how many screen pixels one pixel of the picture is, across and down.
const SHOWN_SCALE: StringName = &"shown_scale"

var _filter: ShaderMaterial

@onready var _picture: SubViewportContainer = $Picture


## Puts the picture where [param ui] has it in the window, and filters it if it must be.
func fit(ui: UiRoot) -> void:
	var place: Rect2 = ui.picture()
	offset = ui.ui_to_world(place.position)
	scale = ui.ui_to_world(place.size) / Vector2(UiRoot.WORLD_SIZE)
	var shown: Vector2 = place.size * float(ui.ui_scale()) / Vector2(UiRoot.WORLD_SIZE)
	if shown.is_equal_approx(shown.round()):
		_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_picture.material = null
		return
	if _filter == null:
		_filter = ShaderMaterial.new()
		_filter.shader = FILTER
	_filter.set_shader_parameter(SHOWN_SCALE, shown)
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.material = _filter
