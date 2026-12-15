class_name DeepglowRim
extends RefCounted
## The rim light on a Deepglow figure (docs/style-bible.md): the dark pixels on the edge of the
## figure composed at rest are lifted toward a colour of their own, and those with nothing above
## them toward the cave's light, so a black figure keeps its outline over the dark and over
## another figure. Worked out on the sheet's pixels once for each pair of colours; drawing it
## costs nothing more than drawing the sheet.

## The share of a class's colour a dark edge pixel is lifted to.
const EDGE: float = 0.3
## The share of the light from above a dark top edge pixel is lifted to.
const TOP: float = 0.8
## The step of an area's cave colours ([method Deepglow.ramp]) that a top edge catches.
const CAVE_STEP: int = 4
## The brightest channel, as a byte, at or under which a pixel is dark (the figure's black and
## its dim colours, 0.5 or less), and so takes the rim; a brighter pixel is lit and stays as drawn.
const DARK_BYTE: int = 127
## The alpha, as a byte, under which a pixel is empty.
const EMPTY_BYTE: int = 128
## What a colour's share may be over a whole byte and still be that byte, for float noise.
const ROUNDING: float = 0.001

## How many rimmed sets of parts have been made in this process.
static var made: int = 0
static var _kept: Dictionary[String, Dictionary] = {}


## The parts of [param sheet] with the rim drawn in, by part name. [param edge] is the colour its
## edges are lifted to; [param top] is the light its top edges catch; black for none. Made once
## for each sheet and pair of colours, then kept.
static func parts(sheet: PixelSheet, edge: Color, top: Color) -> Dictionary[StringName, Texture2D]:
	return figure(sheet, sheet.part_names, edge, EDGE, top)


## The parts [param shown] of [param sheet] (one drawn frame of a monster: [MonsterFrames]) with
## the rim of the figure they compose drawn in, by part name: a dark edge pixel lifted to at least
## [param edge] times [param edge_share], one with nothing above it to [param top] times
## [constant TOP] too. Made once for each sheet, set of parts, share and pair of colours, then
## kept.
static func figure(
	sheet: PixelSheet, shown: PackedStringArray, edge: Color, edge_share: float, top: Color
) -> Dictionary[StringName, Texture2D]:
	var first: AtlasTexture = sheet.part(StringName(sheet.part_names[0]))
	var path: String = first.atlas.resource_path
	# A dyed copy keeps its sheet's path: its dye tells it apart.
	var dyed: SpriteLook.DyedSheet = sheet as SpriteLook.DyedSheet
	var source: String = dyed.dye if dyed != null else path
	var key: String = (
		"%s %s %s %s %s"
		% [source, ",".join(shown), edge_share, edge.to_html(false), top.to_html(false)]
	)
	if _kept.has(key):
		return _kept[key]
	var found: Dictionary[StringName, Texture2D] = {}
	var image: Image = SpriteBounds.image_of(first.atlas)
	if image == null:
		for part_name: String in shown:
			found[StringName(part_name)] = sheet.part(StringName(part_name))
		_kept[key] = found
		return found
	# A copy: a headless renderer hands out the image it keeps for the sheet itself.
	image = image.duplicate() as Image
	image.convert(Image.FORMAT_RGBA8)
	var bytes: PackedByteArray = image.get_data()
	var floors: Array[PackedByteArray] = [_bytes_of(edge, edge_share), _bytes_of(top, TOP)]
	var width: int = image.get_width()
	_draw_rim(bytes, width, sheet, shown, _solid(bytes, width, sheet, shown), floors)
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, bytes)
	var rimmed: ImageTexture = ImageTexture.create_from_image(image)
	# Named for the sheet it was cut from, outside the resource cache: whatever measures a part by
	# its sheet's path (SpriteBounds) finds the same shape, as the rim makes no pixel opaque or
	# empty.
	rimmed.set_path_cache(path)
	for part_name: String in shown:
		var region := AtlasTexture.new()
		region.atlas = rimmed
		region.region = sheet.part(StringName(part_name)).region
		found[StringName(part_name)] = region
	made += 1
	_kept[key] = found
	return found


## Which pixels of one canvas are opaque in the figure [param shown] composes at rest: any part's,
## laid over one another. [param bytes] are a sheet [param width] pixels wide, four bytes a pixel;
## the answer is a byte a pixel of the canvas, row by row.
static func _solid(
	bytes: PackedByteArray, width: int, sheet: PixelSheet, shown: PackedStringArray
) -> PackedByteArray:
	var solid := PackedByteArray()
	solid.resize(sheet.size.x * sheet.size.y)
	for part_name: String in shown:
		var corner := Vector2i(sheet.part(StringName(part_name)).region.position)
		for y: int in sheet.size.y:
			for x: int in sheet.size.x:
				if bytes[((corner.y + y) * width + corner.x + x) * 4 + 3] >= EMPTY_BYTE:
					solid[y * sheet.size.x + x] = 1
	return solid


## Lifts, in every part [param shown], each dark pixel at a place on the edge of [param solid]: to
## at least [code]floors[0][/code], and, with nothing above it, [code]floors[1][/code] too.
static func _draw_rim(
	bytes: PackedByteArray,
	width: int,
	sheet: PixelSheet,
	shown: PackedStringArray,
	solid: PackedByteArray,
	floors: Array[PackedByteArray]
) -> void:
	var size: Vector2i = sheet.size
	for part_name: String in shown:
		var corner := Vector2i(sheet.part(StringName(part_name)).region.position)
		for y: int in size.y:
			for x: int in size.x:
				var at: int = ((corner.y + y) * width + corner.x + x) * 4
				if bytes[at + 3] < EMPTY_BYTE:
					continue
				if maxi(bytes[at], maxi(bytes[at + 1], bytes[at + 2])) > DARK_BYTE:
					continue
				var open_above: bool = not _filled(solid, size, x, y - 1)
				var on_edge: bool = (
					open_above
					or not _filled(solid, size, x, y + 1)
					or not _filled(solid, size, x - 1, y)
					or not _filled(solid, size, x + 1, y)
				)
				if not on_edge:
					continue
				for channel: int in 3:
					var lifted: int = maxi(bytes[at + channel], floors[0][channel])
					if open_above:
						lifted = maxi(lifted, floors[1][channel])
					bytes[at + channel] = lifted


## Whether the composed figure has a pixel at [param x], [param y]; the canvas edge is empty.
static func _filled(solid: PackedByteArray, size: Vector2i, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= size.x or y >= size.y:
		return false
	return solid[y * size.x + x] == 1


## [param colour] times [param share], as the three bytes of a colour at least that bright.
static func _bytes_of(colour: Color, share: float) -> PackedByteArray:
	var found := PackedByteArray()
	for channel: float in [colour.r, colour.g, colour.b]:
		found.append(clampi(ceili(channel * share * 255.0 - ROUNDING), 0, 255))
	return found
