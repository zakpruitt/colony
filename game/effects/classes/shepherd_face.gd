class_name ShepherdFace
extends Node2D
## The head of somebody in the Shepherd's wool, drawn once more over it, or only its eyes when the
## wool goes over the head too. It is the figure's own head, where the figure has it in this frame,
## in the figure's own light. A canvas of the drawer's, made as that is set up; a look shows it for
## a frame at a time ([method show_of]).

## The parts of a sheet that are its head, in the order they are drawn in.
const PARTS: Array[StringName] = [&"stalks", &"head"]
const RIG: String = "Mirror/Rig/%s"
## A hat's node on the head's part.
const CORNER: Vector2 = Vector2(0.5, 0.5)

## Whose it is, and the pixels of the sheet that are drawn of it; an empty box for the whole head.
var of: int = -1
var only: Rect2 = Rect2()

var _drawer: DrawerCanvas
## Whether a look has asked for it since the last frame.
var _asked: bool = false


## Call once, as [param by] is set up.
func stand_over(by: DrawerCanvas) -> void:
	_drawer = by
	name = "Face"
	visible = false
	visibility_layer = by.visibility_layer
	by.add_child(self)


## Shows the head of fighter [param id] in this frame, or of it no more than the pixels of its sheet
## in [param part]. False when that one has no head to show.
func show_of(id: int, part: Rect2 = Rect2()) -> bool:
	var sprite: CharacterSprite = _drawer.world().character(id)
	if sprite == null or not sprite.has_node(RIG % PARTS[-1]):
		return false
	of = id
	only = part
	material = sprite.look.figure
	_asked = true
	visible = true
	queue_redraw()
	return true


## The drawer has drawn a frame: it is seen in the next one only if it is asked for again.
func end_frame() -> void:
	if not _asked and visible:
		visible = false
	_asked = false


func _draw() -> void:
	var sprite: CharacterSprite = _drawer.world().character(of)
	if sprite == null:
		return
	var world: Transform2D = _drawer.world().global_transform.affine_inverse()
	for named: StringName in PARTS:
		var part := sprite.get_node_or_null(RIG % named) as Sprite2D
		if part == null or part.texture == null or not part.visible:
			continue
		draw_set_transform_matrix(world * part.global_transform)
		if only.has_area():
			var there := Rect2(part.offset + only.position, only.size)
			draw_texture_rect_region(part.texture, there, only)
		else:
			draw_texture(part.texture, part.offset)
