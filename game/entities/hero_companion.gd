class_name HeroCompanion
extends Node2D
## Something of a hero's that lives beside its figure and is not one of its parts
## (docs/style-bible.md): the Shepherd's lamb, the Charmer's snake, the mist the Reaper stands in.
## Each is a script of its own, `<class id>_companion.gd` in [constant DIR], extending this class; a
## class with no script has none.
##
## Its [CharacterSprite] makes it ([method make]) with the figure's look and parts. It is the first
## child of the sprite's Mirror, so it is drawn behind the figure, mirrors with its hero and fades
## with it; what shows before the figure, or rides a part of it, it draws on canvases of its own
## ([method _open_canvas]). All draw in the figure's material: a status's tint, a hit's white and
## its hero's colourway and effect are on them as on the figure. Nothing it draws is a [Sprite2D]
## cut from the sheet, so it is not counted in the figure's bounds ([SpriteBounds]), and neither is
## a part of the sheet that it plays itself ([method _take_part]).
##
## The hero's [HeroLife] calls it once a frame ([method advance]), with no time gone by while the
## world catches up after a stall, tells it how its hero is posed ([method pose]) and when it
## blinks ([method blink]), and hands it the parts' textures and the colours worn ([method dress],
## [method dye]). What a companion shows moves in whole pixels, a few a second, at a beat of its own
## ([RiderBeat]).
##
## The drawer of an ability or a strike may show it in its place, a frame at a time
## ([SpriteLoans]): it is not drawn in a frame in which it is taken ([method take]), though it lives
## on, and [method place] says where it is. What is taken is the thing that lives beside its hero:
## the lamb, the snake, the moths, the puck. What a script draws on its hero's own figure or floor
## stays ([method _taken_things]).

const DIR: String = "res://game/entities/companions"
## How far apart in their lives two of a class start, in seconds times the sprite's phase.
const SPREAD: float = 11.0
## From a pixel's corner to its middle, which is what a pose turns.
const CENTRE: Vector2 = Vector2(0.5, 0.5)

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
var _sprite: CharacterSprite
var _mirror: Node2D
var _rig: Node2D
var _sheet: PixelSheet
## The figure's parts, by name, but for those this plays itself.
var _parts: Dictionary[StringName, Sprite2D] = {}
## What it draws on besides itself ([method _open_canvas]), and what of all it draws on a drawer
## takes.
var _canvases: Array[Node2D] = []
var _loose: Array[Node2D] = []
## Per canvas, the part it is over by its name and as it is drawn; &"" and null for one over the
## whole figure.
var _ridden: Array[StringName] = []
var _carriers: Array[Sprite2D] = []
## How far its hero walks, from 0 to 1, and whether it has fallen, as last posed.
var _walking: float = 0.0
var _fallen: bool = false
## Whether it had fallen the frame before, and how far over it lay, in radians.
var _was_fallen: bool = false
var _over: float = 0.0
var _beat := RiderBeat.new()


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
	made._loose = made._taken_things()
	return made


## The script of [param class_id]'s companion; null for a class with none.
static func script_of(class_id: StringName) -> GDScript:
	if not _scripts.has(class_id):
		var path: String = "%s/%s_companion.gd" % [DIR, class_id]
		_scripts[class_id] = load(path) as GDScript if ResourceLoader.exists(path) else null
	return _scripts[class_id]


## An ability's drawer shows it instead, in this frame: asked for in every frame that it does, of
## the sprite that [method World.character] has then.
func take() -> void:
	_sprite.loans.ask_companion()
	if not taken:
		_show_taken(true)


## It is its own again at once, where it would stand by now; without it, from the first frame in
## which nobody takes it.
func give_back() -> void:
	if taken:
		_show_taken(false)
		_move(0.0)


## Where it is, in world pixels, for a drawer that takes it from there: the snake's or the lamb's
## head.
func place() -> Vector2:
	var seen: Transform2D = _sprite.transform * _mirror.transform * transform
	var home: Node2D = _sprite.get_parent() as Node2D
	if home != null:
		seen = home.transform * seen
	return seen * head()


## Moves it on by [param delta] seconds, or only keeps it by its hero for 0. Its hero's [HeroLife]
## calls this once a frame.
func advance(delta: float) -> void:
	_follow_pose()
	var seconds: float = _beat.due(_mirror, delta)
	if seconds < 0.0 or not _mirror.is_visible_in_tree():
		return
	clock += seconds
	_follow_fall()
	_move(seconds)


## Its hero is posed: how far it walks ([param walking], 0 to 1), and whether it has fallen.
func pose(fallen: bool, walking: float) -> void:
	_fallen = fallen
	_walking = walking


## Its hero's eyes shut, or open again: one with eyes of its own blinks with them.
func blink(_shut: bool) -> void:
	pass


