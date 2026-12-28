class_name Pictures
extends RefCounted
## What a test reads of the pixels a texture shows. Headless Godot draws nothing, but it loads the
## sheets, so a test asks what a part, a picture or a figure would be drawn with.

## Where the opaque pixels of each part [method covered_by] has read lie, by its sheet and region.
static var _places: Dictionary[String, PackedVector2Array] = {}


## The picture [param texture] shows, readable: of an atlas, the region it is cut from.
static func shown(texture: Texture2D) -> Image:
	var atlas: AtlasTexture = texture as AtlasTexture
	var picture: Image = SpriteBounds.image_of(atlas.atlas if atlas != null else texture)
	var region := Rect2i(Vector2i.ZERO, picture.get_size())
	picture = picture.get_region(region if atlas == null else Rect2i(atlas.region))
	picture.convert(Image.FORMAT_RGBA8)
	return picture


## How many of [param texture]'s opaque pixels are of each colour, as html.
static func colours(texture: Texture2D) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	for colour: Color in _opaque(shown(texture)):
		var html: String = colour.to_html(false)
		found[html] = found.get(html, 0) + 1
	return found


## How many of [param texture]'s pixels are opaque.
static func inked(texture: Texture2D) -> int:
	return _opaque(shown(texture)).size()


## Every opaque pixel [param sprite]'s parts are drawn with, unlit by any flash or tint.
static func pixels(sprite: CharacterSprite) -> Array[Color]:
	var found: Array[Color] = []
	for part: Sprite2D in SpriteBounds.parts_of(sprite):
		if part.texture is AtlasTexture:
			found.append_array(_opaque(shown(part.texture)))
	return found


## The corner of the square of [param figure] that is [param picture], or -1,-1 if none is.
static func place_in(figure: Image, picture: Image) -> Vector2i:
	for y: int in figure.get_height() - picture.get_height() + 1:
		for x: int in figure.get_width() - picture.get_width() + 1:
			var region := Rect2i(Vector2i(x, y), picture.get_size())
			if figure.get_region(region).get_data() == picture.get_data():
				return Vector2i(x, y)
	return -Vector2i.ONE


static func _opaque(picture: Image) -> Array[Color]:
	var found: Array[Color] = []
	for y: int in picture.get_height():
		for x: int in picture.get_width():
			var colour: Color = picture.get_pixel(x, y)
			if colour.a >= 0.5:
				found.append(Color(colour, 1.0))
	return found


## Whether [param sprite]'s companion plays part [param key] of its sheet itself, off the figure.
static func is_played(sprite: CharacterSprite, key: StringName) -> bool:
	return sprite.companion != null and sprite.companion.plays(key)


## The pixels of [param world] that [param sprite] covers as it is drawn now, whatever its pose:
## each opaque pixel of each part on show, but the one named [param without], through the part's,
## the rig's and the mirror's transforms. Read from the sheets, not from what places the figures.
static func covered_by(
	sprite: CharacterSprite, world: Node2D, without: StringName = &""
) -> Dictionary[Vector2i, bool]:
	var covered: Dictionary[Vector2i, bool] = {}
	if not sprite.visible:
		return covered
	var to_world: Transform2D = world.global_transform.affine_inverse()
	for node: Node in sprite.find_children("*", "Sprite2D", true, false):
		var part: Sprite2D = node as Sprite2D
		var atlas: AtlasTexture = part.texture as AtlasTexture
		if not part.is_visible_in_tree() or atlas == null or part.name == without:
			continue
		var drawn: Transform2D = to_world * part.global_transform
		for pixel: Vector2 in _places_of(atlas):
			covered[Vector2i((drawn * (part.offset + pixel)).floor())] = true
	return covered


## The middle of each opaque pixel of [param atlas]'s region, from the region's corner.
static func _places_of(atlas: AtlasTexture) -> PackedVector2Array:
	var key: String = "%s %s" % [atlas.atlas.resource_path, atlas.region]
	if not _places.has(key):
		var found: PackedVector2Array = []
		var picture: Image = shown(atlas)
		for y: int in picture.get_height():
			for x: int in picture.get_width():
				if picture.get_pixel(x, y).a >= 0.5:
					found.append(Vector2(x + 0.5, y + 0.5))
		_places[key] = found
	return _places[key]
