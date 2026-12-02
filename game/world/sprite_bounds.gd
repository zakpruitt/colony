class_name SpriteBounds
extends RefCounted
## Where a sprite's pixels are: the box around the opaque pixels of a character's
## sheet at rest, or of one part of a sheet, and how far they reach through a fight's poses.
## Read from the baked sheets once each, then cached.

## The wind-up of the attack played to measure a reach, in seconds, and how long each attack is
## watched for: past its strike, its hold and its settling back.
const REACH_WINDUP: float = 0.4
const REACH_SECONDS: float = 1.5

## Per sheet path: the opaque box of every part at rest, relative to the sheet's pivot pixel.
static var _bodies: Dictionary[String, Rect2i] = {}
## Per sheet path and region: the opaque box of that region, within it.
static var _regions: Dictionary[String, Rect2i] = {}
## Per sheet path: how far its pixels reach from its feet through a fight's poses.
static var _reaches: Dictionary[String, float] = {}


## The body of [param sprite] in world pixels, standing at [param feet] (its position, by
## default): its opaque pixels at rest (a monster's in its frame 0, as high as it floats), as wide
## either side of the feet as its wider side, so the box does not change when it turns. An empty
## Rect2 at the feet if it has no sheet.
static func body_rect(sprite: CharacterSprite, feet: Vector2 = Vector2.INF) -> Rect2:
	var at: Vector2 = sprite.position if feet == Vector2.INF else feet
	var box: Rect2i = box_of(sprite)
	if box.size == Vector2i.ZERO:
		return Rect2(at, Vector2.ZERO)
	var half: float = maxf(float(-box.position.x), float(box.end.x))
	var top: float = at.y + World.FEET_LIFT.y + box.position.y - hover(sprite)
	return Rect2(at.x - half, top, 2.0 * half, box.size.y)


## Half the width of [method body_rect]: how far its body reaches either side of its feet.
static func half_width(sprite: CharacterSprite) -> float:
	return body_rect(sprite, Vector2.ZERO).size.x / 2.0


## How far [param sprite]'s pixels reach either side of its feet through a fight's poses:
## breathing, walking, a melee or a ranged attack (a lunge, a swing), a flinch. Its wider side
## either way, as [method half_width], so it does not change when it turns. Worked out once a sheet
## by playing those poses on a copy of the character, then cached.
static func reach(sprite: CharacterSprite) -> float:
	var path: String = _sheet_path(sprite)
	if path.is_empty():
		return 0.0
	if _reaches.has(path):
		return _reaches[path]
	var posed: CharacterSprite = CharacterSprite.create(path)
	var low: float = 0.0
	var high: float = 0.0
	if posed != null:
		var span: Vector2 = _posed_span(posed)
		low = span.x
		high = span.y
		posed.free()
	var found: float = maxf(-low, high)
	_reaches[path] = found
	return found


## The opaque pixels of [param texture] (a region of a baked sheet), within that region. An
## empty Rect2i when it has none or cannot be read.
static func opaque(texture: AtlasTexture) -> Rect2i:
	if texture == null or texture.atlas == null:
		return Rect2i()
	var region := Rect2i(texture.region)
	var key: String = "%s %s" % [texture.atlas.resource_path, region]
	if _regions.has(key):
		return _regions[key]
	var image: Image = image_of(texture.atlas)
	var low := Vector2i(region.size)
	var high := Vector2i(-1, -1)
	if image != null:
		for y: int in region.size.y:
			for x: int in region.size.x:
				if image.get_pixel(region.position.x + x, region.position.y + y).a < 0.5:
					continue
				low = Vector2i(mini(low.x, x), mini(low.y, y))
				high = Vector2i(maxi(high.x, x), maxi(high.y, y))
	var found := Rect2i()
	if high.x >= 0:
		found = Rect2i(low, high - low + Vector2i.ONE)
	_regions[key] = found
	return found


## The box around the opaque pixels of [param sprite]'s parts at rest (a monster's drawn frame 0:
## [MonsterFrames]), facing right, in pixels from its sheet's pivot pixel (which covers 0 to 1).
## Empty when it has no sheet.
static func box_of(sprite: CharacterSprite) -> Rect2i:
	var path: String = ""
	var found: Array[Sprite2D] = parts_of(sprite)
	for part: Sprite2D in found:
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if atlas != null and atlas.atlas != null:
			path = atlas.atlas.resource_path
	if path.is_empty():
		return Rect2i()
	if _bodies.has(path):
		return _bodies[path]
	var parts: Array[AtlasTexture] = []
	for part: Sprite2D in found:
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if atlas != null and atlas.atlas != null and not MonsterFrames.is_twin(part.name):
			parts.append(atlas)
	var sheet: PixelSheet = PixelSheet.load_sheet(path)
	var box := Rect2i()
	if sheet != null:
		for atlas: AtlasTexture in parts:
			var part: Rect2i = opaque(atlas)
			if part.size == Vector2i.ZERO:
				continue
			part.position -= sheet.pivot
			box = part if box.size == Vector2i.ZERO else box.merge(part)
	_bodies[path] = box
	return box


