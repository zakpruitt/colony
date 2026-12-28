class_name HeroCloth
extends Node2D
## The ribbon a hero trails in its class's colour (docs/style-bible.md): a short chain of links
## that hangs from a point on the hero's head and lags behind it as it stands, runs and turns.
##
## Its links lag as [HeroChain] has them.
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
	&"bard": [Vector2i(9, 16), 6, 1.6],
	&"tinker": [Vector2i(8, 12), 5, 1.6],
	&"witch_doctor": [Vector2i(9, 11), 7, 1.8],
	&"shellback": [Vector2i(12, 14), 11, 2.0],
	&"reaper": [Vector2i(10, 15), 12, 2.0],
	&"enforcer": [Vector2i(8, 16), 11, 2.0],
	&"lamplighter": [Vector2i(11, 14), 10, 1.9],
	&"clockmaker": [Vector2i(10, 14), 9, 1.9],
	&"druid": [Vector2i(9, 15), 8, 1.8],
	&"shepherd": [Vector2i(10, 14), 9, 1.8],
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

var _links: PackedVector2Array = []
## Per link, the colour of its segment's first row and of its second (transparent for none), and
## how many links from the first have a second.
var _colours: PackedColorArray = []
var _under: PackedColorArray = []
var _deep: int = 0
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
## The first row's pixels this frame, each a line through its middle from its left edge to its
## right, with its colour and its second row's.
var _lines: PackedVector2Array = []
var _line_colours: PackedColorArray = []
var _line_unders: PackedColorArray = []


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


## The pixels the ribbon draws, in the same pixels as [method links]: its second row's, then its
## first's.
func pixels() -> PackedVector2Array:
	var found: PackedVector2Array = []
	for index: int in _line_unders.size():
		if _line_unders[index].a > 0.0:
			found.append(_lines[2 * index].floor() + Vector2.DOWN)
	for index: int in _line_colours.size():
		found.append(_lines[2 * index].floor())
	return found


## The colour the ribbon draws at [param pixel] (the one on top), transparent where it draws none.
func colour_at(pixel: Vector2i) -> Color:
	var found: Color = Color.TRANSPARENT
	for index: int in _line_unders.size():
		if _line_unders[index].a > 0.0 and Vector2i(_lines[2 * index]) + Vector2i.DOWN == pixel:
			found = _line_unders[index]
	for index: int in _line_colours.size():
		if Vector2i(_lines[2 * index]) == pixel:
			found = _line_colours[index]
	return found


func _enter_tree() -> void:
	_sprite = get_parent() as Node2D
	_world = World.above(self)


func _process(delta: float) -> void:
	step(delta)


## Moves the ribbon on by [param delta] seconds (at most [constant MAX_STEP]): each link eases
## toward its place behind the one before. Laid out straight instead on its first frame, after
## the hero was placed somewhere new (see [constant JUMP]), and while the world catches up. A hero
## lying on the floor lets it hang a whole link length lower a link.
## Called once a frame; tests call it directly.
func step(delta: float) -> void:
	if _sprite == null or not is_visible_in_tree():
		return
	if modulate != _mirror.modulate:
		modulate = _mirror.modulate
	var zoom: float = maxf(absf(_sprite.scale.y), 0.001)
	var anchor: Vector2 = _anchor_now(zoom)
	var mirrored: bool = _mirror.scale.x < 0.0
	# In the ribbon's pixels, the middle of the lowest row it may lie on.
	var lowest: float = floorf(SpriteBounds.floor_edge(_sprite, _box, mirrored) / zoom) - 0.5
	var behind: float = _length if mirrored else -_length
	var drop: float = lerpf(HeroChain.DROP, _length, absf(sin(_sprite.rotation)))
	var jump: float = maxf(JUMP, JUMP_RUNS * World.RUN_SPEED * GamePace.RATE * delta / zoom)
	var placed: bool = not _laid or anchor.distance_to(_links[0]) > jump
	if placed or (_world != null and _world.catching_up()):
		_laid = true
		var gap: Vector2 = Vector2(behind, drop).normalized() * _length
		HeroChain.lay(_links, anchor, gap, lowest, _deep)
	else:
		var seconds: float = minf(delta, MAX_STEP)
		_time += seconds
		var turn: float = _time * HeroChain.WAVE_SPEED + _links.size() + _wave_phase
		HeroChain.swing(_links, anchor, Vector2(behind, drop), seconds, turn, 1.0, lowest, _deep)
	_raster()
	queue_redraw()


func _draw() -> void:
	if _sprite == null or _line_colours.is_empty():
		return
	var zoom: float = maxf(absf(_sprite.scale.y), 0.001)
	var grid: Transform2D = (
		_sprite.transform.affine_inverse()
		* Transform2D(0.0, Vector2(zoom, zoom), 0.0, Vector2.ZERO)
	)
	if _two_rows:  # the second row first, so the first is drawn over it
		draw_set_transform_matrix(grid.translated_local(Vector2.DOWN))
		draw_multiline_colors(_lines, _line_unders, 1.0)
	draw_set_transform_matrix(grid)
	draw_multiline_colors(_lines, _line_colours, 1.0)


## Where the anchor is now, the head posed as it is, in the ribbon's pixels.
func _anchor_now(zoom: float) -> Vector2:
	var posed: Transform2D = (
		_sprite.transform * _mirror.transform * _rig.transform * _head.transform
	)
	return posed * (_head.offset + _anchor) / zoom


## Sets each link's colours from [param tone]: hot to the class colour to its END_SHADE, and the
## second row along the first UNDER_SHARE when [param two_rows].
func _paint(tone: DeepglowTone, count: int, two_rows: bool) -> void:
	_colours.resize(count)
	_under.resize(count)
	_deep = 0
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
		if under:
			_deep = index + 1


## Lays the links' pixels into [member _lines]: each segment in its far link's colours.
func _raster() -> void:
	var from: Vector2 = _links[0].floor()
	var most: int = _links.size() * 4
	_lines.resize(2 * most)
	_line_colours.resize(most)
	_line_unders.resize(most)
	_lines[0] = Vector2(from.x, from.y + 0.5)
	_lines[1] = Vector2(from.x + 1.0, from.y + 0.5)
	_line_colours[0] = _colours[0]
	_line_unders[0] = _under[0]
	var drawn: int = 1
	for index: int in range(1, _links.size()):
		var to: Vector2 = _links[index].floor()
		var way: Vector2 = to - from
		var steps: int = int(maxf(absf(way.x), absf(way.y)))
		var colour: Color = _colours[index]
		var under: Color = _under[index]
		for i: int in range(1, steps + 1):
			var at: Vector2 = (from + way * (float(i) / steps)).round()
			_lines[2 * drawn] = Vector2(at.x, at.y + 0.5)
			_lines[2 * drawn + 1] = Vector2(at.x + 1.0, at.y + 0.5)
			_line_colours[drawn] = colour
			_line_unders[drawn] = under
			drawn += 1
		from = to
	_lines.resize(2 * drawn)
	_line_colours.resize(drawn)
	_line_unders.resize(drawn)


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
