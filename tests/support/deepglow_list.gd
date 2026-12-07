class_name DeepglowList
extends RefCounted
## The Deepglow list ([constant Deepglow.PATH]), every colour a sheet or the game draws in, for
## tests that ask whether what they see is one of it; and the banned names of colours the game has
## not got, for tests that read a script for one.

## The 32 colour names of the art's first list, which no script may pass. A fixed list of banned
## words, not that list: the game and the art tool read no file of them, and a test reads only
## this. `white` is also a Deepglow name, so it is never banned.
const OLD_NAMES: Array[String] = [
	"brick",
	"copper",
	"sand",
	"tan",
	"clay",
	"umber",
	"dark_brown",
	"crimson",
	"red",
	"orange",
	"amber",
	"yellow",
	"green",
	"forest",
	"pine",
	"deep_teal",
	"navy",
	"blue",
	"cyan",
	"white",
	"silver",
	"steel",
	"slate",
	"dusk",
	"night",
	"ink",
	"magenta",
	"plum",
	"orchid",
	"pink",
	"peach",
	"tawny",
]

static var _colours: Dictionary[String, bool] = {}
static var _old: RegEx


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


## The banned colour names [param code] quotes ([code]"name"[/code] or [code]&"name"[/code]), but
## those that are Deepglow names too and those in [param allowed].
static func old_names_in(code: String, allowed: Array[String] = []) -> PackedStringArray:
	if _old == null:
		_old = RegEx.create_from_string('&?"(%s)"' % "|".join(OLD_NAMES))
	var found: PackedStringArray = []
	for quoted: RegExMatch in _old.search_all(code):
		var named: String = quoted.get_string(1)
		if not Deepglow.has_colour(StringName(named)) and not allowed.has(named):
			found.append(named)
	return found
