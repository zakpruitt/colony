class_name SpriteBounds
extends RefCounted
## Where a sprite's pixels are: the box around the opaque pixels of a character's
## sheet at rest, or of one part of a sheet, and how far they reach through a fight's poses.
## Read from the baked sheets once each, then cached.

## The wind-up of the attack played to measure a reach, in seconds, and how long each attack is
## watched for: past its strike, its hold and its settling back.
const REACH_WINDUP: float = 0.4
const REACH_SECONDS: float = 1.5
## The frames each attack is watched for at 60 a second, and the frames of a whole reach: an
## attack of each kind standing, then of each kind walking.
const REACH_FRAMES: int = int(REACH_SECONDS * 60.0)
const REACH_STEPS: int = 4 * REACH_FRAMES

## What parts a reach's key ([method reach_key]): the sheet's path before it, the hat after.
const HAT_MARK: String = "#"

## How many reaches have been measured, ever: a test sees one kept, or measured ahead, by this.
static var measured: int = 0
## How many times a sprite's tree has been searched for its parts, ever: a test sees by this that
## a frame searches none.
static var searched: int = 0
## Per sheet path: the opaque box of every part at rest, relative to the sheet's pivot pixel.
static var _bodies: Dictionary[String, Rect2i] = {}
## Per sheet path and region: the opaque box of that region, within it.
static var _regions: Dictionary[String, Rect2i] = {}
## Per sheet path, and per sheet path and hat ([method reach_key]): how far its pixels reach from
## its feet through a fight's poses.
static var _reaches: Dictionary[String, float] = {}
## The reach being measured ahead of a fight, a few frames of its poses at a time.
static var _under_way: ReachMeasure
## The sheets measured whose copy is still to be counted as a sprite made ([method reach]).
static var _uncounted: Dictionary[String, bool] = {}
## Per key still to be measured ahead: the measured key of the same sprite before its looks
## changed (a skin or a hat put on), whose reach answers for it until it is measured. A skin keeps
## its class's rig, so the class's reach is near enough for a few frames.
static var _stand_ins: Dictionary[String, String] = {}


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
	return Rect2(at.x - half, top_of(sprite, box, at.y), 2.0 * half, box.size.y)


## Where the top of [param box] (a [method box_of], or a hat's box) stands on screen with
## [param sprite]'s feet at height [param feet_y]: what [method body_rect] and an effect placed
## over a head both take.
static func top_of(sprite: CharacterSprite, box: Rect2i, feet_y: float) -> float:
	return feet_y + World.FEET_LIFT.y + box.position.y - hover(sprite)


## Half the width of [method body_rect]: how far its body reaches either side of its feet.
static func half_width(sprite: CharacterSprite) -> float:
	return body_rect(sprite, Vector2.ZERO).size.x / 2.0


## How far [param sprite]'s pixels reach either side of its feet through a fight's poses:
## breathing, walking, a melee or a ranged attack (a lunge, a swing), a flinch. Its wider side
## either way, as [method half_width], so it does not change when it turns; a hero's hat counts.
## Worked out once a sheet and hat by playing those poses on a copy of the character, then
## cached. That is some 360 poses, more than a frame has time for, so whoever knows a fight is
## coming has it measured first ([method reach_due], [method measure_ahead]); asked for here
## unmeasured, it is measured whole, unless the sprite's looks changed while it is due: then the
## key it was measured by before answers ([method reach_due]).
static func reach(sprite: CharacterSprite) -> float:
	var path: String = reach_key(sprite)
	if path.is_empty():
		return 0.0
	if not _reaches.has(path):
		var stand_in: String = _stand_ins.get(path, "")
		if _reaches.has(stand_in):
			return _reaches[stand_in]
		_measure(path, REACH_STEPS)
	# The copy counts as a sprite made when its reach is first asked for, not when it was played:
	# the sprites made after a fight begins keep their phases however early the measuring was.
	if _uncounted.erase(path):
		CharacterSprite._created += 1
	return _reaches[path]


## The sheet of [param sprite] (and its hat) if its reach is still to be measured, else "": what
## [method measure_ahead] takes. [param before] is the [method reach_key] the sprite had before
## its looks changed; if its reach is known, it answers [method reach] until the new one is.
static func reach_due(sprite: CharacterSprite, before: String = "") -> String:
	var path: String = reach_key(sprite)
	if _reaches.has(path):
		return ""
	var stand_in: String = before if _reaches.has(before) else _stand_ins.get(before, "")
	if not stand_in.is_empty() and stand_in != path and _reaches.has(stand_in):
		_stand_ins[path] = stand_in
	return path


## Measures the reaches of the sheets in [param due], in order, for at most [param steps] poses
## in all, and takes each one finished out of [param due]: called every frame, it has them known
## before a fight asks, at a cost a frame can bear.
static func measure_ahead(due: Array[String], steps: int) -> void:
	var left: int = steps
	while left > 0 and not due.is_empty():
		left -= _measure(due[0], left)
		if _reaches.has(due[0]):
			due.remove_at(0)


## Frees the copy a reach half measured is played on; its sheet is measured from the start when
## it is next asked for. For whoever called [method measure_ahead] and is going away.
static func drop_unfinished() -> void:
	_under_way = null


