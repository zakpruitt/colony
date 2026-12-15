class_name HeroCloth
extends Node2D
## The ribbon a hero trails in its class's colour (docs/style-bible.md): a short chain of links
## that hangs from a point on the hero's head and lags behind it as it stands, runs and turns.
##
## A child of its [CharacterSprite], made and told what it rides by the sprite
## ([method make]); it reads the posed head each frame, so it leans, squashes, lifts, bobs and
## mirrors as the figure does, and it draws with the sprite's copy of the figure's flash material
## (a hit's white, a status's tint, the class's [HeroMaterial], lit from a lower brightness than
## the figure's, as the sheet's overlay is). It moves once a frame in its own
## [method _process], after the [World] has placed and posed the heroes, by the frame's time capped
## at [constant MAX_STEP].
##
## Its links live in the sprite's parent's pixels, divided by the sprite's own scale (the world's,
## for a hero in the [World]): gravity is the world's, so a fallen hero's ribbon lies on the
## floor, and its pixels are whole pixels of the figure's grid. They are drawn through the inverse
## of the sprite's transform, at [constant Z] (absolute): behind every hero's figure, its own and
## its neighbours', so in the formation a ribbon passes behind the hero it reaches.

const MAX_LINKS: int = 12
## Class id -> [anchor: Vector2i, links: int, link length: float]. The anchor is a pixel of the
## class's 32x32 canvas at rest; each link eases toward one link length behind the one before.
const CLOTHS: Dictionary[StringName, Array] = {
	&"knight": [Vector2i(11, 14), 12, 2.1],
	&"mage": [Vector2i(18, 0), 7, 1.7],
	&"rogue": [Vector2i(12, 14), 9, 1.9],
	&"cleric": [Vector2i(9, 17), 6, 1.6],
	&"ranger": [Vector2i(11, 14), 9, 1.9],
	&"bard": [Vector2i(9, 16), 6, 1.6],
	&"tinker": [Vector2i(8, 12), 5, 1.6],
	&"witch_doctor": [Vector2i(9, 11), 7, 1.8],
}
## Classes whose ribbon is one row deep: the Mage's hat tail is thin.
const ONE_ROW: Array[StringName] = [&"mage"]

## The longest frame the ribbon moves by, in seconds: a stall does not fling it.
const MAX_STEP: float = 0.1
## A move in one frame further than this many pixels, and further than JUMP_RUNS times what the
## world's fastest run ([constant World.RUN_SPEED]) covers in that frame at the pace, is a hero
## placed, not moved: the ribbon is laid out anew behind it.
const JUMP: float = 16.0
const JUMP_RUNS: float = 2.0
## Under the heroes' figures ([constant World.DEEPGLOW_Z]), over the darkness and the flames' glow
## it shares a z with (the characters come after them), under the veil.
const Z: int = World.DEEPGLOW_Z - 1
## How much lower than the one before each link rests, in pixels; a hero lying on the floor
## lets it hang a whole link length lower instead.
const DROP: float = 0.5
## The wave along the ribbon: radians a second, radians from one link to the next, and its
## height in pixels at the anchor and how much that grows each link.
const WAVE_SPEED: float = 5.0
const WAVE_SHIFT: float = 0.8
const WAVE_HEIGHT: float = 0.5
const WAVE_GROWTH: float = 0.12
## The share of its gap a link has still to close after a second of easing; each link further
## out eases EASE_FADE more slowly.
const EASE_LEFT: float = 1e-7
const EASE_FADE: float = 0.03
## No link is further than this many link lengths from the one before.
const STRETCH: float = 1.5
## The colour runs from hot at the anchor to the class colour over HOT_SHARE of the length, then
## down to the class colour times END_SHADE at the end.
const HOT_SHARE: float = 0.3
const END_SHADE: float = 0.45
## The second row, one pixel under the first, at UNDER_SHADE of its colour, along the first
## UNDER_SHARE of the length.
const UNDER_SHADE: float = 0.8
const UNDER_SHARE: float = 0.75
## After the World (1) and its glow (10): the heroes are placed and posed this frame.
const PROCESS_PRIORITY: int = 20
## The most pixels one segment can cover, both rows: a link at most STRETCH of the longest link
## length away, and one more row where the floor holds it.
const SEGMENT_PIXELS: int = 12

var _links: PackedVector2Array = []
## Per link, the colour of its segment's first row and of its second (transparent for none).
var _colours: PackedColorArray = []
var _under: PackedColorArray = []
var _length: float = 0.0
## True for a ribbon two rows deep.
var _two_rows: bool = true
## The anchor's point in the head's own pixels (the canvas pixel's centre), at rest.
var _anchor: Vector2 = Vector2.ZERO
## The body at rest, facing right, in pixels from the pivot pixel: what a fallen hero lies on.
var _box: Rect2 = Rect2()
var _sprite: Node2D
var _mirror: Node2D
var _rig: Node2D
var _head: Sprite2D
var _world: World
var _laid: bool = false
var _time: float = 0.0
## Where along its wave this ribbon starts, in radians: two heroes of one class wave apart.
var _wave_phase: float = 0.0
## The pixels drawn this frame and their colours, the first [member _drawn] of them.
var _pixels: PackedVector2Array = []
var _pixel_colours: PackedColorArray = []
var _drawn: int = 0


