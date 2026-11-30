class_name HeroPortrait
extends RefCounted
## A class's picture in the windows and the frame: the head of its figure, cut from its hero
## sheet ([method CharacterSprite.for_hero]'s), so a figure drawn anew shows there with nothing
## cropped by hand. A Deepglow figure is cut with its edge rim, so a head keeps its outline in a
## dark box.

const SIZE: int = 16
## The Deepglow colours a figure's black is drawn in; every other colour is its class's.
const DARK_COLOURS: Array[StringName] = [&"fill", &"mid"]

static var _made: Dictionary[StringName, Texture2D] = {}


## The head of the class's figure at rest, cut from its hero sheet. Made once a class.
## Its parts are laid over one another in the sheet's order, and the [constant SIZE] square
## centred on the head part's opaque pixels is the picture: moved, where that cuts some, to hold
## every pixel of the head in the class's colours (a hat's tip, a hood's edge), or centred on them
## across a side they overfill, and kept inside the canvas. Null when the class has no sheet.
static func of(class_id: StringName) -> Texture2D:
	if _made.has(class_id):
		return _made[class_id]
	var made: Texture2D = _cut(class_id)
	_made[class_id] = made
	return made


static func _cut(class_id: StringName) -> Texture2D:
	var path: String = "%s/%s.png" % [CharacterSprite.HEROES_DIR, class_id]
	if not ResourceLoader.exists(path):
		return null
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	if sheet == null or sheet.part_names.is_empty():
		return null
	var source: Image = SpriteBounds.image_of(sheet.part(StringName(sheet.part_names[0])).atlas)
	if source == null:
		return null
	source.convert(Image.FORMAT_RGBA8)
	var drawn: Image = _rimmed(sheet, class_id, source)
	var figure: Image = Image.create_empty(sheet.size.x, sheet.size.y, false, Image.FORMAT_RGBA8)
	for part_name: String in sheet.part_names:
		var region := Rect2i(sheet.part(StringName(part_name)).region)
		figure.blend_rect(drawn, region, Vector2i.ZERO)
	var corner: Vector2i = (sheet.size - Vector2i(SIZE, SIZE)) / 2
	if sheet.has_part(&"head"):
		var head: AtlasTexture = sheet.part(&"head")
		var opaque: Rect2i = SpriteBounds.opaque(head)
		if opaque.size != Vector2i.ZERO:
			corner = opaque.position + (opaque.size - Vector2i(SIZE, SIZE)) / 2
		var lit: Rect2i = _coloured(source, Rect2i(head.region))
		if lit.size != Vector2i.ZERO:
			corner = Vector2i(
				_hold(corner.x, lit.position.x, lit.size.x),
				_hold(corner.y, lit.position.y, lit.size.y)
			)
	corner = corner.clamp(Vector2i.ZERO, sheet.size - Vector2i(SIZE, SIZE))
	return ImageTexture.create_from_image(figure.get_region(Rect2i(corner, Vector2i(SIZE, SIZE))))


## The pixels [param sheet]'s figure is drawn with: on a Deepglow sheet, its parts with the
## class's edge rim and no area's top light ([DeepglowRim]); else [param source], the sheet's own.
static func _rimmed(sheet: PixelSheet, class_id: StringName, source: Image) -> Image:
	if sheet.palette != PixelSheet.DEEPGLOW:
		return source
	var edge: Color = Deepglow.of_class(class_id).colour
	var rimmed: Dictionary[StringName, Texture2D] = DeepglowRim.parts(sheet, edge, Color.BLACK)
	var part: AtlasTexture = rimmed[StringName(sheet.part_names[0])] as AtlasTexture
	var image: Image = SpriteBounds.image_of(part.atlas)
	if image == null:
		return source
	image.convert(Image.FORMAT_RGBA8)
	return image


## Where a side of the square starts, moved from [param start] as little as it takes to hold
## the span from [param from] [param length] long; centred on a span longer than the square.
static func _hold(start: int, from: int, length: int) -> int:
	if length > SIZE:
		return from + (length - SIZE) / 2
	return clampi(start, from + length - SIZE, from)


## The box, within [param region] of [param image], around its pixels in a class's colours: those
## not drawn in the Deepglow sheets' black ([constant DARK_COLOURS]).
static func _coloured(image: Image, region: Rect2i) -> Rect2i:
	var dark: Array[String] = []
	for colour_name: StringName in DARK_COLOURS:
		dark.append(Deepglow.colour(colour_name).to_html(false))
	var low := Vector2i(region.size)
	var high := Vector2i(-1, -1)
	for y: int in region.size.y:
		for x: int in region.size.x:
			var colour: Color = image.get_pixel(region.position.x + x, region.position.y + y)
			if colour.a < 0.5 or colour.to_html(false) in dark:
				continue
			low = Vector2i(mini(low.x, x), mini(low.y, y))
			high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	return Rect2i(low, high - low + Vector2i.ONE) if high.x >= 0 else Rect2i()
