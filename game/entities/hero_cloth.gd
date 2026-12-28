class_name HeroCloth
extends Node2D
## The ribbon a hero trails in its class's colour (docs/style-bible.md): it is drawn along a short
## chain of links ([HeroChain]) that hangs from a point on the hero's head and lags behind it as it
## stands, runs and turns.
##
## A child of its [CharacterSprite], made and told what it rides by the sprite
## ([method make]); it reads the posed head each frame, so it leans, squashes, lifts, bobs and
## mirrors as the figure does, and it draws with the sprite's copy of the figure's flash material
## (a hit's white, a status's tint, the class's [HeroMaterial], lit from a lower brightness than
## the figure's, as the sheet's overlay is). It moves once a frame in its own
## [method _process], after the [World] has placed and posed the heroes.
##
## Its pixels are whole pixels of the figure's grid, in the chain's own. They are drawn through the
## inverse of the sprite's transform, at [constant Z] (absolute): behind every hero's figure, its
## own and its neighbours', so in the formation a ribbon passes behind the hero it reaches.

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

## The furthest move in one frame, in pixels, that never lays it out anew.
const JUMP: float = HeroChain.JUMP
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

var _chain: HeroChain
## The chain's links.
var _links: PackedVector2Array:
	get:
		return _chain.links
	set(links):
		_chain.links = links
## Per link, the colour of its segment's first row and of its second (transparent for none).
var _colours: PackedColorArray = []
var _under: PackedColorArray = []
## True for a ribbon two rows deep.
var _two_rows: bool = true
## The anchor's point in the head's own pixels (the canvas pixel's centre), at rest.
var _anchor: Vector2 = Vector2.ZERO
var _sprite: Node2D
var _mirror: Node2D
var _rig: Node2D
var _head: Sprite2D
var _world: World
## When it moves on; null for every frame.
var _beat: RiderBeat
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
	var length: float = row[2]
	var count: int = mini(links_in_row, MAX_LINKS)
	cloth._chain = HeroChain.new(sheet, count, length)
	cloth._beat = RiderBeat.of(class_id)
	cloth._two_rows = not ONE_ROW.has(class_id)
	cloth._paint(HeroLooks.class_tone(class_id), count, cloth._two_rows)
	return cloth


## Paints the ribbon in [param tone]'s colours from now on: a hero's colourway put on or taken off.
func dye(tone: DeepglowTone) -> void:
	_paint(tone, _colours.size(), _two_rows)
	if _chain.laid:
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


## Moves the ribbon on by [param delta] seconds ([method HeroChain.follow]), or lets the frame pass
## when its class's beat ([RiderBeat]) has it wait; while the world catches up it is laid out
## straight. Called once a frame; tests call it directly.
func step(delta: float) -> void:
	if _sprite == null or not is_visible_in_tree():
		return
	if modulate != _mirror.modulate:
		modulate = _mirror.modulate
	if _beat != null:
		delta = _beat.due(_sprite, _mirror, _rig, delta)
		if delta < 0.0:
			return
	var anchor: Vector2 = _anchor_now(HeroChain.zoom_of(_sprite))
	var held: bool = _world != null and _world.catching_up()
	_chain.follow(_sprite, _mirror.scale.x < 0.0, anchor, delta, _wave_phase, held)
	_raster()
	queue_redraw()


func _draw() -> void:
	if _sprite == null or _line_colours.is_empty():
		return
	var zoom: float = HeroChain.zoom_of(_sprite)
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
	_chain.deep = 0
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
			_chain.deep = index + 1


## Lays the links' pixels into [member _lines]: each segment in its far link's colours.
func _raster() -> void:
	var links_now: PackedVector2Array = _links
	var from: Vector2 = links_now[0].floor()
	var most: int = links_now.size() * 4
	_lines.resize(2 * most)
	_line_colours.resize(most)
	_line_unders.resize(most)
	_lines[0] = Vector2(from.x, from.y + 0.5)
	_lines[1] = Vector2(from.x + 1.0, from.y + 0.5)
	_line_colours[0] = _colours[0]
	_line_unders[0] = _under[0]
	var drawn: int = 1
	for index: int in range(1, links_now.size()):
		var to: Vector2 = links_now[index].floor()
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