## The ribbon of class [param class_id], drawn from [param sheet], riding [param head] under
## [param mirror] and [param rig], drawn with [param flash], its wave [param phase] of a turn along
## (the sprite's own phase); null for a class with no row in [constant CLOTHS]. The caller adds it
## as the last child of the sprite.
static func make(
	class_id: StringName,
	sheet: PixelSheet,
	mirror: Node2D,
	rig: Node2D,
	head: Sprite2D,
	flash: Material,
	phase: float = 0.0
) -> HeroCloth:
	if not CLOTHS.has(class_id) or head == null:
		return null
	var row: Array = CLOTHS[class_id]
	var cloth := HeroCloth.new()
	cloth.name = "Cloth"
	cloth.material = flash
	cloth.process_priority = PROCESS_PRIORITY
	cloth.z_index = Z
	cloth.z_as_relative = false
	cloth._wave_phase = TAU * phase
	cloth._mirror = mirror
	cloth._rig = rig
	cloth._head = head
	var pixel: Vector2i = row[0]
	var links_in_row: int = row[1]
	cloth._anchor = Vector2(pixel) + Vector2(0.5, 0.5)
	cloth._length = row[2]
	cloth._box = _body_box(sheet)
	var count: int = mini(links_in_row, MAX_LINKS)
	cloth._links.resize(count)
	cloth._two_rows = not ONE_ROW.has(class_id)
	cloth._paint(HeroLooks.class_tone(class_id), count, cloth._two_rows)
	cloth._pixels.resize(count * SEGMENT_PIXELS)
	cloth._pixel_colours.resize(count * SEGMENT_PIXELS)
	return cloth


## Paints the ribbon in [param tone]'s colours from now on: a hero's colourway put on or taken off.
func dye(tone: DeepglowTone) -> void:
	_paint(tone, _links.size(), _two_rows)
	if _laid:
		_raster()
		queue_redraw()


## The ribbon's links, in the world, anchor first.
func links() -> PackedVector2Array:
	return _links


## The pixels the ribbon draws, in the same pixels as [method links].
func pixels() -> PackedVector2Array:
	return _pixels.slice(0, _drawn)


## The colour the ribbon draws at [param pixel] (the one on top), transparent where it draws none.
func colour_at(pixel: Vector2i) -> Color:
	var found: Color = Color.TRANSPARENT
	for index: int in _drawn:
		if Vector2i(_pixels[index]) == pixel:
			found = _pixel_colours[index]
	return found


func _enter_tree() -> void:
	_sprite = get_parent() as Node2D
	_world = null
	var above: Node = _sprite
	while above != null and _world == null:
		_world = above as World
		above = above.get_parent()


func _process(delta: float) -> void:
	step(delta)


## Moves the ribbon on by [param delta] seconds (at most [constant MAX_STEP]): each link eases
## toward its place behind the one before. Laid out straight instead on its first frame, after
## the hero was placed somewhere new (see [constant JUMP]), and while the world catches up.
## Called once a frame; tests call it directly.
func step(delta: float) -> void:
	if _sprite == null or not is_visible_in_tree():
		return
	if modulate != _mirror.modulate:
		modulate = _mirror.modulate
	var zoom: float = maxf(absf(_sprite.scale.y), 0.001)
	var anchor: Vector2 = _anchor_now(zoom)
	var floor_edge: float = floorf(_floor_edge(zoom))
	var behind: float = 1.0 if _mirror.scale.x < 0.0 else -1.0
	var drop: float = lerpf(DROP, _length, absf(sin(_sprite.rotation)))
	var count: int = _links.size()
	var jump: float = maxf(JUMP, JUMP_RUNS * World.RUN_SPEED * GamePace.RATE * delta / zoom)
	var placed: bool = not _laid or anchor.distance_to(_links[0]) > jump
	if placed or (_world != null and _world.catching_up()):
		_laid = true
		var along: Vector2 = Vector2(behind * _length, drop).normalized() * _length
		for index: int in count:
			_links[index] = _above_floor(anchor + along * index, index, floor_edge)
	else:
		var seconds: float = minf(delta, MAX_STEP)
		_time += seconds
		_links[0] = _above_floor(anchor, 0, floor_edge)
		var reach: float = STRETCH * _length
		for index: int in range(1, count):
			var before: Vector2 = _links[index - 1]
			var wave: float = sin(_time * WAVE_SPEED - index * WAVE_SHIFT + count + _wave_phase)
			wave *= WAVE_HEIGHT + WAVE_GROWTH * index
			var target: Vector2 = before + Vector2(behind * _length, drop + wave)
			var share: float = 1.0 - pow(EASE_LEFT, seconds * (1.0 - EASE_FADE * index))
			var at: Vector2 = _links[index].lerp(target, share)
			at = before + (at - before).limit_length(reach)
			_links[index] = _above_floor(at, index, floor_edge)
	_raster()
	queue_redraw()