## The figure's parts are drawn with [param _textures] from now on, by the parts' names: in other
## colours or light, or in another pose.
func dress(_textures: Dictionary[StringName, Texture2D]) -> void:
	_see_ridden()


## Its hero is drawn in [param worn]'s colours from now on.
func dye(worn: DeepglowTone) -> void:
	tone = worn
	queue_redraw()
	for canvas: Node2D in _canvases:
		canvas.queue_redraw()


## Whether its hero's idle extras that start at [method head] may ([HeroSparks]).
func sheds() -> bool:
	return not taken and not down


## Whether it plays part [param key] of its hero's sheet itself: the part is off the figure, posed,
## measured and cut with it no longer.
func plays(key: StringName) -> bool:
	return _sheet.has_part(key) and not _parts.has(key)


## Made, in its place, with everything above given: what a script of its own sets up, once.
func _begin() -> void:
	pass


## What it draws on that a drawer takes: all of it, unless a script says otherwise.
func _taken_things() -> Array[Node2D]:
	var things: Array[Node2D] = [self]
	things.append_array(_canvases)
	return things


## Its hero is posed anew, as it is every frame: what has to be right on the figure at once.
func _follow_pose() -> void:
	for index: int in _carriers.size():
		var part: Sprite2D = _carriers[index]
		if part != null and part.offset != _canvases[index].position:
			_canvases[index].position = part.offset  # the part breathes


## [param _delta] seconds have gone by, none in a stall or when it is given back: what a script of
## its own shows of that.
func _move(_delta: float) -> void:
	pass


## The point [method place] tells, in this node's pixels: its hero's feet, unless a script says
## otherwise.
func head() -> Vector2:
	return Vector2.ZERO


## A canvas of its own, which [param drawer] draws whenever it is asked to redraw: over the figure,
## mirrored with it, or, given a part's name in [param over], over that part, in the part's pixels.
## It moves with the part, and is not seen while the pose its hero holds has drawn that part anew
## ([HeroPoses]).
func _open_canvas(drawer: Callable, over: StringName = &"") -> Node2D:
	var canvas := Node2D.new()
	canvas.name = "Companion%d" % (_canvases.size() + 1)
	canvas.material = material
	canvas.visibility_layer = visibility_layer
	canvas.draw.connect(drawer)
	var carrier: Sprite2D = null if over.is_empty() else _parts[over]
	(carrier if carrier != null else _mirror).add_child(canvas)
	_canvases.append(canvas)
	_ridden.append(over)
	_carriers.append(carrier)
	return canvas


## Shows each canvas over a part, but for one whose part is drawn anew.
func _see_ridden() -> void:
	for index: int in _canvases.size():
		if not _ridden[index].is_empty():
			var anew: bool = HeroPoses.drawn_anew(_sprite.look.drawn_sheet, _ridden[index])
			_let_see(_canvases[index], not anew)


## Shows [param canvas] when [param seen], but for one that a drawer has taken.
func _let_see(canvas: Node2D, seen: bool) -> void:
	var shown: bool = seen and not (taken and _loose.has(canvas))
	if canvas.visible != shown:
		canvas.visible = shown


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


## Stands [param item] (this, or a canvas of its) upright on the floor its hero stands or lies on,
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
	for thing: Node2D in _loose:
		thing.visible = not is_taken
	_see_ridden()


## The pixel here that canvas pixel [param spot] of part [param key] is on, as its hero is posed.
func _spot_on(key: StringName, spot: Vector2) -> Vector2:
	var part: Sprite2D = _parts[key]
	return (_rig.transform * (part.transform * (part.offset + spot + CENTRE))).floor()


## The whole pixel of the world its hero's feet are on, from which what lies on the floor is
## dithered: it stays as it is as the hero walks over it.
func _world_column() -> int:
	return floori(_sprite.position.x / maxf(absf(_sprite.scale.x), 0.001))


## The colour the rim gives a figure's black at an edge in [param worn]'s colours, lit from above by
## [param light] where nothing is over it ([DeepglowRim]).
static func _rimmed(worn: DeepglowTone, light: Color) -> Color:
	var fill: Color = Deepglow.colour(&"fill")
	var edge: Color = worn.colour * DeepglowRim.EDGE
	var above: Color = light * DeepglowRim.TOP
	return Color(
		maxf(fill.r, maxf(edge.r, above.r)),
		maxf(fill.g, maxf(edge.g, above.g)),
		maxf(fill.b, maxf(edge.b, above.b))
	)


## The world's ordered dither ([constant AmbienceMood.DITHER]) at whole pixel [param x] of row
## [param y]: a share between 0 and 1.
static func dither(x: int, y: int) -> float:
	return (AmbienceMood.DITHER[(y & 3) * 4 + (x & 3)] + 0.5) / 16.0
