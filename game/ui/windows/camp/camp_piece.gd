class_name CampPiece
extends Control
## One piece of the camp's scene ([CampScene]): the base of what stands there (the upgrades'
## things, the workshops, the great works, the trophies, the notice board, the trader, the pets)
## and of what is shown over it (the bars, the heroes' tales and talk). The scene makes its pieces
## in the order they are drawn, keeps them in [member CampScene.pieces] and calls the methods
## below on each: a new piece is a class of its own and one line in [method CampScene.setup].
##
## A piece covers nothing itself (no size), so it takes no click; the boxes it makes do
## ([method _box]). What it shows stands at a spot of [CampSpots], where the scene's pan has it
## ([method CampScene.place_of]).

var _simulation: Simulation
var _scene: CampScene


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Call once, with [param scene] the scene it stands in. A piece makes what it shows in its own.
func setup(simulation: Simulation, scene: CampScene) -> void:
	_simulation = simulation
	_scene = scene
	scene.resized.connect(place)


## Gives its boxes their tips: where two hold the mouse, the one given first answers.
func add_tips(_tips: UiTip) -> void:
	pass


## The Camp opens.
func opened() -> void:
	pass


## Shows it as the simulation has it now: called every frame of the open Camp, so cheap when
## nothing it shows changed.
func refresh() -> void:
	pass


## Moves it on by [param _delta] seconds. The scene calls it only while the Camp is open, and
## nothing else moves a piece.
func advance(_delta: float) -> void:
	pass


## Stands what it shows at its spot for the pan now, each box over what it answers for.
func place() -> void:
	pass


## Ends at once what lasts only a moment (a swell, a walk in): called as the piece is hidden, so
## what is cut off as the Camp closes does not play its rest when it opens.
func stop() -> void:
	pass


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _scene != null and not is_visible_in_tree():
		stop()


# --- For the pieces --------------------------------------------------------------


## A sprite of [param sheet]'s [param part], sharp, added to [param holder] with the sheet's pivot
## at its place.
static func sprite(
	sheet: PixelSheet, part: StringName, node_name: String, holder: Node
) -> Sprite2D:
	var made := Sprite2D.new()
	made.name = node_name
	made.texture = sheet.part(part)
	made.centered = false
	made.offset = -Vector2(sheet.pivot)
	made.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(made)
	return made


## Where [param texture], a part of [param sheet], has ink: UI pixels about its pivot. It copies the
## picture, so ask as a look is set, never a frame.
static func ink_of(sheet: PixelSheet, texture: Texture2D) -> Rect2:
	var used: Rect2i = texture.get_image().get_used_rect()
	return Rect2(
		Vector2(used.position - sheet.pivot) * CampScene.SCALE, Vector2(used.size) * CampScene.SCALE
	)


## A node at the scene's scale for sprites to hang in: a swell scales them about its foot.
func _holder_of(node_name: String) -> Node2D:
	var made := Node2D.new()
	made.name = node_name
	made.scale = Vector2.ONE * CampScene.SCALE
	add_child(made)
	return made


## A box that answers the mouse, whose click does [param pick] (none: only its tip answers). The
## scene's [CampPan] hears it first, as a drag begun there pans.
func _box(node_name: String, pick: Callable = Callable()) -> Control:
	var made := Control.new()
	made.name = node_name
	made.mouse_filter = Control.MOUSE_FILTER_STOP
	made.gui_input.connect(_on_box_input.bind(made, pick))
	add_child(made)
	return made


## Puts [param box] over [param about], UI pixels about [param foot].
static func _cover(box: Control, foot: Vector2, about: Rect2) -> void:
	box.position = foot + about.position
	box.size = about.size


func _on_box_input(event: InputEvent, box: Control, pick: Callable) -> void:
	if _scene.looking.hear(event, box, pick):
		accept_event()
