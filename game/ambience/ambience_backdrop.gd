class_name AmbienceBackdrop
extends Node2D
## The back walls of one level: the work and wear on them, and the holes in them with what is seen
## through each. A hole stands above the fight, wholly in the open and clear of the ladders; the
## work covers a wall in patches, never over a hole, a ladder, a doorway or a gate. All
## of it is in the area's own cave colours and is lit as the wall is.
##
## The node itself draws the holes, through a shader that shows the area's square of far.png
## there ([code]far.gdshader[/code]), and is drawn once: as the camera moves only the shader's
## shift does ([method look_from]). Every level of one look shares that material and so its
## shift. The work and the holes' rims are drawn by whoever draws what lies in the earth
## ([method draw_wall]).

const FAR: Shader = preload("res://game/ambience/far.gdshader")
const TILE: int = LabyrinthView.TILE
## The share of the camera's way that what is behind the wall goes along with it: 0 would be
## painted on the wall, 1 endlessly far away.
const FOLLOW: float = 0.45
## Pixels over the floor a hole's foot stands at least: over a torch's flame.
const HOLE_OVER: float = 50.0
## Pixels of open wall kept round a hole, and between one and the next.
const HOLE_CLEAR: float = 3.0
const HOLE_APART: float = 64.0
## A room this many columns wide may have two holes; the chance in a hundred of each; and the
## tries at finding a place for one.
const TWO_HOLES: int = 15
const HOLE_PERCENT: int = 85
const HOLE_TRIES: int = 8
## Columns of wall for each patch of work, the tries at each, and how many patches there are to
## choose from.
const WORK_EVERY: int = 5
const WORK_TRIES: int = 6
const WORKS: int = 3
## What rolls here are salted with.
const SALT: int = 9000


## One thing on the wall: its picture, where that is drawn, and for a hole the mask of it.
class Piece:
	extends RefCounted
	var texture: AtlasTexture
	var at: Vector2
	## Drawn mirrored.
	var flip: bool = false
	## The box of its own pixels, in world pixels.
	var rect: Rect2
	var mask: AtlasTexture


## The material of each look made so far, by band.
static var _materials: Dictionary[int, ShaderMaterial] = {}

## What the work is never painted over, in world pixels, holes apart.
var kept: Array[Rect2] = []
var holes: Array[Piece] = []
var works: Array[Piece] = []
## How far what is behind the wall is shifted now, in whole pixels.
var shift: Vector2:
	get:
		return _seen.get_shader_parameter(&"shift")

var _seen: ShaderMaterial
var _stratum: String
var _seed: int
var _map: AmbienceOpenMap


func _init(band: int, level_seed: int, map: AmbienceOpenMap) -> void:
	name = "Backdrop"
	show_behind_parent = true
	_stratum = LabyrinthTiles.STRATA[band]
	_seed = level_seed
	_map = map
	if not _materials.has(band):
		_materials[band] = _far_of(_stratum)
	_seen = _materials[band]
	material = _seen


## Cuts the holes of [param room], which nothing it is dressed with after may stand before
## ([member AmbienceRoom.kept]), and works its wall.
func dress(room: AmbienceRoom) -> void:
	var rect: Rect2i = room.chamber.rect
	var many: int = 2 if rect.size.x >= TWO_HOLES else 1
	for i: int in many:
		if _roll(1 + i, rect.position.x, rect.position.y) % 100 < HOLE_PERCENT:
			_cut(room, i)
	var top: int = rect.end.y - RoomShape.MOST_ROWS
	work(Rect2i(rect.position.x, top, rect.size.x, rect.end.y - top))


## Works the open wall inside [param area] (world tiles).
func work(area: Rect2i) -> void:
	var sheet: PixelSheet = PixelSheet.load_sheet(AmbienceLevel.DIR + "wall.png")
	var size := Vector2(sheet.size)
	var room := Rect2(area.position * TILE, area.size * TILE)
	var many: int = maxi(1, area.size.x * area.size.y / (WORK_EVERY * 4))
	for i: int in many * WORK_TRIES:
		var roll: int = _roll(20 + i, area.position.x, area.position.y)
		var piece := Piece.new()
		piece.texture = sheet.part(StringName("%s_%d" % [_stratum, (roll >> 4) % WORKS]))
		# On a grid of 4 by 8 pixels, so courses of brick side by side run on.
		piece.at = Vector2(
			room.position.x + ((roll >> 8) % maxi(1, int(room.size.x - size.x) / 4 + 1)) * 4,
			room.end.y - size.y - ((roll >> 18) % maxi(1, int(room.size.y - size.y) / 8 + 1)) * 8
		)
		var box: Rect2i = SpriteBounds.opaque(piece.texture)
		piece.rect = Rect2(piece.at + Vector2(box.position), Vector2(box.size))
		if _is_free(piece.rect, 0.0) and _is_clear(piece.rect) and _all_open(piece.rect):
			works.append(piece)
			if works.size() % many == 0 and i >= many:
				return


