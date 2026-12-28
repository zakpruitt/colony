class_name HeroLife
extends Node2D
## The signs of life a hero's still pixels cannot hold (docs/style-bible.md): eyes that blink now
## and then, the Tinker's drone hovering beside it with its blades spinning, and the lamp on the
## Tinker's pack blinking.
##
## A child of its [CharacterSprite]'s Mirror, after the Rig, made by the sprite for a hero's sheet
## ([method make]). Its clock is its own, moved on by the frame's time in its own [method _process]
## at [constant PROCESS_PRIORITY], so a stunned hero's drone still hovers and a blink ends on time,
## and a pose replayed (a fallen hero rising is posed anew each frame) never moves it. The sprite
## tells it, each pose, whether the figure flashes or has fallen and how the body is posed. It draws
## with the body's material, so what it holds flashes, tints and glows as the body does.
##
## It holds the drone, taken off the body: it stands at the drone's place, mirrored with the facing
## and bobbing by whole pixels, and draws the drone's blades; a fallen hero's drone takes the body's
## pose again, to fall and lie with it. A blink and the lamp are drawn by giving the part they are
## on a copy of its texture with those pixels changed, made once for each set of rimmed parts and
## kept, so they ride the part through every pose and mirror and cost nothing a frame. Nothing it
## shows changes while the [World] catches up after a stall, and its eyes are open then.

const BLINK: float = 0.11
const BLINK_EVERY: Array[float] = [3.1, 3.7, 4.3]
const DRONE_BOB: float = 2.0
## Radians a second of the drone's bob.
const DRONE_PACE: float = 3.2
const BLADES_PER_SECOND: float = 22.0
const LAMP: Vector2i = Vector2i(7, 14)
## The class whose part carries the lamp, and the part.
const LAMP_CLASS: StringName = &"tinker"
const LAMP_PART: StringName = &"body"
## Seconds of one turn of the lamp, of which the first LAMP_LIT it shows its own colour.
const LAMP_EVERY: float = 1.3
const LAMP_LIT: float = 0.3
## The part that hovers on its own.
const DRONE: StringName = &"drone"
## After the World (1): the heroes are posed this frame.
const PROCESS_PRIORITY: int = 20

## How many sets of changed textures have been made in this process.
static var made: int = 0
## Per set of rimmed parts (by its first part's texture): the parts with their eyes shut or their
## lamp dim, by part name.
static var _kept: Dictionary[Texture2D, Dictionary] = {}

## What lives beside the figure, moved on, posed, dressed and dyed with it; null for a class with
## none.
var companion: HeroCompanion
## What its sprite lends for a frame, which ends here when the sprite has not moved on in it; null
## for a life with no sprite.
var loans: SpriteLoans

## Seconds of its life, standing still while the world catches up.
var _clock: float = 0.0
## Seconds between blinks, and how far into that cycle its clock starts.
var _every: float = BLINK_EVERY[0]
var _start: float = 0.0
var _world: World
var _sheet: PixelSheet
## The parts it draws on: those with eyes, and the lamp's.
var _parts: Dictionary[StringName, Sprite2D] = {}
var _eyed: Array[StringName] = []
var _lamp: bool = false
## Per part, its texture as drawn (rimmed), and with its eyes shut or its lamp dim.
var _open: Dictionary[StringName, Texture2D] = {}
var _changed: Dictionary = {}
var _drone: Sprite2D
## The blades' colour, the two rows they show (in the drone's canvas pixels), and the one shown.
var _colour: Color = Color.WHITE
var _full: Array[Rect2] = []
var _gapped: Array[Rect2] = []
var _blades: Array[Rect2] = []
var _origin: Vector2 = Vector2.ZERO
var _shut: bool = false
## True while a blink that came due during a flash, a fall or a stall is let pass.
var _skipped: bool = false
var _dim: bool = false
## The colour of the lamp while dim: the dim of the colours the hero is drawn in.
var _lamp_dim: Color
## The figure as last posed: flashing white, fallen, and its body's transform.
var _flashing: bool = false
var _fallen: bool = false
var _body: Transform2D = Transform2D.IDENTITY


