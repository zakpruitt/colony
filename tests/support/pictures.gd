class_name Pictures
extends RefCounted
## What a test reads of the pixels a texture shows. Headless Godot draws nothing, but it loads the
## sheets, so a test asks what a part, a picture or a figure would be drawn with.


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