## Slides what is behind the wall to where it stands with the middle of the view at
## [param centre] (world pixels). Nothing is done while that is the same whole pixel.
func look_from(centre: Vector2) -> void:
	var due: Vector2 = (centre * -FOLLOW).round()
	if due != shift:
		_seen.set_shader_parameter(&"shift", due)


## Draws the work and the holes' rims onto [param canvas].
func draw_wall(canvas: CanvasItem) -> void:
	for piece: Piece in works:
		canvas.draw_texture(piece.texture, piece.at)
	for hole: Piece in holes:
		AmbienceMoteDraw.flipped(canvas, hole.texture, hole.at, hole.flip)


func _draw() -> void:
	for hole: Piece in holes:
		AmbienceMoteDraw.flipped(self, hole.mask, hole.at, hole.flip)


## A material that shows what is behind the walls of [param stratum].
static func _far_of(stratum: String) -> ShaderMaterial:
	var seen := ShaderMaterial.new()
	seen.shader = FAR
	var sheet: PixelSheet = PixelSheet.load_sheet(AmbienceLevel.DIR + "far.png")
	var part: AtlasTexture = sheet.part(StringName(stratum))
	seen.set_shader_parameter(&"far", part.atlas)
	seen.set_shader_parameter(&"side", float(sheet.size.x))
	seen.set_shader_parameter(&"square", part.region.position.x / sheet.size.x)
	seen.set_shader_parameter(&"shift", Vector2.ZERO)
	return seen


## Cuts hole number [param index] of [param room], big where there is the room for it.
func _cut(room: AmbienceRoom, index: int) -> void:
	var sheet: PixelSheet = PixelSheet.load_sheet(AmbienceLevel.DIR + "hollow.png")
	var rect: Rect2i = room.chamber.rect
	for size: String in ["big", "small"]:
		var part: String = "%s_%s" % [_stratum, size]
		var picture: AtlasTexture = sheet.part(StringName(part))
		var box: Rect2i = SpriteBounds.opaque(picture)
		for attempt: int in HOLE_TRIES:
			var roll: int = _roll(3 + index * 40 + attempt, rect.position.x, rect.position.y)
			var x: float = (rect.position.x + 1) * TILE
			x += roll % maxi(1, (rect.size.x - 2) * TILE - box.size.x)
			var foot: float = room.floor_px - HOLE_OVER - (roll >> 12) % 14
			var hole := Rect2(Vector2(x, foot - box.size.y), Vector2(box.size))
			if not _is_free(hole, HOLE_APART) or not _all_open(hole.grow(HOLE_CLEAR)):
				continue
			if _meets_clear(room, hole) or _meets_props(room, hole):
				continue
			var piece := Piece.new()
			piece.texture = picture
			piece.mask = sheet.part(StringName(part + "_hole"))
			piece.flip = (roll >> 20) % 2 == 1
			piece.rect = hole
			if piece.flip:
				box.position.x = sheet.size.x - box.end.x
			piece.at = hole.position - Vector2(box.position)
			holes.append(piece)
			room.kept.append(hole)
			return


## True if [param box] keeps [param gap] pixels from every hole.
func _is_free(box: Rect2, gap: float) -> bool:
	for hole: Piece in holes:
		if hole.rect.grow(gap).intersects(box):
			return false
	return true


## True if [param box] meets nothing of [member kept].
func _is_clear(box: Rect2) -> bool:
	for thing: Rect2 in kept:
		if thing.intersects(box):
			return false
	return true


## True if [param box] reaches a column kept clear for a ladder.
func _meets_clear(room: AmbienceRoom, box: Rect2) -> bool:
	for x: int in range(floori(box.position.x / TILE), ceili(box.end.x / TILE)):
		if room.clear.has(x):
			return true
	return false


## True if [param box] is behind a prop that says what kind of room it is (a web, a spider).
func _meets_props(room: AmbienceRoom, box: Rect2) -> bool:
	for i: int in range(room.first_prop, room.props.size()):
		if room.props[i].rect.intersects(box):
			return true
	return false


func _all_open(box: Rect2) -> bool:
	for y: int in range(floori(box.position.y / TILE), ceili(box.end.y / TILE)):
		for x: int in range(floori(box.position.x / TILE), ceili(box.end.x / TILE)):
			if not _map.is_open(Vector2i(x, y)):
				return false
	return true


func _roll(salt: int, a: int, b: int) -> int:
	return AmbienceLevel.mix(AmbienceLevel.mix(AmbienceLevel.mix(_seed, SALT + salt), a), b)