func _draw() -> void:
	if _sprite == null:
		return
	var zoom: float = maxf(absf(_sprite.scale.y), 0.001)
	draw_set_transform_matrix(
		(
			_sprite.transform.affine_inverse()
			* Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2.ZERO)
		)
	)
	for index: int in _drawn:
		draw_rect(Rect2(_pixels[index], Vector2.ONE), _pixel_colours[index])


## Where the anchor is now, the head posed as it is, in the ribbon's pixels.
func _anchor_now(zoom: float) -> Vector2:
	var posed: Transform2D = (
		_sprite.transform * _mirror.transform * _rig.transform * _head.transform
	)
	return posed * (_head.offset + _anchor) / zoom


## The bottom edge of the row the hero stands on, in the ribbon's pixels: its body's lowest corner
## at rest as the sprite is placed now (its feet standing, its back lying).
func _floor_edge(zoom: float) -> float:
	var left: float = _box.position.x
	var right: float = _box.end.x
	if _mirror.scale.x < 0.0:
		# Mirrored about the middle of the pivot pixel.
		left = 1.0 - _box.end.x
		right = 1.0 - _box.position.x
	var placed: Transform2D = _sprite.transform
	var low: float = (placed * Vector2(left, _box.position.y)).y
	low = maxf(low, (placed * Vector2(right, _box.position.y)).y)
	low = maxf(low, (placed * Vector2(left, _box.end.y)).y)
	low = maxf(low, (placed * Vector2(right, _box.end.y)).y)
	return low / zoom


## [param at] kept above the floor whose bottom edge is [param floor_edge], with room under it for
## link [param index]'s second row.
func _above_floor(at: Vector2, index: int, floor_edge: float) -> Vector2:
	var under: float = 1.0 if _under[index].a > 0.0 else 0.0
	return Vector2(at.x, minf(at.y, floor_edge - 0.5 - under))


## Sets each link's colours from [param tone]: hot to the class colour to its END_SHADE, and the
## second row along the first UNDER_SHARE when [param two_rows].
func _paint(tone: DeepglowTone, count: int, two_rows: bool) -> void:
	_colours.resize(count)
	_under.resize(count)
	var end: Color = _shade(tone.colour, END_SHADE)
	for index: int in count:
		var along: float = float(index) / float(maxi(count - 1, 1))
		var colour: Color
		if along < HOT_SHARE:
			colour = tone.hot.lerp(tone.colour, along / HOT_SHARE)
		else:
			colour = tone.colour.lerp(end, (along - HOT_SHARE) / (1.0 - HOT_SHARE))
		_colours[index] = colour
		var under: bool = two_rows and along < UNDER_SHARE
		_under[index] = _shade(colour, UNDER_SHADE) if under else Color.TRANSPARENT


## Lays the links' pixels into [member _pixels]: each segment in its far link's colour, the
## second rows first so the first row is drawn over them.
func _raster() -> void:
	_drawn = 0
	_raster_row(true)
	_raster_row(false)


func _raster_row(under: bool) -> void:
	var from: Vector2i = Vector2i(_links[0].floor())
	_put_pixel(from, 0, under)
	for index: int in range(1, _links.size()):
		var to: Vector2i = Vector2i(_links[index].floor())
		var steps: int = maxi(absi(to.x - from.x), absi(to.y - from.y))
		for i: int in range(1, steps + 1):
			var at: Vector2 = Vector2(from).lerp(Vector2(to), float(i) / float(steps))
			_put_pixel(Vector2i(at.round()), index, under)
		from = to


func _put_pixel(pixel: Vector2i, index: int, under: bool) -> void:
	if _drawn >= _pixels.size():
		return
	var colour: Color = _under[index] if under else _colours[index]
	if colour.a <= 0.0:
		return
	_pixels[_drawn] = Vector2(pixel + (Vector2i.DOWN if under else Vector2i.ZERO))
	_pixel_colours[_drawn] = colour
	_drawn += 1


static func _shade(colour: Color, share: float) -> Color:
	return Color(colour.r * share, colour.g * share, colour.b * share, colour.a)


## The opaque pixels of [param sheet]'s parts at rest, facing right, from its pivot pixel.
static func _body_box(sheet: PixelSheet) -> Rect2:
	var box := Rect2i()
	for part_name: String in sheet.part_names:
		var part: Rect2i = SpriteBounds.opaque(sheet.part(StringName(part_name)))
		if part.size == Vector2i.ZERO:
			continue
		part.position -= sheet.pivot
		box = part if box.size == Vector2i.ZERO else box.merge(part)
	return Rect2(box)
