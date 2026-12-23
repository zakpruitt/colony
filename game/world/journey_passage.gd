class_name JourneyPassage
extends Node2D
## The passage of a journey ([JourneyView]) as one area has it: its earth and back wall, its
## torches with their light on the rock, the work on its walls and what it dresses its rooms with,
## all from the sheets and tables its stages are drawn from ([LabyrinthTiles], [AmbienceDecor]).
##
## One stretch of [constant PERIOD] columns is worked out, a part at a time ([method work]), and
## drawn again either side of itself along the whole strip. While it is the area ahead, a front
## uncovers it ([method advance]): its rock and things in dither, its torches catching one by one
## as those of the area left go out.

enum Part { ROCK, TORCHES, SHEEN, WALL, DRESS, LAYERS, DONE }

const TILE: int = LabyrinthView.TILE
## Columns after which the passage is the same again, in whole chunks and torches.
const PERIOD: int = 56
## Columns of rock worked out in one part, and columns to a torch.
const CHUNK: int = 8
const TORCH_EVERY: int = 8
## Tries at standing a decoration made in one part.
const TRIES: int = 3
## How wide the front is, in pixels.
const FRONT: float = 96.0
## What glows on its own shows from this share of its coming on.
const GLOWS_FROM: float = 0.5
const SEED: int = 3001
const SHADER: Shader = preload("res://game/world/journey_passage.gdshader")


## One thing that burns or glows, at one place along the strip.
class Lamp:
	extends RefCounted
	var prop: AmbienceProp
	## How far from the stretch worked out this one stands, in pixels.
	var shift: float
	## Its light, or null.
	var light: AmbienceLight
	## How far it has come on, 0 (out) to 1.
	var share: float = -1.0


var look: ZoneLook
var area: StringName

var _map: AmbienceOpenMap
var _part: Part = Part.ROCK
## The chunk, torch or patch of wall the next part makes.
var _at: int = 0
var _torches: Array[AmbienceProp] = []
var _props: Array[AmbienceProp] = []
## The torches, then the props, once all are made.
var _all: Array[AmbienceProp] = []
var _lamps: Array[Lamp] = []
var _backdrop: AmbienceBackdrop
var _dresser: AmbienceDresser
var _rock_material := ShaderMaterial.new()
var _thing_material := ShaderMaterial.new()
var _materials: Array[ShaderMaterial] = [_rock_material, _thing_material]
var _things: Node2D
var _glow: Node2D


## The passage as [param shown_look] of [param area_id], cut as [param map] is open.
func _init(shown_look: ZoneLook, area_id: StringName, map: AmbienceOpenMap) -> void:
	look = shown_look
	area = area_id
	name = "Passage"
	_map = map
	for material_made: ShaderMaterial in _materials:
		material_made.shader = SHADER
		material_made.set_shader_parameter(&"width", FRONT)
	if area != PropLight.HOME:
		var home: PackedColorArray = AmbienceSwap.colours(PropLight.HOME)
		_thing_material.set_shader_parameter(&"from_colors", home)
		_thing_material.set_shader_parameter(&"to_colors", AmbienceSwap.colours(area))
		_thing_material.set_shader_parameter(&"count", home.size())


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(_backdrop):
		_backdrop.free()  # never in the tree: only its lists are used


## Makes up to [param parts] more parts; returns how many it made.
func work(parts: int) -> int:
	var done: int = 0
	while _part != Part.DONE and done < parts:
		_make_next()
		done += 1
	return done


## True once every part is made.
func is_whole() -> bool:
	return _part == Part.DONE


## Burns on to [param time] seconds, with the front at world column [param front] and the party
## walking [param facing] (1 right, -1 left): what is past the front has come on if this is the
## area [param ahead], or gone out if it is the one left. Call it once the passage is whole.
func advance(time: float, front: float, facing: int, ahead: bool) -> void:
	for material_made: ShaderMaterial in _materials:
		material_made.set_shader_parameter(&"fronted", ahead)
		material_made.set_shader_parameter(&"front", front)
		material_made.set_shader_parameter(&"facing", float(facing))
	var relit: bool = false
	for lamp: Lamp in _lamps:
		var x: float = lamp.prop.rect.get_center().x + lamp.shift
		var passed: float = clampf(facing * (x - front) / FRONT, 0.0, 1.0)
		var share: float = passed if ahead else 1.0 - passed
		if share != lamp.share:
			relit = relit or (share > 0.0) != (lamp.share > 0.0)
			relit = relit or (share >= GLOWS_FROM) != (lamp.share >= GLOWS_FROM)
			lamp.share = share
		if lamp.light != null:
			lamp.light.swell = share
			lamp.light.advance(time)
	var stepped: bool = false
	for prop: AmbienceProp in _all:
		var frame: int = prop.frame
		prop.advance(time)
		stepped = stepped or prop.frame != frame
	if relit:
		_things.queue_redraw()
	if relit or stepped:
		_glow.queue_redraw()


