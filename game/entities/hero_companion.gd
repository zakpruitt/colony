class_name HeroCompanion
extends Node2D
## Something of a hero's that lives beside its figure and is not one of its parts
## (docs/style-bible.md): the Shepherd's lamb, the Charmer's snake, the mist the Reaper stands in.
## Each is a script of its own, `<class id>_companion.gd` in [constant DIR], extending this class; a
## class with no script has none.
##
## Its [CharacterSprite] makes it ([method make]) with the figure's look and parts. It is the first
## child of the sprite's Mirror, so it is drawn behind the figure, mirrors with its hero and fades
## with it; what shows before the figure it draws on [member front] ([method _open_front]). Both
## draw in the figure's material: a status's tint, a hit's white and its hero's colourway and effect
## are on them as on the figure. Nothing it draws is a [Sprite2D] cut from the sheet, so it is not
## counted in the figure's bounds ([SpriteBounds]), and neither is a part of the sheet that it plays
## itself ([method _take_part]).
##
## The hero's [HeroLife] moves it on once a frame ([method advance]), but not while the world
## catches up after a stall, tells it how its hero is posed ([method pose]) and when it blinks
## ([method blink]), and hands it the parts' textures and the colours worn ([method dress],
## [method dye]).
##
## The drawer of an ability or a strike may show it in its place: from [method take] until
## [method give_back] nothing of it is drawn, and [method place] says where it was.

const DIR: String = "res://game/entities/companions"
## How far apart in their lives two of a class start, in seconds times the sprite's phase.
const SPREAD: float = 11.0

## Per class id, the script of its companion, null for a class with none: looked for once.
static var _scripts: Dictionary[StringName, GDScript] = {}

## The colours its hero is drawn in.
var tone: DeepglowTone
## True while a drawer shows it in its place.
var taken: bool = false
## True from its hero's fall until the hero is half way back onto its feet.
var down: bool = false
## Seconds of its life. They stand still while the world catches up, and while it is not seen.
var clock: float = 0.0
## The canvas before the figure; null for a companion that shows only behind it.
var front: Node2D

var _sprite: CharacterSprite
var _mirror: Node2D
var _rig: Node2D
var _sheet: PixelSheet
## The figure's parts, by name, but for those this plays itself.
var _parts: Dictionary[StringName, Sprite2D] = {}
## How far its hero walks, from 0 to 1, and whether it has fallen, as last posed.
var _walking: float = 0.0
var _fallen: bool = false
## Whether it had fallen the frame before, and how far over it lay, in radians.
var _was_fallen: bool = false
var _over: float = 0.0


## The companion of class [param class_id] for [param sprite], drawn from [param sheet] with
## [param parts] (what it plays itself is taken out of them), [param phase] of a turn along its
## life; null for a class with none. It is put in the sprite's Mirror here.
static func make(
	class_id: StringName,
	sprite: CharacterSprite,
	sheet: PixelSheet,
	parts: Dictionary[StringName, Sprite2D],
	phase: float
) -> HeroCompanion:
	var script: GDScript = script_of(class_id)
	if script == null:
		return null
	var made: HeroCompanion = script.new()
	made.name = "Companion"
	made.tone = HeroLooks.class_tone(class_id)
	made.clock = SPREAD * phase
	made.material = sprite.look.figure
	made.visibility_layer |= WorldGlow.LAYER
	made._sprite = sprite
	made._mirror = sprite.get_node("Mirror")
	made._rig = sprite.get_node("Mirror/Rig")
	made._sheet = sheet
	made._parts = parts
	made._mirror.add_child(made)
	made._mirror.move_child(made, 0)
	made._begin()
	return made


## The script of [param class_id]'s companion; null for a class with none.
static func script_of(class_id: StringName) -> GDScript:
	if not _scripts.has(class_id):
		var path: String = "%s/%s_companion.gd" % [DIR, class_id]
		_scripts[class_id] = load(path) as GDScript if ResourceLoader.exists(path) else null
	return _scripts[class_id]


## An ability's drawer shows it instead, from now until [method give_back].
func take() -> void:
	_show_taken(true)