## Every [Sprite2D] part of [param sprite], however deep, in tree order.
static func parts_of(sprite: Node) -> Array[Sprite2D]:
	var found: Array[Sprite2D] = []
	for node: Node in sprite.find_children("*", "Sprite2D", true, false):
		found.append(node as Sprite2D)
	return found


## The baked sheet [param sprite]'s first part is cut from, or null when no part is cut from one.
## A part drawn from a copy of its sheet (a rim, shut eyes: an [ImageTexture] named for the sheet)
## answers the sheet itself, so whatever reads its colours reads the sheet's own.
static func sheet_of(sprite: Node) -> Texture2D:
	for part: Sprite2D in parts_of(sprite):
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if atlas != null and atlas.atlas != null:
			if atlas.atlas is ImageTexture and ResourceLoader.exists(atlas.atlas.resource_path):
				return load(atlas.atlas.resource_path) as Texture2D
			return atlas.atlas
	return null


## The height of the canvas [param sprite]'s first textured part is drawn on, in pixels (24 when
## it has none): how tall a character's frame is, whatever its pixels fill.
static func canvas_height(sprite: Node) -> float:
	for part: Sprite2D in parts_of(sprite):
		if part.texture != null:
			return float(part.texture.get_height())
	return 24.0


## How many pixels above [param sprite]'s feet an effect on its body goes that is [param share] of
## the way up its canvas ([method canvas_height]): a floating monster's whole hover over that.
static func height_on(sprite: Node, share: float) -> float:
	return canvas_height(sprite) * share + hover(sprite)


## How many pixels [param sprite]'s figure floats over its feet: a monster's
## ([method MonsterLife.hover]), 0 for a hero or any other.
static func hover(sprite: Node) -> float:
	var character: CharacterSprite = sprite as CharacterSprite
	if character == null or character.monster == null:
		return 0.0
	return character.monster.hover()


## The path of the baked sheet [param sprite] is drawn from, or "" when it has none.
static func _sheet_path(sprite: CharacterSprite) -> String:
	var found: Texture2D = sheet_of(sprite)
	return found.resource_path if found != null else ""


## The leftmost and rightmost pixel edges (x, y) of [param posed]'s parts, facing right, from its
## feet, through the poses of a fight, a frame at a time.
static func _posed_span(posed: CharacterSprite) -> Vector2:
	var span := Vector2(INF, -INF)
	var frame: float = 1.0 / 60.0
	# A character's parts and their textures are made once, with it: read them once, not each frame.
	var parts: Array[Sprite2D] = []
	var boxes: Array[Rect2i] = []
	for part: Sprite2D in parts_of(posed):
		var box: Rect2i = opaque(part.texture as AtlasTexture)
		if box.size != Vector2i.ZERO:
			parts.append(part)
			boxes.append(box)
	for walking: bool in [false, true]:
		if walking:
			posed.play_walk()
		for ranged: bool in [false, true]:
			posed.play_attack(REACH_WINDUP, ranged)
			for i: int in roundi(REACH_SECONDS / frame):
				if i == roundi(REACH_SECONDS / frame / 2.0):
					posed.play_hit()
				posed.advance(frame)
				span = _widest(span, _drawn_span(posed, parts, boxes))
	return span


## The leftmost and rightmost pixel edges (x, y) of [param posed]'s [param parts] as posed now,
## each with its opaque box in [param boxes].
static func _drawn_span(
	posed: CharacterSprite, parts: Array[Sprite2D], boxes: Array[Rect2i]
) -> Vector2:
	var span := Vector2(INF, -INF)
	for index: int in parts.size():
		var part: Sprite2D = parts[index]
		var box: Rect2i = boxes[index]
		if not part.visible:
			continue
		var drawn: Transform2D = part.transform
		var parent: Node = part.get_parent()
		while parent != posed and parent is Node2D:
			drawn = (parent as Node2D).transform * drawn
			parent = parent.get_parent()
		var at: Vector2 = part.offset + Vector2(box.position)
		var size := Vector2(box.size)
		for corner: Vector2 in [at, at + Vector2(size.x, 0), at + Vector2(0, size.y), at + size]:
			var x: float = (drawn * corner).x
			span = Vector2(minf(span.x, x), maxf(span.y, x))
	return span


static func _widest(a: Vector2, b: Vector2) -> Vector2:
	return Vector2(minf(a.x, b.x), maxf(a.y, b.y))


## The pixels of baked sheet [param sheet], readable, or null when they cannot be read.
static func image_of(sheet: Texture2D) -> Image:
	var image: Image = sheet.get_image()
	if image == null or image.is_empty():
		image = Image.load_from_file(ProjectSettings.globalize_path(sheet.resource_path))
	if image == null or image.is_empty():
		return null
	if image.is_compressed():
		image.decompress()
	return image