## Adds every light of its that is lit to [param into].
func lit_lights(into: Array[AmbienceLight]) -> void:
	for lamp: Lamp in _lamps:
		if lamp.light != null and lamp.share > 0.0:
			into.append(lamp.light)


# --- Making it -----------------------------------------------------------------


func _make_next() -> void:
	match _part:
		Part.ROCK:
			_lay_chunk(_at)
			_next_of(PERIOD / CHUNK, Part.TORCHES)
		Part.TORCHES:
			for column: int in range(PERIOD + TORCH_EVERY / 2, PERIOD * 2, TORCH_EVERY):
				var row: int = JourneyView.FLOOR_ROW - AmbienceLevel.TORCH_ROWS_ABOVE_FLOOR
				_torches.append(
					AmbienceLevel.torch_at(Vector2i(column, row), 0, look.band, SEED + column)
				)
			_part = Part.SHEEN
		Part.SHEEN:
			AmbienceSheen.give(_torches[_at], _map, look.band)
			_next_of(_torches.size(), Part.WALL)
		Part.WALL:
			if _backdrop == null:
				_backdrop = AmbienceBackdrop.new(look.band, SEED, _map)
			var top: int = JourneyView.FLOOR_ROW + 1 - JourneyView.HEIGHT.y
			_backdrop.work(Rect2i(PERIOD + _at * CHUNK, top, CHUNK, JourneyView.HEIGHT.y))
			_next_of(PERIOD / CHUNK, Part.DRESS)
		Part.DRESS:
			if _dresser == null:
				_dresser = AmbienceDresser.new(_table())
				_dresser.begin(_stretch(), 0, false)
			elif _dresser.carry_on(TRIES):
				_part = Part.LAYERS
		Part.LAYERS:
			_list_lamps()
			_add_layers()
			_part = Part.DONE


## Goes on to the next of [param many] of a kind, or to [param then] after the last.
func _next_of(many: int, then: Part) -> void:
	_at += 1
	if _at >= many:
		_at = 0
		_part = then


## The areas' decoration without what hangs in a room's corners: a passage has none.
static func _table() -> Array[Dictionary]:
	var table: Array[Dictionary] = []
	for of_area: Dictionary in AmbienceDecor.TABLE:
		var kept: Dictionary = of_area.duplicate()
		var rows: Array = of_area[AmbienceDecor.ROWS]
		kept[AmbienceDecor.ROWS] = rows.filter(
			func(row: Array) -> bool: return not AmbienceDecor.more(row).has(AmbienceDecor.CORNER)
		)
		table.append(kept)
	return table


## The stretch worked out, as a room to dress.
func _stretch() -> AmbienceRoom:
	var chamber := LabyrinthChamber.new()
	var top: int = JourneyView.FLOOR_ROW + 1 - JourneyView.HEIGHT.y
	chamber.rect = Rect2i(PERIOD, top, PERIOD, JourneyView.HEIGHT.y)
	var room := Stretch.new(chamber, look.band, SEED, null, _map)
	room.torches = _torches
	room.props = _props
	return room


## How far from the stretch worked out each of its copies that starts on the strip stands, for a
## thing at world column [param x], in pixels.
static func _shifts(x: float) -> Array[float]:
	var found: Array[float] = []
	for copy: int in [-1, 0, 1]:
		var shift: float = copy * PERIOD * TILE
		if x + shift < Labyrinth.LEVEL_WIDTH * TILE:
			found.append(shift)
	return found


func _list_lamps() -> void:
	_all = _torches + _props
	for prop: AmbienceProp in _all:
		if prop.frames.is_empty():
			continue
		for shift: float in _shifts(prop.rect.position.x):
			var lamp := Lamp.new()
			lamp.prop = prop
			lamp.shift = shift
			var home: AmbienceLight = prop.light
			if home != null:
				lamp.light = AmbienceLight.new(
					home.kind,
					home.position + Vector2(shift, 0.0),
					home.base_radius,
					home.base_energy,
					home.color,
					home.flicker,
					home.seed_value
				)
			_lamps.append(lamp)


func _add_layers() -> void:
	_things = Node2D.new()
	_things.name = "Things"
	_things.material = _thing_material
	_things.draw.connect(_draw_things)
	add_child(_things)
	_glow = Node2D.new()
	_glow.name = "Glow"
	_glow.z_index = AmbienceLevel.GLOW_Z
	_glow.z_as_relative = false
	_glow.material = AmbienceSwap.material(area)
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


# --- Rock ----------------------------------------------------------------------


