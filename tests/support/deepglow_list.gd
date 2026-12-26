class_name DeepglowList
extends RefCounted
## The Deepglow list ([constant Deepglow.PATH]), every colour a sheet or the game draws in, for
## tests that ask whether what they see is one of it.

static var _colours: Dictionary[String, bool] = {}


## Every colour of the list, as HTML without alpha, each once.
static func colours() -> Dictionary[String, bool]:
	if _colours.is_empty():
		for line: String in FileAccess.get_file_as_string(Deepglow.PATH).split("\n", false):
			var fields: PackedStringArray = line.strip_edges().split(" ", false)
			if fields.size() == 2:
				_colours[Color.html(fields[0]).to_html(false)] = true
	return _colours


## True when [param colour], made opaque, is a colour of the list.
static func has(colour: Color) -> bool:
	return colours().has(Color(colour, 1.0).to_html(false))


## How many opaque pixels of [param image] are no colour of the list.
static func strays(image: Image) -> int:
	var count: int = 0
	for y: int in image.get_height():
		for x: int in image.get_width():
			var pixel: Color = image.get_pixel(x, y)
			count += 1 if pixel.a > 0.0 and not has(pixel) else 0
	return count