## The life of a hero of [param class_id] drawn from [param sheet] with [param parts] (its Sprite2D
## parts by name) on [param rig], the [param place]-th sprite made, at [param phase] of a turn
## (the sprite's own). Takes the drone, if the sheet has one, off the rig. The caller adds it to
## the Mirror after the rig.
static func make(
	class_id: StringName,
	sheet: PixelSheet,
	parts: Dictionary[StringName, Sprite2D],
	rig: CanvasItem,
	place: int,
	phase: float
) -> HeroLife:
	var life := HeroLife.new()
	life.name = "Life"
	life.process_priority = PROCESS_PRIORITY
	life.visibility_layer |= WorldGlow.LAYER
	life.material = rig.material
	life._sheet = sheet
	life._every = BLINK_EVERY[place % BLINK_EVERY.size()]
	# Never shut as it is made: the first blink comes somewhere in its first cycle.
	life._start = phase * (life._every - BLINK)
	for key: StringName in parts:
		if not sheet.eyes(key).is_empty():
			life._eyed.append(key)
			life._parts[key] = parts[key]
	if class_id == LAMP_CLASS and parts.has(LAMP_PART):
		life._lamp = true
		life._parts[LAMP_PART] = parts[LAMP_PART]
	var tone: DeepglowTone = HeroLooks.class_tone(class_id)
	life._lamp_dim = tone.dim
	if parts.has(DRONE):
		life._hold_drone(parts[DRONE], tone.colour)
	return life


## True while the eyes are shut.
func blinking() -> bool:
	return _shut


## The blades shown now, in the drone's canvas pixels; empty for a hero with no drone.
func blades() -> Array[Rect2]:
	return _blades


## Draws on [param rimmed], the parts' textures as the figure now draws them from [param sheet],
## with the changes worked out for them once.
func dress(rimmed: Dictionary[StringName, Texture2D], sheet: PixelSheet) -> void:
	_sheet = sheet
	_open = rimmed
	_changed = _changed_of(rimmed)
	for key: StringName in _parts:
		var shown: bool = _shut if _eyed.has(key) else _dim
		_give(key, shown)
	if companion != null:
		companion.dress(rimmed)


## Takes [param tone]'s colours for the drone's blades and the lamp while dim: a hero's colourway
## put on or taken off. Call it before the parts are dressed anew ([method dress]).
func dye(tone: DeepglowTone) -> void:
	_lamp_dim = tone.dim
	if _colour != tone.colour:
		_colour = tone.colour
		queue_redraw()
	if companion != null:
		companion.dye(tone)


## Moves its clock on by [param delta] seconds, unless the world is catching up, and shows what
## it has come to. Called once a frame; tests call it directly.
func advance(delta: float) -> void:
	if loans != null:
		loans.end_still_frame()
	var seconds: float = 0.0 if _stalled() else delta
	_clock += seconds
	if companion != null:
		companion.advance(seconds)  # in a stall it stays by its hero, and no older
	_show()


## Shows the figure as posed: flashing white when [param flashing], fallen when [param fallen], its
## body posed by [param body], [param walking] of the way (0 to 1) into its walk.
func pose(flashing: bool, fallen: bool, body: Transform2D, walking: float = 0.0) -> void:
	_flashing = flashing
	_fallen = fallen
	_body = body
	if companion != null:
		companion.pose(fallen, walking)
	_show()


func _process(delta: float) -> void:
	advance(delta)