## Lays the rock of chunk [param index] of the stretch, and of its copies along the strip.
func _lay_chunk(index: int) -> void:
	var sheet: StringName = look.stratum()
	var parts: Array[int] = []  # each tile's place in the sheet
	var places: PackedVector2Array = []
	var first: int = PERIOD + index * CHUNK
	var ceiling: int = JourneyView.FLOOR_ROW + 1 - JourneyView.HEIGHT.y
	for y: int in range(JourneyView.TOP_ROW, JourneyView.TOP_ROW + JourneyView.ROWS):
		var solid: bool = y < ceiling - 1 or y > JourneyView.FLOOR_ROW + 1
		for x: int in range(first, first + CHUNK):
			for part: String in _tile_parts(Vector2i(x, y), solid):
				parts.append(LabyrinthTiles.coords(sheet, part).x)
				places.append(Vector2(x - first, y) * TILE)
	var source: int = LabyrinthTiles.source(sheet)
	var atlas: TileSetAtlasSource = LabyrinthTiles.tile_set().get_source(source)
	for shift: float in _shifts(first * TILE):
		var chunk := Node2D.new()
		chunk.name = "Rock%d" % get_child_count()
		chunk.position.x = first * TILE + shift
		chunk.material = _rock_material
		chunk.draw.connect(_draw_rock.bind(chunk, atlas.texture, parts, places))
		add_child(chunk)


## What is drawn at [param tile], bottom first, as a stage's tiles are; [param solid] rock has
## nothing open near it.
func _tile_parts(tile: Vector2i, solid: bool) -> PackedStringArray:
	if solid:
		return [LabyrinthTiles.buried_part(tile)]
	var sides: int = AmbienceSheen.open_sides(_map, tile)
	if _map.is_open(tile):
		var walls: int = LabyrinthTiles.N | LabyrinthTiles.E | LabyrinthTiles.W
		var shade: int = walls & ~sides
		if shade == 0:
			return [LabyrinthTiles.back_part(tile)]
		return [LabyrinthTiles.back_part(tile), "shade_%d" % shade]
	var parts: PackedStringArray = [LabyrinthTiles.buried_part(tile)]
	if sides != 0:
		parts.append(LabyrinthTiles.edge_part(tile, sides))
	var corners: int = 0
	for corner: Array in [
		[LabyrinthTiles.NE, LabyrinthTiles.N | LabyrinthTiles.E, Vector2i(1, -1)],
		[LabyrinthTiles.SE, LabyrinthTiles.S | LabyrinthTiles.E, Vector2i(1, 1)],
		[LabyrinthTiles.SW, LabyrinthTiles.S | LabyrinthTiles.W, Vector2i(-1, 1)],
		[LabyrinthTiles.NW, LabyrinthTiles.N | LabyrinthTiles.W, Vector2i(-1, -1)],
	]:
		var bit: int = corner[0]
		var beside: int = corner[1]
		var toward: Vector2i = corner[2]
		if sides & beside == 0 and _map.is_open(tile + toward):
			corners |= bit
	if corners != 0:
		parts.append("corner_%d" % corners)
	return parts


static func _draw_rock(
	canvas: Node2D, sheet: Texture2D, parts: Array[int], places: PackedVector2Array
) -> void:
	var size := Vector2(TILE, TILE)
	for i: int in parts.size():
		canvas.draw_texture_rect_region(
			sheet, Rect2(places[i], size), Rect2(Vector2(parts[i] * TILE, 0.0), size)
		)


# --- Things --------------------------------------------------------------------


func _draw_things() -> void:
	for shift: float in _shifts(PERIOD * TILE):
		_things.draw_set_transform(Vector2(shift, 0.0))
		_backdrop.draw_wall(_things)
	for lamp: Lamp in _lamps:
		if lamp.prop.sheen != null and lamp.share > 0.0:
			_things.draw_set_transform(Vector2(lamp.shift, 0.0))
			_things.draw_texture(lamp.prop.sheen, lamp.prop.sheen_at)
	for prop: AmbienceProp in _all:
		if prop.texture == null:
			continue
		for shift: float in _shifts(prop.rect.position.x):
			_things.draw_set_transform(Vector2(shift, 0.0))
			AmbienceMoteDraw.prop(_things, prop, prop.texture)


func _draw_glow() -> void:
	for lamp: Lamp in _lamps:
		if lamp.share >= GLOWS_FROM:
			_glow.draw_set_transform(Vector2(lamp.shift, 0.0))
			AmbienceMoteDraw.prop(_glow, lamp.prop, lamp.prop.glowing())


## The stretch as [AmbienceDresser] asks of a room, its ceiling as the map has it.
class Stretch:
	extends AmbienceRoom

	func ceiling_row(column: int) -> int:
		return open_top(column)
