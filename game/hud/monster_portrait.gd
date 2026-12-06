class_name MonsterPortrait
extends RefCounted
## A monster as the world draws it standing still, painted once into a picture the size of its
## sheet: the sheet's parts where its script's pose puts them at rest (the frame it asks for, its
## shift, lean, squash, turns and nudges; no attack, no time passed, its feet on the sheet's
## pivot) and over them the pieces its script draws, in its own area's light. Whatever falls
## outside the sheet's box is cut. The area map's thumbs, the milestones' banners and the gallery
## all show this one picture.

static var _images: Dictionary[StringName, Image] = {}
static var _textures: Dictionary[StringName, Texture2D] = {}


## The picture of [param monster_id], made on the first call and kept; null for a monster with no
## sheet or no script.
static func texture(monster_id: StringName) -> Texture2D:
	if not _textures.has(monster_id):
		var made: Image = image(monster_id)
		_textures[monster_id] = ImageTexture.create_from_image(made) if made != null else null
	return _textures[monster_id]


## The picture's pixels, the sheet's size; null for a monster with no sheet or no script. The
## caller does not change it.
static func image(monster_id: StringName) -> Image:
	if not _images.has(monster_id):
		_images[monster_id] = _paint(monster_id)
	return _images[monster_id]


## The body of [param monster_id] as [param moves] poses it at rest, its feet on the sheet's pivot.
static func body_at_rest(
	monster_id: StringName, sheet: PixelSheet, moves: MonsterMoves
) -> MonsterBody:
	var body := MonsterBody.new(null, sheet, 0.0)
	body.area = MonsterLife.home_of(monster_id)
	body.light = Deepglow.of_area(body.area)
	moves.pose(body)
	return body


static func _paint(monster_id: StringName) -> Image:
	var path: String = "%s/%s.png" % [CharacterSprite.MONSTERS_DIR, monster_id]
	if not ResourceLoader.exists(path):
		return null
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	var moves: MonsterMoves = MonsterMoves.of(monster_id)
	if sheet == null or moves == null:
		return null
	var body: MonsterBody = body_at_rest(monster_id, sheet, moves)
	var whole := Image.create_empty(sheet.size.x, sheet.size.y, false, Image.FORMAT_RGBA8)
	for part_name: String in MonsterFrames.shown(sheet.part_names, body.frame):
		var part: Image = sheet.part(StringName(part_name)).get_image()
		if part == null or part.is_empty():
			return null
		if part.is_compressed():
			part.decompress()
		part.convert(Image.FORMAT_RGBA8)
		_paint_part(whole, part, sheet, body, StringName(part_name))
	moves.recording = true
	moves.draw(body, null)
	var box := Rect2i(Vector2i.ZERO, sheet.size)
	for index: int in moves.drawn.size():
		var at: Vector2i = Vector2i(moves.drawn_at[index]) + sheet.pivot
		if box.has_point(at):
			var colour: Color = moves.drawn[index]
			whole.set_pixelv(at, whole.get_pixelv(at).blend(colour))
	return whole


## Paints [param part] into [param whole] where [param body]'s pose puts it: each pixel of the
## picture takes the part's pixel whose place it is, as [method MonsterBody.at_pixel] places them.
static func _paint_part(
	whole: Image, part: Image, sheet: PixelSheet, body: MonsterBody, part_name: StringName
) -> void:
	var middle := Vector2(0.5, 0.5)
	var sheet_pivot := Vector2(sheet.pivot)
	var pivot: Vector2 = Vector2(sheet.part_pivot(part_name)) + middle
	var turn: float = body.turns[part_name] if body.turns.has(part_name) else 0.0
	var nudge: Vector2 = body.nudges[part_name] if body.nudges.has(part_name) else Vector2.ZERO
	# From a place on the picture back to the part's pixel: the figure undone, then the nudge and
	# the turn about the part's pivot.
	var back: Transform2D = (
		Transform2D(-deg_to_rad(turn), pivot)
		* Transform2D(0.0, -pivot - nudge.round() + sheet_pivot)
		* body.figure().affine_inverse()
		* Transform2D(0.0, middle - sheet_pivot)
	)
	var plain: bool = back.is_equal_approx(Transform2D(0.0, middle))
	if plain:
		whole.blend_rect(part, Rect2i(Vector2i.ZERO, sheet.size), Vector2i.ZERO)
		return
	var box := Rect2i(Vector2i.ZERO, part.get_size())
	for y: int in sheet.size.y:
		for x: int in sheet.size.x:
			var from := Vector2i((back * Vector2(x, y)).floor())
			if not box.has_point(from):
				continue
			var colour: Color = part.get_pixelv(from)
			if colour.a > 0.0:
				whole.set_pixelv(Vector2i(x, y), whole.get_pixelv(Vector2i(x, y)).blend(colour))