## Its place is its own again, as it would stand there now.
func give_back() -> void:
	_show_taken(false)


## Where it is, in world pixels, for a drawer that takes it from there: the snake's or the lamb's
## head.
func place() -> Vector2:
	var seen: Transform2D = _sprite.transform * _mirror.transform * transform
	var home: Node2D = _sprite.get_parent() as Node2D
	if home != null:
		seen = home.transform * seen
	return seen * head()


## Moves it on by [param delta] seconds. Its hero's [HeroLife] calls this once a frame.
func advance(delta: float) -> void:
	if not _mirror.is_visible_in_tree():
		return
	clock += delta
	_follow_fall()
	if not taken:
		_move(delta)


## Its hero is posed: how far it walks ([param walking], 0 to 1), and whether it has fallen.
func pose(fallen: bool, walking: float) -> void:
	_fallen = fallen
	_walking = walking


## Its hero's eyes shut, or open again: one with eyes of its own blinks with them.
func blink(_shut: bool) -> void:
	pass


## The figure's parts are drawn with [param _textures] from now on, by the parts' names.
func dress(_textures: Dictionary[StringName, Texture2D]) -> void:
	pass


## Its hero is drawn in [param worn]'s colours from now on.
func dye(worn: DeepglowTone) -> void:
	tone = worn
	queue_redraw()
	if front != null:
		front.queue_redraw()


## Made, in its place, with everything above given: what a script of its own sets up, once.
func _begin() -> void:
	pass


## The clock has moved on by [param _delta] seconds: what a script of its own shows of that.
func _move(_delta: float) -> void:
	pass


## The point [method place] tells, in this node's pixels: its hero's feet, unless a script says
## otherwise.
func head() -> Vector2:
	return Vector2.ZERO


## Makes [member front], which [param drawer] draws whenever it is asked to redraw.
func _open_front(drawer: Callable) -> void:
	front = Node2D.new()
	front.name = "CompanionFront"
	front.material = material
	front.visibility_layer = visibility_layer
	front.draw.connect(drawer)
	_mirror.add_child(front)


## Takes part [param key] of the sheet off the figure, to be drawn here instead: it is posed, given
## textures and measured with the figure's parts no longer, and is not seen. What is returned holds
## the picture drawn here, which must not be a region of the sheet: the bounds count those.
func _take_part(key: StringName) -> Sprite2D:
	var part: Sprite2D = _parts.get(key, null)
	if part == null:
		return null
	_parts.erase(key)
	part.texture = null
	part.visible = false
	# The floor was found under every part of the sheet, this one with them.
	_sprite.hulls.find_floor(_parts, SheetHulls.of(_sheet, HeroPoses.path_of(_sheet)), _sheet)
	return part


## Stands [param item] (this, or [member front]) upright on the floor its hero stands or lies on,
## mirrored with it; a hero on its feet has it where the figure is.
func _stand(item: Node2D) -> void:
	var placed: Transform2D = Transform2D.IDENTITY
	if _sprite.rotation != 0.0:
		var size: Vector2 = _sprite.scale
		var box := Rect2(SpriteBounds.box_of(_sprite))
		var low: float = SpriteBounds.floor_edge(_sprite, box, _mirror.scale.x < 0.0)
		# The row a figure stands on is one pixel deep, lying as it stands.
		var row: float = roundf(low - cos(_sprite.rotation) * size.y)
		var upright := Transform2D(0.0, size, 0.0, Vector2(_sprite.position.x, row))
		placed = (_sprite.transform * _mirror.transform).affine_inverse()
		placed = placed * upright * _mirror.transform
	if item.transform != placed:
		item.transform = placed


## Lies down as its hero falls, and is up again as the hero, rising, is half way there.
func _follow_fall() -> void:
	var over: float = absf(_sprite.rotation)
	if not _fallen:
		down = false
	elif not _was_fallen or over > _over:
		down = true
	elif over < _over and over < PI / 4.0:
		down = false
	_was_fallen = _fallen
	_over = over


func _show_taken(is_taken: bool) -> void:
	taken = is_taken
	visible = not is_taken
	if front != null:
		front.visible = not is_taken
