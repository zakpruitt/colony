class_name AmbienceSheen
extends RefCounted
## The edges of the rock a torch shines on: the line of the floor, the faces of the walls and the
## underside of the ceiling round it, in the area's light, thinning out in the world's dither
## ([constant AmbienceMood.DITHER]) to nothing at [constant REACH]. Worked out once for a torch
## into one small picture, which [AmbienceLevel] draws while the torch is lit.

const TILE: int = LabyrinthView.TILE
## Pixels from the flame the sheen reaches.
const REACH: float = 84.0
## Shares of the way in from the reach over which the edge is in the area's brighter cave
## colours, and in its light.
const BRIGHT: float = 0.24
const HOT: float = 0.52
## The most pixels an edge is bitten back from its tile's side.
const DEEPEST: int = 3

## How far each pixel of an edge tile's four sides is bitten back, by the tile's sheet and part:
## 16 for each of N, E, S and W.
static var _bites: Dictionary[String, PackedByteArray] = {}
## Each look's sheet of earth as pixels, read back once.
static var _images: Dictionary[int, Image] = {}


## The sheen of [param torch] on a level of look [param band] whose open tiles are
## [param map]'s, given to the torch ([member AmbienceProp.sheen]).
static func give(torch: AmbienceProp, map: AmbienceOpenMap, band: int) -> void:
	var flame: Vector2 = torch.light.position
	var first := Vector2i(((flame - Vector2(REACH, REACH)) / TILE).floor())
	var last := Vector2i(((flame + Vector2(REACH, REACH)) / TILE).floor())
	var size: Vector2i = (last - first + Vector2i.ONE) * TILE
	var picture: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var area: StringName = AmbienceSwap.area_of(band)
	var tone: DeepglowTone = Deepglow.of_area(area)
	var colours: Array[Color] = [Deepglow.ramp(area)[5], tone.dim, tone.colour]
	for y: int in range(first.y, last.y + 1):
		for x: int in range(first.x, last.x + 1):
			var tile := Vector2i(x, y)
			if map.is_open(tile):
				continue
			var sides: int = open_sides(map, tile)
			if sides != 0:
				_shine(picture, tile, first, sides, band, flame, colours)
	torch.sheen = ImageTexture.create_from_image(picture)
	torch.sheen_at = Vector2(first * TILE)


## The sides of [param tile] whose neighbour is open, as [LabyrinthTiles]' bits.
static func open_sides(map: AmbienceOpenMap, tile: Vector2i) -> int:
	var sides: int = 0
	if map.is_open(tile + Vector2i.UP):
		sides |= LabyrinthTiles.N
	if map.is_open(tile + Vector2i.RIGHT):
		sides |= LabyrinthTiles.E
	if map.is_open(tile + Vector2i.DOWN):
		sides |= LabyrinthTiles.S
	if map.is_open(tile + Vector2i.LEFT):
		sides |= LabyrinthTiles.W
	return sides


## How brightly the rock [param distance] pixels from a flame shines: 0 for none at the world
## pixel [param at], else 1 (dull) to 3 (the light itself).
static func step_at(distance: float, at: Vector2i) -> int:
	var near: float = 1.0 - distance / REACH
	if near <= 0.0:
		return 0
	var threshold: float = (AmbienceMood.DITHER[posmod(at.y, 4) * 4 + posmod(at.x, 4)] + 0.5) / 16.0
	if near * 2.0 < threshold:
		return 0
	# Each colour gives way to the next in dither too.
	if near > HOT + (threshold - 0.5) * 0.3:
		return 3
	return 2 if near > BRIGHT + (threshold - 0.5) * 0.3 else 1


static func _shine(
	picture: Image,
	tile: Vector2i,
	first: Vector2i,
	sides: int,
	band: int,
	flame: Vector2,
	colours: Array[Color]
) -> void:
	var bites: PackedByteArray = _bites_of(band, LabyrinthTiles.edge_part(tile, sides))
	var origin: Vector2i = tile * TILE
	var corner: Vector2i = first * TILE
	for side: int in 4:
		if sides & (1 << side) == 0:
			continue
		for along: int in TILE:
			var back: int = bites[side * TILE + along]
			var at: Vector2i = origin
			match side:
				0:
					at += Vector2i(along, back)
				1:
					at += Vector2i(TILE - 1 - back, along)
				2:
					at += Vector2i(along, TILE - 1 - back)
				3:
					at += Vector2i(back, along)
			var step: int = step_at(flame.distance_to(Vector2(at)), at)
			if step > 0:
				picture.set_pixelv(at - corner, colours[step - 1])


## How far each side of edge part [param part] of look [param band] is bitten back.
static func _bites_of(band: int, part: String) -> PackedByteArray:
	var stratum: StringName = LabyrinthTiles.STRATA[band]
	var key: String = "%s %s" % [stratum, part]
	if _bites.has(key):
		return _bites[key]
	var picture: AtlasTexture = PixelSheet.load_sheet(LabyrinthTiles.DIR + stratum + ".png").part(
		StringName(part)
	)
	if not _images.has(band):
		_images[band] = SpriteBounds.image_of(picture.atlas)
	var image: Image = _images[band]
	var from := Vector2i(picture.region.position)
	# A bite shows the back wall: its colour in the edge's sheet.
	var wall: Color = Deepglow.ramp(AmbienceSwap.area_of(band))[4]
	var found: PackedByteArray = []
	for side: int in 4:
		for along: int in TILE:
			var back: int = 0
			while back < DEEPEST:
				var at: Vector2i = [
					Vector2i(along, back),
					Vector2i(TILE - 1 - back, along),
					Vector2i(along, TILE - 1 - back),
					Vector2i(back, along),
				][side]
				var there: Color = image.get_pixelv(from + at)
				if there.a < 0.5 or not there.is_equal_approx(wall):
					break
				back += 1
			found.append(back)
	_bites[key] = found
	return found