## Shows what its clock has come to on the figure as last posed.
func _show() -> void:
	var flashing: bool = _flashing
	var fallen: bool = _fallen
	var cycle: float = fposmod(_clock + _start, _every)
	var due: bool = cycle >= _every - BLINK and not _eyed.is_empty()
	if not due:
		_skipped = false
	elif flashing or fallen or _stalled():
		_skipped = true
	var shut: bool = due and not _skipped
	if shut != _shut:
		_shut = shut
		for key: StringName in _eyed:
			_give(key, shut)
		if companion != null:
			companion.blink(shut)
	if _lamp:
		var dim: bool = fposmod(_clock, LAMP_EVERY) >= LAMP_LIT
		if dim != _dim:
			_dim = dim
			_give(LAMP_PART, dim)
	if _drone == null:
		return
	var place: Transform2D = _body
	if not fallen:
		place = Transform2D(0.0, Vector2(0.0, -roundf(DRONE_BOB * sin(DRONE_PACE * _clock))))
	if place != transform:
		transform = place
	var turned: Array[Rect2] = (
		_full if posmod(floori(_clock * BLADES_PER_SECOND), 2) == 0 else _gapped
	)
	if not is_same(turned, _blades):
		_blades = turned
		queue_redraw()


func _enter_tree() -> void:
	_world = World.above(self)


func _draw() -> void:
	for blade: Rect2 in _blades:
		draw_rect(Rect2(blade.position + _origin, blade.size), _colour)


func _stalled() -> bool:
	return _world != null and _world.catching_up()


## Gives part [param key] its changed texture when [param changed], its own otherwise.
func _give(key: StringName, changed: bool) -> void:
	if changed and _changed.has(key):
		_parts[key].texture = _changed[key]
	elif _open.has(key):
		_parts[key].texture = _open[key]


## Takes [param drone] off the body to hover here, and works out its blades: one row above its top,
## its width across, and that row without its ends and its middle.
func _hold_drone(drone: Sprite2D, colour: Color) -> void:
	_drone = drone
	_colour = colour
	var box: Rect2i = SpriteBounds.opaque(drone.texture as AtlasTexture)
	var left: int = box.position.x
	var right: int = box.end.x - 1
	var middle: int = (left + right) / 2
	var row: int = box.position.y - 1
	_full = [Rect2(left, row, right - left + 1, 1)]
	_gapped = [
		Rect2(left + 1, row, middle - left - 1, 1), Rect2(middle + 1, row, right - middle - 1, 1)
	]
	_blades = _full
	_origin = -Vector2(_sheet.pivot)
	drone.get_parent().remove_child(drone)
	add_child(drone)


## [param rimmed]'s parts with their eyes shut (the Deepglow fill) and the lamp dim, by part name,
## for the parts this life draws on. Made once for each set of rimmed parts. Both changes are in one
## copy: a sheet with eyes on the lamp's part would show its eyes shut while the lamp is dim, and
## its lamp dim while it blinks.
func _changed_of(rimmed: Dictionary[StringName, Texture2D]) -> Dictionary:
	if _parts.is_empty() or rimmed.is_empty():
		return {}
	var first: AtlasTexture = rimmed.values()[0] as AtlasTexture
	if _kept.has(first):
		return _kept[first]
	var changed: Dictionary = {}
	var image: Image = SpriteBounds.image_of(first.atlas) if first != null else null
	if image == null:
		_kept[first] = changed
		return changed
	image = image.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	var fill: Color = Deepglow.colour(&"fill")
	for key: StringName in _eyed:
		var corner := Vector2i((rimmed[key] as AtlasTexture).region.position)
		for eye: Vector2i in _sheet.eyes(key):
			image.set_pixelv(corner + eye, fill)
	if _lamp:
		var corner := Vector2i((rimmed[LAMP_PART] as AtlasTexture).region.position)
		image.set_pixelv(corner + LAMP, _lamp_dim)
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	# Named for its sheet, as the rimmed copy is: SpriteBounds measures a part by its sheet's path,
	# and no pixel here changes its alpha.
	texture.set_path_cache(first.atlas.resource_path)
	for key: StringName in _parts:
		var region := AtlasTexture.new()
		region.atlas = texture
		region.region = (rimmed[key] as AtlasTexture).region
		changed[key] = region
	made += 1
	_kept[first] = changed
	return changed