## Plays up to [param steps] poses of the reach of the sheet at [param path], going on from where
## the last call for it stopped, and keeps the reach once all are played. Returns the poses played
## (at least 1, so a caller's budget always runs down).
static func _measure(path: String, steps: int) -> int:
	if _reaches.has(path):
		return 1
	if _under_way == null or _under_way.path != path:
		_under_way = ReachMeasure.new(path)
	var played: int = _under_way.play(steps)
	if _under_way.done():
		_reaches[path] = _under_way.reach()
		_stand_ins.erase(path)
		_uncounted[path] = true
		_under_way = null
		measured += 1
	return maxi(played, 1)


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
## [MonsterFrames]), facing right, in pixels from its sheet's pivot pixel (which covers 0 to 1),
## a hero's hat on its crown with them. Empty when it has no sheet.
static func box_of(sprite: CharacterSprite) -> Rect2i:
	var body: Rect2i = _body_box(sprite)
	var hat: Rect2i = sprite.look.crowned.box
	if hat.size == Vector2i.ZERO or body.size == Vector2i.ZERO:
		return body
	return body.merge(hat)


## [method box_of] without a hat.
static func _body_box(sprite: CharacterSprite) -> Rect2i:
	var path: String = sprite.look.sheet_path
	if path.is_empty():
		return Rect2i()
	if _bodies.has(path):
		return _bodies[path]
	var parts: Array[AtlasTexture] = []
	for part: Sprite2D in parts_of(sprite):
		var atlas: AtlasTexture = part.texture as AtlasTexture
		var hat: bool = part.name == HeroHat.NODE_NAME
		if (
			atlas != null
			and atlas.atlas != null
			and not hat
			and not MonsterFrames.is_twin(part.name)
		):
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
	searched += 1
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


## The bottom edge of the row [param sprite] stands on, in its parent's pixels: the lowest corner of
## [param box], its body at rest about its pivot, as it is placed now (its feet standing, its back
## lying), [param mirrored] when it faces left.
static func floor_edge(sprite: Node2D, box: Rect2, mirrored: bool) -> float:
	var left: float = box.position.x
	var right: float = box.end.x
	if mirrored:
		# About the middle of the pivot pixel.
		left = 1.0 - box.end.x
		right = 1.0 - box.position.x
	var placed: Transform2D = sprite.transform
	var low: float = (placed * Vector2(left, box.position.y)).y
	low = maxf(low, (placed * Vector2(right, box.position.y)).y)
	low = maxf(low, (placed * Vector2(left, box.end.y)).y)
	return maxf(low, (placed * Vector2(right, box.end.y)).y)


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


## What a reach is kept by: [param sprite]'s sheet's path, with the hat it wears after a
## [constant HAT_MARK] ([member HeroHat.reach_key], made as the hat goes on); "" when it has no
## sheet.
static func reach_key(sprite: CharacterSprite) -> String:
	var hatted: String = sprite.look.crowned.reach_key
	return hatted if not hatted.is_empty() else sprite.look.sheet_path


## One sheet's reach as it is measured: a copy of the character played through the poses of a
## fight, a frame at a time, as many at a call as the caller has time for.
class ReachMeasure:
	extends RefCounted
	## The sheet measured.
	var path: String
	var _posed: CharacterSprite
	## The copy's parts that have pixels and the opaque box of each: a character's parts and their
	## textures are made once, with it, so they are read once, not each frame.
	var _parts: Array[Sprite2D] = []
	var _boxes: Array[Rect2i] = []
	## The leftmost and rightmost pixel edges (x, y) of the poses played so far.
	var _span := Vector2(INF, -INF)
	var _step: int = 0

	func _init(key: String) -> void:
		path = key
		var keyed: PackedStringArray = key.split(SpriteBounds.HAT_MARK)
		# The copy is never shown: it takes no place in the spread of the cycles of those that are.
		var created: int = CharacterSprite._created
		_posed = CharacterSprite.create(keyed[0])
		CharacterSprite._created = created
		if _posed == null:
			_span = Vector2.ZERO
			_step = SpriteBounds.REACH_STEPS
			return
		if keyed.size() > 1:
			_posed.look.hat = StringName(keyed[1])
		for part: Sprite2D in SpriteBounds.parts_of(_posed):
			var box: Rect2i = SpriteBounds.opaque(part.texture as AtlasTexture)
			if box.size != Vector2i.ZERO:
				_parts.append(part)
				_boxes.append(box)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(_posed):
			_posed.free()

	## True once every pose has been played.
	func done() -> bool:
		return _step >= SpriteBounds.REACH_STEPS

	## How far the poses played reach either side of the feet; 0 for a sheet with no character.
	func reach() -> float:
		return maxf(-_span.x, _span.y)

	## Plays the next [param steps] poses, or those left if fewer; returns how many it played.
	func play(steps: int) -> int:
		var frame: float = 1.0 / 60.0
		var played: int = 0
		while played < steps and _step < SpriteBounds.REACH_STEPS:
			var at: int = _step % SpriteBounds.REACH_FRAMES
			if at == 0:
				var attack: int = _step / SpriteBounds.REACH_FRAMES
				if attack == 2:
					_posed.play_walk()
				_posed.play_attack(SpriteBounds.REACH_WINDUP, attack % 2 == 1)
			if at == SpriteBounds.REACH_FRAMES / 2:
				_posed.play_hit()
			_posed.advance(frame)
			_span = SpriteBounds._widest(_span, SpriteBounds._drawn_span(_posed, _parts, _boxes))
			_step += 1
			played += 1
		return played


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
