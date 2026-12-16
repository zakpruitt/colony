class_name HeroHat
extends RefCounted
## A hero's hat (docs/style-bible.md, "Hats"): a small sheet pinned to its head part's crown, the
## pixel the hero's sheet names for a hat's base, by a [Sprite2D] under that part, so every pose,
## nod, sway, fall and rise carries it and it mirrors, flashes, tints and glows with the figure.
##
## Held by [SpriteLook], which puts it on ([method put_on]) and dresses it ([method dress]) at once
## as its hat, colours or area change: the sheet, drawn in the stand-in tone [constant STAND_IN],
## is dyed in the wearer's colours and rimmed as the figure is, made once a hat and set of colours
## and kept. Each pose only follows the head's breath ([method follow]): no image is made and no
## shader parameter set for a hat a frame.

## The name of the hat's node under the head part.
const NODE_NAME: String = "Hat"
## The part a hat is pinned to.
const HEAD: StringName = &"head"
## The tone a hat's sheet is drawn in, named in the Deepglow list as a colourway is (its colour,
## _hot and _dim): the wearer's colours replace it.
const STAND_IN: StringName = &"hat"

## How many times a hat has been dressed or its picture asked for, in this process: a still
## frame does neither, and a test sees it by this.
static var dressed: int = 0
## Per hero sheet's path: its crown, read once from its .json.
static var _crowns: Dictionary[String, Vector2i] = {}

## The hat worn (a cosmetic's id), &"" for none.
var id: StringName = &""
## The hat's node under the head part; null while none is worn.
var node: Sprite2D
## The box of the hat's opaque pixels at rest, in pixels from its figure's sheet pivot (as
## [method SpriteBounds.box_of] measures a figure); empty while none is worn.
var box: Rect2i = Rect2i()
## What the reach of a figure in this hat is kept by ([method SpriteBounds.reach]): its sheet's
## path and the hat's id, made as the hat goes on; "" while none is worn.
var reach_key: String = ""

var _head: Sprite2D
## The figure's sheet the hat was put on: a skin's sheet puts it on again, on that sheet's crown.
var _on: PixelSheet
## Where the hat's pivot stands in the head part's own pixels at rest, and the head's last nudge.
var _at: Vector2 = Vector2.ZERO
var _nudge: Vector2 = Vector2.ZERO
## The crown, from the figure's sheet pivot.
var _crown: Vector2i = Vector2i.ZERO


## Puts hat [param hat_id] on [param head], a part of [param sheet] (&"" takes it off): the node
## is made with the first hat and freed with the last, and only the texture changes between two
## hats or two sheets (a skin's). A sheet with no head part, or no crown, wears nothing.
func put_on(head: Sprite2D, sheet: PixelSheet, hat_id: StringName) -> void:
	if hat_id == id and sheet == _on:
		return
	id = hat_id
	_on = sheet
	var hat: PixelSheet = sheet_of(hat_id)
	if hat == null or head == null or not sheet.has_part(HEAD):
		_take_off()
		return
	var path: String = sheet.part(HEAD).atlas.resource_path
	var crown: Vector2i = crown_of(path)
	if crown == -Vector2i.ONE:
		_take_off()
		return
	_head = head
	_crown = crown - sheet.pivot
	_at = Vector2(crown - sheet.part_pivot(HEAD))
	if node == null:
		node = Sprite2D.new()
		node.name = NODE_NAME
		node.centered = false
		node.use_parent_material = true
		node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		node.visibility_layer = head.visibility_layer
		head.add_child(node)
	node.offset = -Vector2(hat.pivot)
	node.position = _at + _nudge
	var opaque: Rect2i = SpriteBounds.opaque(hat.part(StringName(hat.part_names[0])))
	box = Rect2i(opaque.position - hat.pivot + _crown, opaque.size)
	reach_key = path + SpriteBounds.HAT_MARK + hat_id


## Gives the hat worn its picture: its sheet in [param tone] for the stand-in's colours, its edges
## rimmed in [param rim] and its top lit by [param top] (black for none), as the figure's are.
func dress(tone: DeepglowTone, rim: Color, top: Color) -> void:
	if node == null:
		return
	dressed += 1
	node.texture = picture(id, tone, rim, top)


## Moves the hat with the head's nudge [param nudge] (its breath), which moves the head's
## picture and not its node.
func follow(nudge: Vector2) -> void:
	if nudge == _nudge:
		return
	_nudge = nudge
	if node != null:
		node.position = _at + nudge


func _take_off() -> void:
	box = Rect2i()
	reach_key = ""
	if node == null:
		return
	node.get_parent().remove_child(node)
	node.free()
	node = null


## Every hat's id, in the wardrobe's order.
static func ids() -> Array[StringName]:
	var found: Array[StringName] = []
	for cosmetic: StringName in Content.cosmetic_ids():
		if Content.cosmetic(cosmetic).kind == CosmeticDef.Kind.HAT:
			found.append(cosmetic)
	return found


## The sheet of hat [param hat_id], or null when it is no hat or has none.
static func sheet_of(hat_id: StringName) -> PixelSheet:
	if hat_id.is_empty():
		return null
	var def: CosmeticDef = Content.cosmetic(hat_id)
	if def == null or def.kind != CosmeticDef.Kind.HAT or not ResourceLoader.exists(def.sheet()):
		return null
	return PixelSheet.load_sheet(def.sheet())


## Hat [param hat_id]'s picture in [param tone], rimmed in [param rim] with [param top]'s light:
## its sheet dyed ([method SpriteLook.dyed]) and rimmed ([DeepglowRim]), each kept once made.
## Null when it is no hat.
static func picture(hat_id: StringName, tone: DeepglowTone, rim: Color, top: Color) -> Texture2D:
	dressed += 1
	var hat: PixelSheet = sheet_of(hat_id)
	if hat == null:
		return null
	var dyed: PixelSheet = SpriteLook.dyed(hat, Deepglow.of_colourway(STAND_IN), tone)
	return DeepglowRim.parts(dyed, rim, top)[StringName(hat.part_names[0])]


## The crown of the hero sheet baked at [param path] (a .png): the pixel of its head part a hat's
## base sits on, as its .json names it; -1,-1 when it names none.
static func crown_of(path: String) -> Vector2i:
	if _crowns.has(path):
		return _crowns[path]
	var crown := -Vector2i.ONE
	var parsed: Variant = JSON.parse_string(
		FileAccess.get_file_as_string(path.get_basename() + ".json")
	)
	if parsed is Dictionary:
		var described: Dictionary = parsed
		var xy: Array = described.get("crown", [])
		if xy.size() == 2:
			var x: float = xy[0]
			var y: float = xy[1]
			crown = Vector2i(roundi(x), roundi(y))
	_crowns[path] = crown
	return crown
