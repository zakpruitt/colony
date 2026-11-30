class_name HeroPortrait
extends RefCounted
## A class's picture in the windows and the frame: the head of its figure, cut from its hero
## sheet ([method CharacterSprite.for_hero]'s), so a figure drawn anew shows there with nothing
## cropped by hand.

const SIZE: int = 16
## The brightest channel of the darkest colour counted as the class's: above the sheets' `mid`.
const DARK: float = 0.2

static var _made: Dictionary[StringName, Texture2D] = {}


## The head of the class's figure at rest, cut from its hero sheet. Made once a class.
## Its parts are laid over one another in the sheet's order, and the [constant SIZE] square
## centred on the head part's opaque pixels is the picture: moved, where that cuts some, to hold
## every pixel of the head in the class's colours (a hat's tip, a hood's edge), and kept inside
## the canvas. Null when the class has no sheet.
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
	var figure: Image = Image.create_empty(sheet.size.x, sheet.size.y, false, Image.FORMAT_RGBA8)
	for part_name: String in sheet.part_names:
		var region := Rect2i(sheet.part(StringName(part_name)).region)
		figure.blend_rect(source, region, Vector2i.ZERO)
	var corner: Vector2i = (sheet.size - Vector2i(SIZE, SIZE)) / 2
	if sheet.has_part(&"head"):
		var head: AtlasTexture = sheet.part(&"head")
		var opaque: Rect2i = SpriteBounds.opaque(head)
		if opaque.size != Vector2i.ZERO:
			corner = opaque.position + (opaque.size - Vector2i(SIZE, SIZE)) / 2
		var lit: Rect2i = _coloured(source, Rect2i(head.region))
		if lit.size != Vector2i.ZERO:
			corner = corner.clamp(lit.end - Vector2i(SIZE, SIZE), lit.position)
	corner = corner.clamp(Vector2i.ZERO, sheet.size - Vector2i(SIZE, SIZE))
	return ImageTexture.create_from_image(figure.get_region(Rect2i(corner, Vector2i(SIZE, SIZE))))


## The box, within [param region] of [param image], around its pixels in a class's colours: those
## brighter than the Deepglow sheets' black and dark grey.
static func _coloured(image: Image, region: Rect2i) -> Rect2i:
	var low := Vector2i(region.size)
	var high := Vector2i(-1, -1)
	for y: int in region.size.y:
		for x: int in region.size.x:
			var colour: Color = image.get_pixel(region.position.x + x, region.position.y + y)
			if colour.a < 0.5 or maxf(colour.r, maxf(colour.g, colour.b)) <= DARK:
				continue
			low = Vector2i(mini(low.x, x), mini(low.y, y))
			high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	return Rect2i(low, high - low + Vector2i.ONE) if high.x >= 0 else Rect2i()
